#!/usr/bin/env bash

set -euo pipefail

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TEMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/product-workflow-kit-user-test.XXXXXX")"
CLAUDE_HOME="$TEMP_ROOT/claude"
INSTALL=("$KIT_ROOT/scripts/install-user.sh" --claude-home "$CLAUDE_HOME" --kit-version smoke-test-version)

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

mkdir -p "$CLAUDE_HOME"
printf '# My rules\n\nAnswer in German.\n' > "$CLAUDE_HOME/CLAUDE.md"
cp "$CLAUDE_HOME/CLAUDE.md" "$TEMP_ROOT/original-claude.md"

# A fresh install keeps the user's own instructions and adds one marked block.
"${INSTALL[@]}" > /dev/null
assert_contains "$CLAUDE_HOME/CLAUDE.md" 'Answer in German.'
assert_count "$CLAUDE_HOME/CLAUDE.md" '<!-- product-workflow-kit:begin -->' 1
assert_contains "$CLAUDE_HOME/CLAUDE.md" 'Product Workflow Kit smoke-test-version'
assert_contains "$CLAUDE_HOME/CLAUDE.md" '`kit-feature`'
assert_contains "$CLAUDE_HOME/CLAUDE.md" '~/.product-context/<project>/'
! grep -q '{{' "$CLAUDE_HOME/CLAUDE.md" || fail 'CLAUDE.md block has an unreplaced placeholder'

for skill in feature requirements-quality quality-release product-design retro; do
  skill_file="$CLAUDE_HOME/skills/kit-$skill/SKILL.md"
  [[ -f "$skill_file" ]] || fail "missing guest skill kit-$skill"
  assert_count "$skill_file" "name: kit-$skill" 1
  assert_count "$skill_file" '## Guest mode' 1
  ! grep -q '{{' "$skill_file" || fail "kit-$skill has an unreplaced placeholder"
  ! grep -q '](\.\./\.\./' "$skill_file" || fail "kit-$skill still links outside its directory"
  python3 - "$skill_file" <<'PY' || fail "kit-$skill has invalid frontmatter"
import sys, yaml
text = open(sys.argv[1]).read()
meta = yaml.safe_load(text.split('---')[1])
assert meta['name'].startswith('kit-'), meta
assert meta['description'].startswith('Guest copy'), meta
PY
done
[[ ! -e "$CLAUDE_HOME/skills/kickoff" && ! -e "$CLAUDE_HOME/skills/kit-kickoff" ]] || fail 'kickoff must not be installed in guest mode'
assert_contains "$CLAUDE_HOME/agents/tech-lead.md" 'model: opus'
[[ ! -e "$CLAUDE_HOME/agents/README.md" ]] || fail 'the agents README must not be installed as an agent'

# Running it again updates in place instead of stacking blocks.
"${INSTALL[@]}" > /dev/null
assert_count "$CLAUDE_HOME/CLAUDE.md" '<!-- product-workflow-kit:begin -->' 1
assert_count "$CLAUDE_HOME/CLAUDE.md" 'Answer in German.' 1

# A narrower selection removes what the previous run installed and is no longer wanted.
"${INSTALL[@]}" --skill feature --no-agents > /dev/null
[[ -d "$CLAUDE_HOME/skills/kit-feature" ]] || fail 'kit-feature missing after narrowing'
[[ ! -e "$CLAUDE_HOME/skills/kit-retro" ]] || fail 'kit-retro should be removed after narrowing'
[[ ! -e "$CLAUDE_HOME/agents/tech-lead.md" ]] || fail 'agents should be removed with --no-agents'
assert_contains "$CLAUDE_HOME/CLAUDE.md" 'none installed'

# Files the script did not install are never replaced.
mkdir -p "$CLAUDE_HOME/skills/kit-retro" "$CLAUDE_HOME/agents"
printf 'mine\n' > "$CLAUDE_HOME/skills/kit-retro/SKILL.md"
printf 'mine\n' > "$CLAUDE_HOME/agents/qa-lead.md"
printf 'mine\n' > "$CLAUDE_HOME/agents/research-agent.md"
expect_failure 'installer replaced a foreign skill' "${INSTALL[@]}" --skill retro --no-agents
expect_failure 'installer replaced a foreign agent' "${INSTALL[@]}" --agent qa-lead
assert_contains "$CLAUDE_HOME/skills/kit-retro/SKILL.md" 'mine'
assert_contains "$CLAUDE_HOME/agents/qa-lead.md" 'mine'
expect_failure 'installer accepted a product-only skill' "${INSTALL[@]}" --skill kickoff
expect_failure 'installer accepted --no-agents with --agent' "${INSTALL[@]}" --no-agents --agent tech-lead

# Uninstall restores the user's own file and leaves foreign files alone.
"${INSTALL[@]}" --skill feature --agent tech-lead > /dev/null
"${INSTALL[@]}" --uninstall > /dev/null
cmp -s "$CLAUDE_HOME/CLAUDE.md" "$TEMP_ROOT/original-claude.md" || fail 'uninstall did not restore the original CLAUDE.md'
[[ ! -e "$CLAUDE_HOME/skills/kit-feature" ]] || fail 'uninstall left kit-feature behind'
[[ ! -e "$CLAUDE_HOME/agents/tech-lead.md" ]] || fail 'uninstall left tech-lead behind'
[[ ! -e "$CLAUDE_HOME/product-workflow-kit.manifest" ]] || fail 'uninstall left the manifest behind'
assert_contains "$CLAUDE_HOME/skills/kit-retro/SKILL.md" 'mine'
assert_contains "$CLAUDE_HOME/agents/research-agent.md" 'mine'
expect_failure 'uninstall succeeded without an installation' "${INSTALL[@]}" --uninstall

# A CLAUDE.md that held only the block is removed again.
FRESH_HOME="$TEMP_ROOT/fresh"
"$KIT_ROOT/scripts/install-user.sh" --claude-home "$FRESH_HOME" --kit-version smoke-test-version --no-agents > /dev/null
"$KIT_ROOT/scripts/install-user.sh" --claude-home "$FRESH_HOME" --uninstall > /dev/null
[[ ! -e "$FRESH_HOME/CLAUDE.md" ]] || fail 'uninstall left an empty CLAUDE.md behind'

printf 'User install smoke test passed.\n'
