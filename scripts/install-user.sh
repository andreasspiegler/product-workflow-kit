#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/install-user.sh [--runtime <claude|codex|opencode>]... [options]
  scripts/install-user.sh --uninstall

Install the Product Workflow Kit's guest mode at user level, so its working
rules, skills, and role agents are available in repositories that do not use
the kit and must not receive kit files. Nothing is written into any repository.

The working rules live in one runtime-neutral file, and each selected runtime's
user-level instructions point at it:

  <kit-home>/AGENTS.md       The working rules and model routing.
  <kit-home>/manifest        What this script installed, so an update or an
                             uninstall touches nothing else.
  claude                     A marked block in ~/.claude/CLAUDE.md that imports
                             <kit-home>/AGENTS.md, plus guest copies of the
                             kit skills (skills/kit-<name>/) and the role
                             agents (agents/<name>.md). The kit- prefix keeps
                             a personal skill from shadowing a kit product's
                             own, pinned skill of the same name.
  codex                      A marked block in ~/.codex/AGENTS.md with the
                             rules, since Codex has no import syntax.
  opencode                   A marked block in ~/.config/opencode/AGENTS.md
                             with the rules. While that file exists, OpenCode
                             no longer falls back to ~/.claude/CLAUDE.md.

Text outside the marked blocks is kept. Running the script again updates the
installation to the current kit checkout.

Options:
  --runtime <name>           claude, codex, or opencode; repeat for several.
                             Default: claude.
  --skill <name>             Install one kit skill (claude only); repeat to
                             choose several. Default: feature,
                             requirements-quality, quality-release,
                             product-design, retro.
  --agent <name>             Install one role agent (claude only); repeat to
                             choose several. Default: every agent in agents/.
  --no-agents                Install no role agents.
  --context-dir <dir>        Private folder for per-project context outside
                             any repository. Default: ~/.product-context. The
                             script does not create it.
  --kit-home <dir>           Default: $XDG_CONFIG_HOME/product-workflow-kit,
                             else ~/.config/product-workflow-kit.
  --claude-home <dir>        Default: $CLAUDE_CONFIG_DIR, else ~/.claude.
  --codex-home <dir>         Default: $CODEX_HOME, else ~/.codex.
  --opencode-home <dir>      Default: $XDG_CONFIG_HOME/opencode, else
                             ~/.config/opencode.
  --kit-version <version>    Record an explicit kit version instead of the
                             nearest Git tag or commit.
  --uninstall                Remove everything the manifest lists. The context
                             folder stays.
  --help                     Show this help.

Examples:
  scripts/install-user.sh
  scripts/install-user.sh --runtime claude --runtime codex --runtime opencode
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
CONFIG_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}"
KIT_HOME="$CONFIG_ROOT/product-workflow-kit"
CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CODEX_HOME_DIR="${CODEX_HOME:-$HOME/.codex}"
OPENCODE_HOME="$CONFIG_ROOT/opencode"
CONTEXT_DIR="$HOME/.product-context"
KIT_VERSION=""
RUNTIMES=()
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
    --no-agents) NO_AGENTS=true; shift ;;
    --context-dir)
      [[ $# -ge 2 ]] || fail "--context-dir requires a directory"
      CONTEXT_DIR="$2"; shift 2 ;;
    --kit-home)
      [[ $# -ge 2 ]] || fail "--kit-home requires a directory"
      KIT_HOME="$2"; shift 2 ;;
    --claude-home)
      [[ $# -ge 2 ]] || fail "--claude-home requires a directory"
      CLAUDE_HOME="$2"; shift 2 ;;
    --codex-home)
      [[ $# -ge 2 ]] || fail "--codex-home requires a directory"
      CODEX_HOME_DIR="$2"; shift 2 ;;
    --opencode-home)
      [[ $# -ge 2 ]] || fail "--opencode-home requires a directory"
      OPENCODE_HOME="$2"; shift 2 ;;
    --kit-version)
      [[ $# -ge 2 ]] || fail "--kit-version requires a value"
      KIT_VERSION="$2"; shift 2 ;;
    --uninstall) UNINSTALL=true; shift ;;
    --help|-h) usage; exit 0 ;;
    *) fail "unknown option: $1 (see --help)" ;;
  esac
done

[[ ${#RUNTIMES[@]} -gt 0 ]] || RUNTIMES=(claude)
[[ "$NO_AGENTS" == false || ${#REQUESTED_AGENTS[@]} -eq 0 ]] || fail "--no-agents cannot be combined with --agent"
[[ "$CONTEXT_DIR" == /* ]] || fail "--context-dir must be an absolute path"
for dir in "$KIT_HOME" "$CLAUDE_HOME" "$CODEX_HOME_DIR" "$OPENCODE_HOME"; do
  [[ "$dir" == /* ]] || fail "directory options must be absolute paths: $dir"
done

MANIFEST="$KIT_HOME/manifest"
RULES_FILE="$KIT_HOME/AGENTS.md"
BLOCK_BEGIN='<!-- product-workflow-kit:begin -->'
BLOCK_END='<!-- product-workflow-kit:end -->'

# The previous installation, as recorded in the manifest.
OLD_RUNTIMES=()
OLD_SKILLS=()
OLD_AGENTS=()
OLD_HOME_claude=""
OLD_HOME_codex=""
OLD_HOME_opencode=""
if [[ -f "$MANIFEST" ]]; then
  while read -r kind first rest; do
    case "$kind" in
      runtime)
        case "$first" in
          claude) OLD_HOME_claude="$rest" ;;
          codex) OLD_HOME_codex="$rest" ;;
          opencode) OLD_HOME_opencode="$rest" ;;
          *) continue ;;
        esac
        OLD_RUNTIMES+=("$first")
        ;;
      skill) OLD_SKILLS+=("$first") ;;
      agent) OLD_AGENTS+=("$first") ;;
    esac
  done < "$MANIFEST"
fi

runtime_home() {
  case "$1" in
    claude) printf '%s' "$CLAUDE_HOME" ;;
    codex) printf '%s' "$CODEX_HOME_DIR" ;;
    opencode) printf '%s' "$OPENCODE_HOME" ;;
  esac
}

instructions_file() {
  case "$1" in
    claude) printf '%s/CLAUDE.md' "$2" ;;
    codex|opencode) printf '%s/AGENTS.md' "$2" ;;
  esac
}

# Remove the marked block and the blank lines that separated it from the rest;
# delete the file when nothing else was in it.
remove_block() {
  local file="$1" tmp
  [[ -f "$file" ]] || return 0
  grep -Fxq "$BLOCK_BEGIN" "$file" || return 0
  tmp="$(mktemp "$file.XXXXXX")"
  awk -v begin="$BLOCK_BEGIN" -v end="$BLOCK_END" '
    $0 == begin { skip = 1; blank = 0; next }
    skip && $0 == end { skip = 0; next }
    skip { next }
    /^$/ { blank++; next }
    { while (blank > 0) { print ""; blank-- } print }
  ' "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
  [[ -s "$file" ]] || rm -f "$file"
}

write_block() {
  local file="$1" content="$2"
  mkdir -p "$(dirname "$file")"
  remove_block "$file"
  if [[ -s "$file" ]]; then
    printf '\n%s\n%s\n%s\n' "$BLOCK_BEGIN" "$content" "$BLOCK_END" >> "$file"
  else
    printf '%s\n%s\n%s\n' "$BLOCK_BEGIN" "$content" "$BLOCK_END" > "$file"
  fi
}

check_block() {
  local file="$1" begin_count end_count
  [[ -f "$file" ]] || return 0
  begin_count="$(grep -Fxc "$BLOCK_BEGIN" "$file" || true)"
  end_count="$(grep -Fxc "$BLOCK_END" "$file" || true)"
  [[ "$begin_count" == "$end_count" && "$begin_count" -le 1 ]] || fail "$file has a damaged guest-mode block; fix its markers by hand"
}

# Undo everything the previous installation recorded.
remove_previous() {
  local runtime home name
  for runtime in ${OLD_RUNTIMES[@]+"${OLD_RUNTIMES[@]}"}; do
    case "$runtime" in
      claude) home="$OLD_HOME_claude" ;;
      codex) home="$OLD_HOME_codex" ;;
      opencode) home="$OLD_HOME_opencode" ;;
    esac
    remove_block "$(instructions_file "$runtime" "$home")"
  done
  home="${OLD_HOME_claude:-$CLAUDE_HOME}"
  for name in ${OLD_SKILLS[@]+"${OLD_SKILLS[@]}"}; do
    rm -rf "${home:?}/skills/kit-$name"
  done
  for name in ${OLD_AGENTS[@]+"${OLD_AGENTS[@]}"}; do
    rm -f "$home/agents/$name.md"
  done
}

if [[ "$UNINSTALL" == true ]]; then
  [[ -f "$MANIFEST" ]] || fail "no guest-mode installation found (missing $MANIFEST)"
  remove_previous
  rm -f "$RULES_FILE" "$MANIFEST"
  rmdir "$KIT_HOME" 2>/dev/null || true
  printf 'Removed the Product Workflow Kit guest mode (%s).\n' "${OLD_RUNTIMES[*]:-no runtimes}"
  printf 'The private context folder was left unchanged.\n'
  exit 0
fi

INSTALL_CLAUDE=false
has_value claude "${RUNTIMES[@]}" && INSTALL_CLAUDE=true
if [[ "$INSTALL_CLAUDE" == false && ( ${#REQUESTED_SKILLS[@]} -gt 0 || ${#REQUESTED_AGENTS[@]} -gt 0 ) ]]; then
  fail "--skill and --agent install Claude Code skills and agents; add --runtime claude"
fi

SKILLS=()
AGENTS=()
if [[ "$INSTALL_CLAUDE" == true ]]; then
  if [[ ${#REQUESTED_SKILLS[@]} -gt 0 ]]; then
    SKILLS=("${REQUESTED_SKILLS[@]}")
  else
    SKILLS=("${DEFAULT_SKILLS[@]}")
  fi
  for skill in "${SKILLS[@]}"; do
    [[ -f "$KIT_ROOT/skills/$skill/SKILL.md" ]] || fail "unknown skill: $skill"
    ! has_value "$skill" "${PRODUCT_ONLY_SKILLS[@]}" || fail "$skill works only inside a kit product and has no guest mode"
  done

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

  # Never replace a skill or agent that this script did not install.
  same_claude_home=false
  [[ "$OLD_HOME_claude" == "$CLAUDE_HOME" ]] && same_claude_home=true
  for skill in "${SKILLS[@]}"; do
    if [[ -e "$CLAUDE_HOME/skills/kit-$skill" ]] && { [[ "$same_claude_home" == false || ${#OLD_SKILLS[@]} -eq 0 ]] || ! has_value "$skill" "${OLD_SKILLS[@]}"; }; then
      fail "refusing to overwrite $CLAUDE_HOME/skills/kit-$skill, which this script did not install"
    fi
  done
  for agent in ${AGENTS[@]+"${AGENTS[@]}"}; do
    if [[ -e "$CLAUDE_HOME/agents/$agent.md" ]] && { [[ "$same_claude_home" == false || ${#OLD_AGENTS[@]} -eq 0 ]] || ! has_value "$agent" "${OLD_AGENTS[@]}"; }; then
      fail "refusing to overwrite $CLAUDE_HOME/agents/$agent.md, which this script did not install"
    fi
  done
fi

for runtime in "${RUNTIMES[@]}"; do
  check_block "$(instructions_file "$runtime" "$(runtime_home "$runtime")")"
done

if [[ -z "$KIT_VERSION" ]]; then
  KIT_VERSION="$(git -C "$KIT_ROOT" describe --tags --always 2>/dev/null || true)"
fi
[[ -n "$KIT_VERSION" ]] || fail "could not determine kit version; pass --kit-version explicitly"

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

display_path() {
  if [[ "$1" == "$HOME" || "$1" == "$HOME"/* ]]; then
    printf '~%s' "${1#"$HOME"}"
  else
    printf '%s' "$1"
  fi
}
CONTEXT_DISPLAY="$(display_path "$CONTEXT_DIR")"
RULES_DISPLAY="$(display_path "$RULES_FILE")"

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
  text="${text//\{\{AGENTS_FILE\}\}/${RULES_DISPLAY// /\\ }}"
  text="${text//\{\{SKILLS\}\}/$(join_names kit- ${SKILLS[@]+"${SKILLS[@]}"})}"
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

# An update first removes everything the previous run installed.
remove_previous

mkdir -p "$KIT_HOME"
render "$KIT_ROOT/templates/user/AGENTS.md" > "$RULES_FILE"
RULES="$(cat "$RULES_FILE")"

NOTES=()
for runtime in "${RUNTIMES[@]}"; do
  home="$(runtime_home "$runtime")"
  file="$(instructions_file "$runtime" "$home")"
  case "$runtime" in
    claude)
      mkdir -p "$CLAUDE_HOME/skills"
      for skill in "${SKILLS[@]}"; do
        install_skill "$skill"
      done
      if [[ ${#AGENTS[@]} -gt 0 ]]; then
        mkdir -p "$CLAUDE_HOME/agents"
        for agent in "${AGENTS[@]}"; do
          cp "$KIT_ROOT/agents/$agent.md" "$CLAUDE_HOME/agents/$agent.md"
        done
      fi
      write_block "$file" "$(render "$KIT_ROOT/templates/user/CLAUDE.md")"
      ;;
    codex)
      write_block "$file" "$RULES"
      if [[ -s "$home/AGENTS.override.md" ]]; then
        NOTES+=("Codex reads $home/AGENTS.override.md instead of AGENTS.md while it is not empty, so it will not see the guest mode.")
      fi
      ;;
    opencode)
      write_block "$file" "$RULES"
      ;;
  esac
done
if has_value claude "${RUNTIMES[@]}" && ! has_value opencode "${RUNTIMES[@]}" && [[ ! -e "$(instructions_file opencode "$OPENCODE_HOME")" && -d "$OPENCODE_HOME" ]]; then
  NOTES+=("OpenCode falls back to ~/.claude/CLAUDE.md, whose import it cannot resolve; add --runtime opencode to give it the rules.")
fi

{
  printf 'version %s\n' "$KIT_VERSION"
  for runtime in "${RUNTIMES[@]}"; do printf 'runtime %s %s\n' "$runtime" "$(runtime_home "$runtime")"; done
  for skill in ${SKILLS[@]+"${SKILLS[@]}"}; do printf 'skill %s\n' "$skill"; done
  for agent in ${AGENTS[@]+"${AGENTS[@]}"}; do printf 'agent %s\n' "$agent"; done
} > "$MANIFEST"

printf 'Installed Product Workflow Kit %s guest mode.\n' "$KIT_VERSION"
printf 'Working rules: %s\n' "$RULES_FILE"
for runtime in "${RUNTIMES[@]}"; do
  printf '  %s: marked block in %s\n' "$runtime" "$(instructions_file "$runtime" "$(runtime_home "$runtime")")"
done
if [[ "$INSTALL_CLAUDE" == true ]]; then
  printf 'Claude Code skills: %s\n' "$(join_names kit- "${SKILLS[@]}" | tr -d '`')"
  printf 'Claude Code agents: %s\n' "$(join_names '' ${AGENTS[@]+"${AGENTS[@]}"} | tr -d '`')"
fi
printf 'Private project context: %s/<project>/ (created only when you approve the first entry)\n' "$CONTEXT_DISPLAY"
for note in ${NOTES[@]+"${NOTES[@]}"}; do
  printf 'Note: %s\n' "$note"
done
printf 'No repository was changed. Remove it all again with --uninstall.\n'
