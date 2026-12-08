#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/install-user.sh [options]
  scripts/install-user.sh --uninstall [--claude-home <dir>]

Install the Product Workflow Kit's guest mode for Claude Code at user level, so
its working rules, skills, and role agents are available in repositories that
do not use the kit and must not receive kit files. Nothing is written into any
repository.

What it installs into the Claude Code user directory:
  CLAUDE.md                  A marked block with the kit's working rules and
                             model routing. Text outside the block is kept.
  skills/kit-<name>/         Guest copies of selected kit skills. The prefix
                             keeps them from shadowing a kit product's own,
                             pinned skills, because a personal skill would
                             otherwise take precedence over a project skill.
  agents/<name>.md           Role agents with their model routing. A project
                             agent with the same name takes precedence.
  product-workflow-kit.manifest
                             What this script installed, so an update or an
                             uninstall touches nothing else.

Running it again updates the installation to the current kit checkout.

Options:
  --skill <name>             Install one kit skill; repeat to choose several.
                             Default: feature, requirements-quality,
                             quality-release, product-design, retro.
  --agent <name>             Install one role agent; repeat to choose several.
                             Default: every agent in agents/.
  --no-agents                Install no role agents.
  --context-dir <dir>        Private folder for per-project context outside
                             any repository. Default: ~/.product-context. The
                             script does not create it.
  --claude-home <dir>        Claude Code user directory. Default:
                             $CLAUDE_CONFIG_DIR, else ~/.claude.
  --kit-version <version>    Record an explicit kit version instead of the
                             nearest Git tag or commit.
  --uninstall                Remove everything the manifest lists and the
                             marked CLAUDE.md block. The context folder stays.
  --help                     Show this help.

Examples:
  scripts/install-user.sh
  scripts/install-user.sh --skill feature --skill quality-release --no-agents
  scripts/install-user.sh --uninstall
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

# Bash 5.2 and later treat & in a pattern substitution as the matched text.
shopt -u patsub_replacement 2>/dev/null || true

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CONTEXT_DIR="$HOME/.product-context"
KIT_VERSION=""
REQUESTED_SKILLS=()
REQUESTED_AGENTS=()
NO_AGENTS=false
UNINSTALL=false
DEFAULT_SKILLS=(feature requirements-quality quality-release product-design retro)
# These belong to kit products: kickoff creates the kit files and factory-run
# runs inside the factory workflow.
PRODUCT_ONLY_SKILLS=(kickoff factory-run)

while [[ $# -gt 0 ]]; do
  case "$1" in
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
    --no-agents)
      NO_AGENTS=true
      shift
      ;;
    --context-dir)
      [[ $# -ge 2 ]] || fail "--context-dir requires a directory"
      CONTEXT_DIR="$2"
      shift 2
      ;;
    --claude-home)
      [[ $# -ge 2 ]] || fail "--claude-home requires a directory"
      CLAUDE_HOME="$2"
      shift 2
      ;;
    --kit-version)
      [[ $# -ge 2 ]] || fail "--kit-version requires a value"
      KIT_VERSION="$2"
      shift 2
      ;;
    --uninstall)
      UNINSTALL=true
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      fail "unknown option: $1 (see --help)"
      ;;
  esac
done

[[ "$NO_AGENTS" == false || ${#REQUESTED_AGENTS[@]} -eq 0 ]] || fail "--no-agents cannot be combined with --agent"
[[ "$CONTEXT_DIR" == /* ]] || fail "--context-dir must be an absolute path"

MANIFEST="$CLAUDE_HOME/product-workflow-kit.manifest"
MEMORY_FILE="$CLAUDE_HOME/CLAUDE.md"
BLOCK_BEGIN='<!-- product-workflow-kit:begin -->'
BLOCK_END='<!-- product-workflow-kit:end -->'

OLD_SKILLS=()
OLD_AGENTS=()
if [[ -f "$MANIFEST" ]]; then
  while read -r kind name; do
    case "$kind" in
      skill) OLD_SKILLS+=("$name") ;;
      agent) OLD_AGENTS+=("$name") ;;
    esac
  done < "$MANIFEST"
fi

# Remove the marked block and the blank lines that separated it from the rest.
remove_block() {
  [[ -f "$MEMORY_FILE" ]] || return 0
  grep -Fxq "$BLOCK_BEGIN" "$MEMORY_FILE" || return 0
  local tmp
  tmp="$(mktemp "$MEMORY_FILE.XXXXXX")"
  awk -v begin="$BLOCK_BEGIN" -v end="$BLOCK_END" '
    $0 == begin { skip = 1; blank = 0; next }
    skip && $0 == end { skip = 0; next }
    skip { next }
    /^$/ { blank++; next }
    { while (blank > 0) { print ""; blank-- } print }
  ' "$MEMORY_FILE" > "$tmp"
  cat "$tmp" > "$MEMORY_FILE"
  rm -f "$tmp"
}

remove_installed() {
  local name
  for name in ${OLD_SKILLS[@]+"${OLD_SKILLS[@]}"}; do
    rm -rf "${CLAUDE_HOME:?}/skills/kit-$name"
  done
  for name in ${OLD_AGENTS[@]+"${OLD_AGENTS[@]}"}; do
    rm -f "$CLAUDE_HOME/agents/$name.md"
  done
}

if [[ "$UNINSTALL" == true ]]; then
  [[ -f "$MANIFEST" ]] || grep -Fxqs "$BLOCK_BEGIN" "$MEMORY_FILE" || fail "no guest-mode installation found in $CLAUDE_HOME"
  remove_installed
  remove_block
  if [[ -f "$MEMORY_FILE" && ! -s "$MEMORY_FILE" ]]; then
    rm -f "$MEMORY_FILE"
  fi
  rm -f "$MANIFEST"
  printf 'Removed the Product Workflow Kit guest mode from %s\n' "$CLAUDE_HOME"
  printf 'The private context folder was left unchanged.\n'
  exit 0
fi

if [[ ${#REQUESTED_SKILLS[@]} -gt 0 ]]; then
  SKILLS=("${REQUESTED_SKILLS[@]}")
else
  SKILLS=("${DEFAULT_SKILLS[@]}")
fi
for skill in "${SKILLS[@]}"; do
  [[ -f "$KIT_ROOT/skills/$skill/SKILL.md" ]] || fail "unknown skill: $skill"
  ! has_value "$skill" "${PRODUCT_ONLY_SKILLS[@]}" || fail "$skill works only inside a kit product and has no guest mode"
done

AGENTS=()
if [[ "$NO_AGENTS" == false ]]; then
  if [[ ${#REQUESTED_AGENTS[@]} -gt 0 ]]; then
    AGENTS=("${REQUESTED_AGENTS[@]}")
  else
    for agent_file in "$KIT_ROOT"/agents/*.md; do
      agent="$(basename "$agent_file" .md)"
      if [[ "$agent" != README ]]; then
        AGENTS+=("$agent")
      fi
    done
  fi
fi
for agent in ${AGENTS[@]+"${AGENTS[@]}"}; do
  [[ "$agent" != README && -f "$KIT_ROOT/agents/$agent.md" ]] || fail "unknown agent: $agent"
done

if [[ -z "$KIT_VERSION" ]]; then
  KIT_VERSION="$(git -C "$KIT_ROOT" describe --tags --always 2>/dev/null || true)"
fi
[[ -n "$KIT_VERSION" ]] || fail "could not determine kit version; pass --kit-version explicitly"

# Never replace a skill or agent that this script did not install.
for skill in "${SKILLS[@]}"; do
  if [[ -e "$CLAUDE_HOME/skills/kit-$skill" ]] && { [[ ${#OLD_SKILLS[@]} -eq 0 ]] || ! has_value "$skill" "${OLD_SKILLS[@]}"; }; then
    fail "refusing to overwrite $CLAUDE_HOME/skills/kit-$skill, which this script did not install"
  fi
done
for agent in ${AGENTS[@]+"${AGENTS[@]}"}; do
  if [[ -e "$CLAUDE_HOME/agents/$agent.md" ]] && { [[ ${#OLD_AGENTS[@]} -eq 0 ]] || ! has_value "$agent" "${OLD_AGENTS[@]}"; }; then
    fail "refusing to overwrite $CLAUDE_HOME/agents/$agent.md, which this script did not install"
  fi
done
if [[ -f "$MEMORY_FILE" ]]; then
  begin_count="$(grep -Fxc "$BLOCK_BEGIN" "$MEMORY_FILE" || true)"
  end_count="$(grep -Fxc "$BLOCK_END" "$MEMORY_FILE" || true)"
  [[ "$begin_count" == "$end_count" && "$begin_count" -le 1 ]] || fail "$MEMORY_FILE has a damaged guest-mode block; fix its markers by hand"
fi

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

if [[ "$CONTEXT_DIR" == "$HOME" || "$CONTEXT_DIR" == "$HOME"/* ]]; then
  CONTEXT_DISPLAY="~${CONTEXT_DIR#"$HOME"}"
else
  CONTEXT_DISPLAY="$CONTEXT_DIR"
fi

join_names() {
  local prefix="$1" result="" name
  shift
  for name in "$@"; do
    result+="${result:+, }\`$prefix$name\`"
  done
  printf '%s' "${result:-none installed}"
}

render() {
  local text
  text="$(cat "$1")"
  text="${text//\{\{KIT_VERSION\}\}/$KIT_VERSION}"
  text="${text//\{\{CONTEXT_DIR\}\}/$CONTEXT_DISPLAY}"
  text="${text//\{\{SKILLS\}\}/$(join_names kit- "${SKILLS[@]}")}"
  text="${text//\{\{AGENTS\}\}/$(join_names '' ${AGENTS[@]+"${AGENTS[@]}"})}"
  text="${text//\{\{SKILL\}\}/${2:-}}"
  printf '%s\n' "$text"
}

# The guest copy gets a prefixed name, a description that says what it is, and
# a guest-mode section right after its title.
install_skill() {
  local skill="$1"
  local dest="$CLAUDE_HOME/skills/kit-$skill"
  local guest_section markdown_file tmp
  cp -R "$KIT_ROOT/skills/$skill" "$dest"
  guest_section="$(render "$KIT_ROOT/templates/user/guest-skill.md" "$skill")"
  tmp="$(mktemp "$dest/SKILL.md.XXXXXX")"
  GUEST_SECTION="$guest_section" SKILL_NAME="$skill" awk '
    NR == 1 && $0 == "---" { frontmatter = 1; print; next }
    frontmatter && $0 == "---" { frontmatter = 0; print; next }
    frontmatter && $0 == "name: " ENVIRON["SKILL_NAME"] { print "name: kit-" ENVIRON["SKILL_NAME"]; next }
    frontmatter && $0 == "description: >-" {
      print
      print "  Guest copy of the Product Workflow Kit skill `" ENVIRON["SKILL_NAME"] "` for"
      print "  repositories that do not use the kit; in a kit product, use its own"
      print "  `" ENVIRON["SKILL_NAME"] "` skill."
      next
    }
    !frontmatter && !titled && /^# / { print; print ""; print ENVIRON["GUEST_SECTION"]; titled = 1; next }
    { print }
  ' "$dest/SKILL.md" > "$tmp"
  mv "$tmp" "$dest/SKILL.md"
  grep -Fxq "name: kit-$skill" "$dest/SKILL.md" || fail "could not rename skill $skill; check its frontmatter"
  grep -Fxq '## Guest mode' "$dest/SKILL.md" || fail "could not add the guest-mode section to skill $skill"
  while IFS= read -r -d '' markdown_file; do
    tmp="$(mktemp "$markdown_file.XXXXXX")"
    sed -E "s#\]\(\.\./\.\./([^)]*)\)#](${escaped_blob_url}/\1)#g" "$markdown_file" > "$tmp"
    cat "$tmp" > "$markdown_file"
    rm -f "$tmp"
  done < <(find "$dest" -type f -name '*.md' -print0)
}

mkdir -p "$CLAUDE_HOME/skills"
[[ ${#AGENTS[@]} -eq 0 ]] || mkdir -p "$CLAUDE_HOME/agents"

# An update replaces everything the previous run installed.
remove_installed
for skill in "${SKILLS[@]}"; do
  install_skill "$skill"
done
for agent in ${AGENTS[@]+"${AGENTS[@]}"}; do
  cp "$KIT_ROOT/agents/$agent.md" "$CLAUDE_HOME/agents/$agent.md"
done

block="$(printf '%s\n%s\n%s' "$BLOCK_BEGIN" "$(render "$KIT_ROOT/templates/user/CLAUDE.md")" "$BLOCK_END")"
remove_block
if [[ -s "$MEMORY_FILE" ]]; then
  printf '\n%s\n' "$block" >> "$MEMORY_FILE"
else
  printf '%s\n' "$block" > "$MEMORY_FILE"
fi

{
  printf 'version %s\n' "$KIT_VERSION"
  for skill in "${SKILLS[@]}"; do printf 'skill %s\n' "$skill"; done
  for agent in ${AGENTS[@]+"${AGENTS[@]}"}; do printf 'agent %s\n' "$agent"; done
} > "$MANIFEST"

printf 'Installed Product Workflow Kit %s guest mode into %s\n' "$KIT_VERSION" "$CLAUDE_HOME"
printf 'Working rules: marked block in %s\n' "$MEMORY_FILE"
printf 'Skills: %s\n' "$(join_names kit- "${SKILLS[@]}" | tr -d '`')"
printf 'Agents: %s\n' "$(join_names '' ${AGENTS[@]+"${AGENTS[@]}"} | tr -d '`')"
printf 'Private project context: %s/<project>/ (created only when you approve the first entry)\n' "$CONTEXT_DISPLAY"
printf 'No repository was changed. Remove it all again with --uninstall.\n'
