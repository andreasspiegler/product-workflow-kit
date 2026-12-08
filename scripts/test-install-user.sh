#!/usr/bin/env bash

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TEMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/product-workflow-kit-user-test.XXXXXX")"
FAKE_HOME="$TEMP_ROOT/home"
KIT_HOME="$FAKE_HOME/.config/product-workflow-kit"
CLAUDE_HOME="$FAKE_HOME/.claude"
CODEX_DIR="$FAKE_HOME/.codex"
OPENCODE_DIR="$FAKE_HOME/.config/opencode"
INSTALL=(env HOME="$FAKE_HOME" "$KIT_ROOT/scripts/install-user.sh"
  --kit-home "$KIT_HOME" --claude-home "$CLAUDE_HOME"
  --codex-home "$CODEX_DIR" --opencode-home "$OPENCODE_DIR"
  --kit-version smoke-test-version)

cleanup() {
  rm -rf "$TEMP_ROOT"
}
trap cleanup EXIT

fail() {
  printf 'User install smoke test failed: %s\n' "$*" >&2
  exit 1
}

assert_contains() {
  grep -Fq -- "$2" "$1" || fail "expected $1 to contain: $2"
}

assert_not_contains() {
  ! grep -Fq -- "$2" "$1" || fail "expected $1 not to contain: $2"
}

assert_count() {
  local count
  count="$(grep -Fxc -- "$2" "$1" || true)"
  [[ "$count" == "$3" ]] || fail "expected $3 line(s) '$2' in $1, found $count"
}

expect_failure() {
  local message="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    fail "$message"
  fi
}

BEGIN='<!-- product-workflow-kit:begin -->'

mkdir -p "$CLAUDE_HOME" "$CODEX_DIR" "$OPENCODE_DIR"
printf '# My rules\n\nAnswer in German.\n' > "$CLAUDE_HOME/CLAUDE.md"
printf '# Codex rules\n\nPrefer small diffs.\n' > "$CODEX_DIR/AGENTS.md"
cp "$CLAUDE_HOME/CLAUDE.md" "$TEMP_ROOT/original-claude.md"
cp "$CODEX_DIR/AGENTS.md" "$TEMP_ROOT/original-codex.md"

# Default: Claude Code only. The rules live in one file that CLAUDE.md imports.
output="$("${INSTALL[@]}")"
RULES="$KIT_HOME/AGENTS.md"
assert_contains "$RULES" 'Product Workflow Kit smoke-test-version'
assert_contains "$RULES" '## Working rules'
assert_contains "$RULES" '~/.product-context/<project>/'
assert_not_contains "$RULES" '{{'
assert_contains "$CLAUDE_HOME/CLAUDE.md" 'Answer in German.'
assert_count "$CLAUDE_HOME/CLAUDE.md" "$BEGIN" 1
assert_count "$CLAUDE_HOME/CLAUDE.md" '@~/.config/product-workflow-kit/AGENTS.md' 1
assert_contains "$CLAUDE_HOME/CLAUDE.md" '`kit-feature`'
assert_not_contains "$CLAUDE_HOME/CLAUDE.md" '## Working rules'
assert_not_contains "$CLAUDE_HOME/CLAUDE.md" '{{'
cmp -s "$CODEX_DIR/AGENTS.md" "$TEMP_ROOT/original-codex.md" || fail 'a Claude-only install changed the Codex instructions'
[[ ! -e "$OPENCODE_DIR/AGENTS.md" ]] || fail 'a Claude-only install created OpenCode instructions'
grep -Fq 'OpenCode falls back to ~/.claude/CLAUDE.md' <<<"$output" || fail 'missing note about the OpenCode fallback'

for skill in feature requirements-quality quality-release product-design retro; do
  skill_file="$CLAUDE_HOME/skills/kit-$skill/SKILL.md"
  [[ -f "$skill_file" ]] || fail "missing guest skill kit-$skill"
  assert_count "$skill_file" "name: kit-$skill" 1
  assert_count "$skill_file" '## Guest mode' 1
  assert_not_contains "$skill_file" '{{'
  ! grep -q '](\.\./\.\./' "$skill_file" || fail "kit-$skill still links outside its directory"
  python3 - "$skill_file" <<'PY' || fail "kit-$skill has invalid frontmatter"
import sys, yaml
text = open(sys.argv[1]).read()
meta = yaml.safe_load(text.split('---')[1])
assert meta['name'].startswith('kit-'), meta
assert meta['description'].startswith('Guest copy'), meta
PY
done
[[ ! -e "$CLAUDE_HOME/skills/kit-kickoff" ]] || fail 'kickoff must not be installed in guest mode'
assert_contains "$CLAUDE_HOME/agents/tech-lead.md" 'model: opus'
[[ ! -e "$CLAUDE_HOME/agents/README.md" ]] || fail 'the agents README must not be installed as an agent'

# Running it again updates in place instead of stacking blocks.
"${INSTALL[@]}" > /dev/null
assert_count "$CLAUDE_HOME/CLAUDE.md" "$BEGIN" 1
assert_count "$CLAUDE_HOME/CLAUDE.md" 'Answer in German.' 1

# All three runtimes: Codex and OpenCode get the rules as text, since they cannot import.
touch "$CODEX_DIR/AGENTS.override.md"
"${INSTALL[@]}" --runtime claude --runtime codex --runtime opencode > /dev/null
assert_contains "$CODEX_DIR/AGENTS.md" 'Prefer small diffs.'
assert_count "$CODEX_DIR/AGENTS.md" "$BEGIN" 1
assert_contains "$CODEX_DIR/AGENTS.md" '## Working rules'
assert_count "$OPENCODE_DIR/AGENTS.md" "$BEGIN" 1
assert_contains "$OPENCODE_DIR/AGENTS.md" '## Model routing'
printf 'local override\n' > "$CODEX_DIR/AGENTS.override.md"
output="$("${INSTALL[@]}" --runtime claude --runtime codex --runtime opencode)"
grep -Fq 'AGENTS.override.md' <<<"$output" || fail 'missing note about a non-empty Codex override file'
rm "$CODEX_DIR/AGENTS.override.md"

# A narrower selection removes what the previous run installed and is no longer wanted.
"${INSTALL[@]}" --runtime codex > /dev/null
cmp -s "$CLAUDE_HOME/CLAUDE.md" "$TEMP_ROOT/original-claude.md" || fail 'dropping claude did not restore CLAUDE.md'
[[ ! -e "$CLAUDE_HOME/skills/kit-feature" ]] || fail 'dropping claude left kit-feature behind'
[[ ! -e "$CLAUDE_HOME/agents/tech-lead.md" ]] || fail 'dropping claude left tech-lead behind'
[[ ! -e "$OPENCODE_DIR/AGENTS.md" ]] || fail 'dropping opencode left its instructions behind'
assert_count "$CODEX_DIR/AGENTS.md" "$BEGIN" 1

"${INSTALL[@]}" --skill feature --no-agents > /dev/null
[[ -d "$CLAUDE_HOME/skills/kit-feature" && ! -e "$CLAUDE_HOME/skills/kit-retro" ]] || fail 'narrowing the skills failed'
cmp -s "$CODEX_DIR/AGENTS.md" "$TEMP_ROOT/original-codex.md" || fail 'dropping codex did not restore its AGENTS.md'
assert_contains "$CLAUDE_HOME/CLAUDE.md" 'none installed'

# Files the script did not install are never replaced.
mkdir -p "$CLAUDE_HOME/skills/kit-retro" "$CLAUDE_HOME/agents"
printf 'mine\n' > "$CLAUDE_HOME/skills/kit-retro/SKILL.md"
printf 'mine\n' > "$CLAUDE_HOME/agents/qa-lead.md"
printf 'mine\n' > "$CLAUDE_HOME/agents/research-agent.md"
expect_failure 'installer replaced a foreign skill' "${INSTALL[@]}" --skill retro --no-agents
expect_failure 'installer replaced a foreign agent' "${INSTALL[@]}" --skill feature --agent qa-lead
assert_contains "$CLAUDE_HOME/skills/kit-retro/SKILL.md" 'mine'
assert_contains "$CLAUDE_HOME/agents/qa-lead.md" 'mine'
expect_failure 'installer accepted a product-only skill' "${INSTALL[@]}" --skill kickoff
expect_failure 'installer accepted --no-agents with --agent' "${INSTALL[@]}" --no-agents --agent tech-lead
expect_failure 'installer accepted --skill without claude' "${INSTALL[@]}" --runtime codex --skill feature
expect_failure 'installer accepted an unknown runtime' "${INSTALL[@]}" --runtime cursor

# Uninstall restores the user's own files and leaves foreign files alone.
"${INSTALL[@]}" --runtime claude --runtime codex --runtime opencode --skill feature --agent tech-lead > /dev/null
"${INSTALL[@]}" --uninstall > /dev/null
cmp -s "$CLAUDE_HOME/CLAUDE.md" "$TEMP_ROOT/original-claude.md" || fail 'uninstall did not restore the original CLAUDE.md'
cmp -s "$CODEX_DIR/AGENTS.md" "$TEMP_ROOT/original-codex.md" || fail 'uninstall did not restore the original Codex AGENTS.md'
[[ ! -e "$OPENCODE_DIR/AGENTS.md" ]] || fail 'uninstall left the OpenCode instructions behind'
[[ ! -e "$KIT_HOME" ]] || fail 'uninstall left the kit home behind'
[[ ! -e "$CLAUDE_HOME/skills/kit-feature" ]] || fail 'uninstall left kit-feature behind'
[[ ! -e "$CLAUDE_HOME/agents/tech-lead.md" ]] || fail 'uninstall left tech-lead behind'
assert_contains "$CLAUDE_HOME/skills/kit-retro/SKILL.md" 'mine'
assert_contains "$CLAUDE_HOME/agents/research-agent.md" 'mine'
expect_failure 'uninstall succeeded without an installation' "${INSTALL[@]}" --uninstall

# A CLAUDE.md that held only the block is removed again.
rm "$CLAUDE_HOME/CLAUDE.md"
"${INSTALL[@]}" --skill feature --no-agents > /dev/null
"${INSTALL[@]}" --uninstall > /dev/null
[[ ! -e "$CLAUDE_HOME/CLAUDE.md" ]] || fail 'uninstall left an empty CLAUDE.md behind'

printf 'User install smoke test passed.\n'
