#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/install.sh --target <product-directory> --runtime <claude|codex|opencode> [options]

Install the Product Workflow Kit into an existing product directory. The script
only writes project-local files. It never installs global skills, hooks,
plugins, permissions, or connectors.

Required:
  --target <directory>       Existing product directory to receive the kit.
  --runtime <name>           Runtime to configure; repeat for multiple runtimes.

Options:
  --skill <name>             Install one selected skill; repeat to choose several.
                              Defaults to kickoff, feature, requirements-quality,
                              product-design, quality-release, and retro.
  --agent <name>             Install one optional specialist agent brief from
                              agents/; repeat to choose several. None installed
                              by default. Claude Code and OpenCode only — Codex
                              has no native subagent directory.
  --kit-version <version>    Record an explicit kit version instead of the
                              auto-detected Git tag (or commit, if untagged).
  --sandbox <level>          Agent isolation: none, agent, or container. Without
                              it, the decision is left to the kickoff skill.
                              See scripts/add-sandbox.sh --help.
  --mode <mode>              Operating mode: human-led or factory. Without it,
                              the decision is left to the kickoff skill.
                              factory needs --runtime claude and --sandbox
                              agent or container. See scripts/add-factory.sh --help.
  --stack <name>             With --sandbox container or --mode factory:
                              python, node, or generic.
  --app-port <port>          With --sandbox container: local web app port.
  --help                     Show this help.

Examples:
  scripts/install.sh --target ../my-product --runtime claude
  scripts/install.sh --target ../my-product --runtime codex --runtime opencode
  scripts/install.sh --target ../my-product --runtime claude --skill kickoff --skill feature
  scripts/install.sh --target ../my-product --runtime claude --agent tech-lead --agent product-designer
  scripts/install.sh --target ../my-product --runtime claude --sandbox agent
  scripts/install.sh --target ../my-product --runtime claude --sandbox container --mode factory --stack node
EOF
}

fail() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

has_value() {
  local value="$1"
  local candidate
  shift
  for candidate in "$@"; do
    [[ "$candidate" == "$value" ]] && return 0
  done
  return 1
}

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TARGET=""
KIT_VERSION=""
RUNTIMES=()
REQUESTED_SKILLS=()
REQUESTED_AGENTS=()
SANDBOX=""
SANDBOX_ARGS=()
MODE=""
STACK=""
APP_PORT_GIVEN=false
DEFAULT_SKILLS=(kickoff feature requirements-quality product-design quality-release retro)

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      [[ $# -ge 2 ]] || fail "--target requires a directory"
      TARGET="$2"
      shift 2
      ;;
    --runtime)
      [[ $# -ge 2 ]] || fail "--runtime requires a runtime name"
      case "$2" in
        claude|codex|opencode)
          if [[ ${#RUNTIMES[@]} -eq 0 ]] || ! has_value "$2" "${RUNTIMES[@]}"; then
            RUNTIMES+=("$2")
          fi
          ;;
        *) fail "unsupported runtime: $2" ;;
      esac
      shift 2
      ;;
    --skill)
      [[ $# -ge 2 ]] || fail "--skill requires a skill name"
      if [[ ${#REQUESTED_SKILLS[@]} -eq 0 ]] || ! has_value "$2" "${REQUESTED_SKILLS[@]}"; then
        REQUESTED_SKILLS+=("$2")
      fi
      shift 2
      ;;
    --agent)
      [[ $# -ge 2 ]] || fail "--agent requires an agent name"
      if [[ ${#REQUESTED_AGENTS[@]} -eq 0 ]] || ! has_value "$2" "${REQUESTED_AGENTS[@]}"; then
        REQUESTED_AGENTS+=("$2")
      fi
      shift 2
      ;;
    --kit-version)
      [[ $# -ge 2 ]] || fail "--kit-version requires a value"
      KIT_VERSION="$2"
      shift 2
      ;;
    --sandbox)
      [[ $# -ge 2 ]] || fail "--sandbox requires a level"
      case "$2" in
        none|agent|container) SANDBOX="$2" ;;
        *) fail "unsupported sandbox level: $2" ;;
      esac
      shift 2
      ;;
    --mode)
      [[ $# -ge 2 ]] || fail "--mode requires a value"
      case "$2" in
        human-led|factory) MODE="$2" ;;
        *) fail "unsupported mode: $2" ;;
      esac
      shift 2
      ;;
    --stack)
      [[ $# -ge 2 ]] || fail "--stack requires a value"
      STACK="$2"
      shift 2
      ;;
    --app-port)
      [[ $# -ge 2 ]] || fail "--app-port requires a value"
      SANDBOX_ARGS+=("$1" "$2")
      APP_PORT_GIVEN=true
      shift 2
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      fail "unknown option: $1"
      ;;
  esac
done

[[ -n "$TARGET" ]] || fail "--target is required"
[[ ${#RUNTIMES[@]} -gt 0 ]] || fail "at least one --runtime is required"
[[ -d "$TARGET" ]] || fail "target directory does not exist: $TARGET"
TARGET="$(cd "$TARGET" && pwd -P)"
[[ "$TARGET" != "$KIT_ROOT" ]] || fail "target must be a product directory, not the kit checkout"

if [[ ${#REQUESTED_SKILLS[@]} -gt 0 ]]; then
  SKILLS=("${REQUESTED_SKILLS[@]}")
else
  SKILLS=("${DEFAULT_SKILLS[@]}")
fi

for skill in "${SKILLS[@]}"; do
  [[ -f "$KIT_ROOT/skills/$skill/SKILL.md" ]] || fail "unknown skill: $skill"
done

AGENTS=()
if [[ ${#REQUESTED_AGENTS[@]} -gt 0 ]]; then
  AGENTS=("${REQUESTED_AGENTS[@]}")
fi
if [[ ${#AGENTS[@]} -gt 0 ]]; then
  for agent in "${AGENTS[@]}"; do
    [[ -f "$KIT_ROOT/agents/$agent.md" ]] || fail "unknown agent: $agent"
  done
fi

runtime_agent_dir() {
  case "$1" in
    claude) printf '.claude/agents' ;;
    opencode) printf '.opencode/agents' ;;
    codex) printf '' ;;
  esac
}

if [[ ${#AGENTS[@]} -gt 0 ]]; then
  AGENT_CAPABLE_RUNTIMES=()
  for runtime in "${RUNTIMES[@]}"; do
    [[ -z "$(runtime_agent_dir "$runtime")" ]] || AGENT_CAPABLE_RUNTIMES+=("$runtime")
  done
  [[ ${#AGENT_CAPABLE_RUNTIMES[@]} -gt 0 ]] || fail "none of the selected runtimes support subagents (codex has no native subagent directory); drop --agent or add --runtime claude/opencode"
fi

if [[ -z "$KIT_VERSION" ]]; then
  KIT_VERSION="$(git -C "$KIT_ROOT" describe --tags --always 2>/dev/null || true)"
fi
[[ -n "$KIT_VERSION" ]] || fail "could not determine kit version; pass --kit-version explicitly"

CONTEXT_PATHS=(AGENTS.md PRODUCT.md DESIGN.md CODING_STANDARDS.md docs/decisions)
if has_value claude "${RUNTIMES[@]}"; then
  CONTEXT_PATHS+=(CLAUDE.md)
fi
for relative_path in "${CONTEXT_PATHS[@]}"; do
  [[ ! -e "$TARGET/$relative_path" ]] || fail "refusing to overwrite existing $relative_path"
done

# Check agent isolation and operating mode preconditions before writing anything.
if [[ "$APP_PORT_GIVEN" == true && "$SANDBOX" != container ]]; then
  fail "--app-port requires --sandbox container"
fi
if [[ -n "$STACK" && "$SANDBOX" != container && "$MODE" != factory ]]; then
  fail "--stack requires --sandbox container or --mode factory"
fi
if [[ -n "$STACK" && "$SANDBOX" == container ]]; then
  SANDBOX_ARGS+=(--stack "$STACK")
fi
if [[ "$MODE" == factory ]]; then
  has_value claude "${RUNTIMES[@]}" || fail "--mode factory runs Claude Code; add --runtime claude"
  [[ "$SANDBOX" == agent || "$SANDBOX" == container ]] || fail "--mode factory needs --sandbox agent or container"
  [[ -d "$TARGET/.git" ]] || fail "--mode factory needs a Git repository in the target"
  for relative_path in .github/workflows/factory.yml .github/workflows/factory-round.yml .github/workflows/factory-retro.yml .factory .claude/skills/factory-run; do
    [[ ! -e "$TARGET/$relative_path" ]] || fail "refusing to overwrite existing $relative_path"
  done
fi
if [[ "$SANDBOX" == agent || "$SANDBOX" == container ]]; then
  has_value claude "${RUNTIMES[@]}" || fail "--sandbox $SANDBOX configures Claude Code; add --runtime claude"
  [[ ! -e "$TARGET/.claude/settings.json" ]] || fail "refusing to overwrite existing .claude/settings.json"
fi
if [[ "$SANDBOX" == container ]]; then
  [[ -d "$TARGET/.git" ]] || fail "--sandbox container needs a Git repository in the target"
  [[ ! -e "$TARGET/.devcontainer" ]] || fail "refusing to overwrite existing .devcontainer/"
fi

runtime_skill_dir() {
  case "$1" in
    claude) printf '.claude/skills' ;;
    codex) printf '.agents/skills' ;;
    opencode) printf '.opencode/skills' ;;
  esac
}

for runtime in "${RUNTIMES[@]}"; do
  skill_dir="$(runtime_skill_dir "$runtime")"
  for skill in "${SKILLS[@]}"; do
    [[ ! -e "$TARGET/$skill_dir/$skill" ]] || fail "refusing to overwrite existing $skill_dir/$skill"
  done
done

if [[ ${#AGENTS[@]} -gt 0 ]]; then
  for runtime in "${RUNTIMES[@]}"; do
    agent_dir="$(runtime_agent_dir "$runtime")"
    [[ -n "$agent_dir" ]] || continue
    for agent in "${AGENTS[@]}"; do
      [[ ! -e "$TARGET/$agent_dir/$agent.md" ]] || fail "refusing to overwrite existing $agent_dir/$agent.md"
    done
  done
fi

mkdir -p "$TARGET/docs/decisions"
cp "$KIT_ROOT/templates/product/AGENTS.md" "$TARGET/AGENTS.md"
if has_value claude "${RUNTIMES[@]}"; then
  cp "$KIT_ROOT/templates/product/CLAUDE.md" "$TARGET/CLAUDE.md"
fi
cp "$KIT_ROOT/templates/product/DESIGN.md" "$TARGET/DESIGN.md"
cp "$KIT_ROOT/templates/product/CODING_STANDARDS.md" "$TARGET/CODING_STANDARDS.md"
cp "$KIT_ROOT/templates/product/docs/decisions/README.md" "$TARGET/docs/decisions/README.md"
cp "$KIT_ROOT/templates/product/docs/decisions/TEMPLATE.md" "$TARGET/docs/decisions/TEMPLATE.md"

case "$KIT_VERSION" in
  *$'\n'*|*$'\r'*) fail "kit version must not contain line breaks" ;;
esac
yaml_version="$(printf '%s' "$KIT_VERSION" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')"
escaped_version="$(printf '%s' "$yaml_version" | sed 's/[\\&|]/\\&/g')"
escaped_date="$(date +%F | sed 's/[&|]/\\&/g')"
case "$SANDBOX" in
  "") isolation_text='Not decided yet. The `kickoff` skill asks; install with `scripts/add-sandbox.sh`.' ;;
  none) isolation_text="Level: none. Decided at install on $(date +%F). Reason: <!-- fill in -->" ;;
  agent) isolation_text="Level: agent. Installed $(date +%F) by \`scripts/install.sh\`; covers Claude Code only. Reason: <!-- fill in -->" ;;
  container) isolation_text="Level: container. Installed $(date +%F) by \`scripts/install.sh\`; covers Claude Code only. Reason: <!-- fill in -->" ;;
esac
escaped_isolation="$(printf '%s' "$isolation_text" | sed 's/[\\&|]/\\&/g')"
case "$MODE" in
  "") mode_lines=('Not decided yet. The `kickoff` skill asks; install factory mode with `scripts/add-factory.sh`.') ;;
  human-led) mode_lines=('mode: human-led' '' "Decided at install on $(date +%F). Reason: <!-- fill in -->") ;;
  factory) mode_lines=('mode: factory' 'autonomy_ceiling: micro' 'merge: pr-only' 'deploy: human' '' "Installed $(date +%F) by \`scripts/install.sh\`. Reason: <!-- fill in -->") ;;
esac
product_tmp="$(mktemp "$TARGET/.product-workflow-kit.XXXXXX")"
trap 'rm -f "$product_tmp" "$product_tmp.mode"' EXIT
sed \
  -e "s|{{WORKFLOW_KIT_VERSION}}|$escaped_version|g" \
  -e "s|{{DATE}}|$escaped_date|g" \
  -e "s|{{AGENT_ISOLATION}}|$escaped_isolation|g" \
  "$KIT_ROOT/templates/product/PRODUCT.md" > "$product_tmp"
# The operating mode spans several lines that the factory workflow parses, so it
# replaces its placeholder line as a whole instead of going through sed.
mode_block="$(printf '%s\n' "${mode_lines[@]}")"
MODE_BLOCK="$mode_block" awk '$0 == "{{OPERATING_MODE}}" { print ENVIRON["MODE_BLOCK"]; next } { print }' "$product_tmp" > "$product_tmp.mode"
mv "$product_tmp.mode" "$product_tmp"
mv "$product_tmp" "$TARGET/PRODUCT.md"
trap - EXIT

# Skills link to kit documentation outside their own directory (../../docs,
# ../../agents). Those files are not installed, so the links point to the kit
# repository at the installed tag or commit instead.
kit_repo_url() {
  local url
  url="$(git -C "$KIT_ROOT" remote get-url origin 2>/dev/null || true)"
  case "$url" in
    git@github.com:*) url="https://github.com/${url#git@github.com:}" ;;
    https://github.com/*) ;;
    *) url="https://github.com/andreasspiegler/product-workflow-kit" ;;
  esac
  printf '%s' "${url%.git}"
}
KIT_LINK_REF="$(git -C "$KIT_ROOT" describe --tags --exact-match 2>/dev/null || git -C "$KIT_ROOT" rev-parse HEAD 2>/dev/null || printf 'main')"
KIT_BLOB_URL="$(kit_repo_url)/blob/$KIT_LINK_REF"
escaped_blob_url="$(printf '%s' "$KIT_BLOB_URL" | sed 's/[\\&#]/\\&/g')"

rewrite_kit_links() {
  local file="$1"
  local tmp
  tmp="$(mktemp "$file.XXXXXX")"
  sed -E "s#\]\(\.\./\.\./([^)]*)\)#](${escaped_blob_url}/\1)#g" "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

for runtime in "${RUNTIMES[@]}"; do
  skill_dir="$(runtime_skill_dir "$runtime")"
  mkdir -p "$TARGET/$skill_dir"
  for skill in "${SKILLS[@]}"; do
    cp -R "$KIT_ROOT/skills/$skill" "$TARGET/$skill_dir/$skill"
    while IFS= read -r -d '' markdown_file; do
      rewrite_kit_links "$markdown_file"
    done < <(find "$TARGET/$skill_dir/$skill" -type f -name '*.md' -print0)
  done
done

SKIPPED_AGENT_RUNTIMES=()
if [[ ${#AGENTS[@]} -gt 0 ]]; then
  for runtime in "${RUNTIMES[@]}"; do
    agent_dir="$(runtime_agent_dir "$runtime")"
    if [[ -z "$agent_dir" ]]; then
      SKIPPED_AGENT_RUNTIMES+=("$runtime")
      continue
    fi
    mkdir -p "$TARGET/$agent_dir"
    for agent in "${AGENTS[@]}"; do
      if [[ "$runtime" == claude ]]; then
        cp "$KIT_ROOT/agents/$agent.md" "$TARGET/$agent_dir/$agent.md"
      else
        # The `model:` line is a Claude Code alias (opus, sonnet, haiku). OpenCode
        # expects provider/model IDs, so its agents inherit the configured model.
        awk 'NR == 1 && $0 == "---" { fm = 1 } fm && NR > 1 && $0 == "---" { fm = 0 } !(fm && /^model:/) { print }' \
          "$KIT_ROOT/agents/$agent.md" > "$TARGET/$agent_dir/$agent.md"
      fi
    done
  done
fi

if [[ -n "$SANDBOX" && "$SANDBOX" != none ]]; then
  "$KIT_ROOT/scripts/add-sandbox.sh" --target "$TARGET" --level "$SANDBOX" ${SANDBOX_ARGS[@]+"${SANDBOX_ARGS[@]}"}
fi

if [[ "$MODE" == factory ]]; then
  if [[ -n "$STACK" ]]; then
    "$KIT_ROOT/scripts/add-factory.sh" --target "$TARGET" --stack "$STACK"
  else
    "$KIT_ROOT/scripts/add-factory.sh" --target "$TARGET"
  fi
fi

printf 'Installed Product Workflow Kit %s into %s\n' "$KIT_VERSION" "$TARGET"
printf 'Configured runtimes: %s\n' "${RUNTIMES[*]}"
printf 'Installed skills: %s\n' "${SKILLS[*]}"
if [[ ${#AGENTS[@]} -gt 0 ]]; then
  printf 'Installed agents: %s\n' "${AGENTS[*]}"
  if [[ ${#SKIPPED_AGENT_RUNTIMES[@]} -gt 0 ]]; then
    printf 'Skipped agents for runtime(s) without a subagent directory: %s\n' "${SKIPPED_AGENT_RUNTIMES[*]}"
  fi
fi
[[ -n "$SANDBOX" ]] || printf 'Agent isolation not decided yet; the kickoff skill asks (scripts/add-sandbox.sh).\n'
[[ -n "$MODE" ]] || printf 'Operating mode not decided yet; the kickoff skill asks (scripts/add-factory.sh).\n'
printf 'No global configuration, hooks, plugins, permissions, or connectors were changed.\n'
printf 'Note: workflow files are internal. Exclude them from your deployment (see AGENTS.md).\n'
