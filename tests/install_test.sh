#!/usr/bin/env bash
set -euo pipefail

repo=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/yasdo-tests.XXXXXX")
trap 'rm -r -- "$tmp"' EXIT
passed=0
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { passed=$((passed + 1)); printf 'ok %s\n' "$*"; }
fresh() {
  test_home=$tmp/home-$passed' with spaces'
  source_dir=$tmp/source-$passed' with spaces'
  mkdir -p -- "$test_home" "$source_dir/skills/yasdo"
  cp -- "$repo/install.sh" "$repo/uninstall.sh" "$source_dir/"
  cp -- "$repo/skills/yasdo/SKILL.md" "$source_dir/skills/yasdo/"
  if [[ -f $repo/skills/yasdo/agents/openai.yaml ]]; then
    mkdir -p -- "$source_dir/skills/yasdo/agents"
    cp -- "$repo/skills/yasdo/agents/openai.yaml" "$source_dir/skills/yasdo/agents/"
  fi
}
run() { HOME=$test_home "$source_dir/install.sh" "$@" >"$tmp/output" 2>&1; }
undo() { HOME=$test_home "$source_dir/uninstall.sh" "$@" >"$tmp/output" 2>&1; }
has() { [[ -e $1 ]] || fail "missing $1"; }
lacks() { [[ ! -e $1 ]] || fail "unexpected $1"; }
only_skill() {
  has "$1/SKILL.md"
  [[ $(find "$1" -type f | wc -l | tr -d ' ') == 1 ]] || fail "extra installed files in $1"
}
codex_skill() {
  has "$1/SKILL.md"
  has "$1/agents/openai.yaml"
  cmp "$source_dir/skills/yasdo/agents/openai.yaml" "$1/agents/openai.yaml" >/dev/null || fail 'Codex policy differs from source'
  [[ $(find "$1" -type f | wc -l | tr -d ' ') == 2 ]] || fail "extra installed files in $1"
}

fresh
run --provider claude || fail 'Claude install'
only_skill "$test_home/.claude/skills/yasdo"
rg -q '^disable-model-invocation: true$' "$test_home/.claude/skills/yasdo/SKILL.md" || fail 'Claude implicit invocation enabled'
run --provider claude || fail 'idempotent install'
undo --provider claude || fail 'Claude uninstall'
lacks "$test_home/.claude/skills/yasdo"
ok 'Claude install and uninstall'

fresh
run --provider codex || fail 'Codex install'
codex_skill "$test_home/.agents/skills/yasdo"
[[ $(cat "$test_home/.agents/skills/yasdo/agents/openai.yaml") == $'policy:\n  allow_implicit_invocation: false' ]] || fail 'Codex implicit invocation enabled'
has "$test_home/.local/share/yasdo/ownership/codex/skill/agents/openai.yaml"
undo --provider codex || fail 'Codex uninstall'
lacks "$test_home/.agents/skills/yasdo"
lacks "$test_home/.local/share/yasdo/ownership/codex/skill"
ok 'Codex install and uninstall'

fresh
run --provider all || fail 'both-provider install'
cmp "$test_home/.claude/skills/yasdo/SKILL.md" "$test_home/.agents/skills/yasdo/SKILL.md" >/dev/null || fail 'provider skills differ'
only_skill "$test_home/.claude/skills/yasdo"
codex_skill "$test_home/.agents/skills/yasdo"
undo --provider all || fail 'both-provider uninstall'
ok 'both providers and paths with spaces'

fresh
mkdir -p -- "$tmp/bin"
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/claude"
chmod +x "$tmp/bin/claude"
PATH="$tmp/bin:/usr/bin:/bin" run || fail 'auto Claude install'
has "$test_home/.claude/skills/yasdo/SKILL.md"
lacks "$test_home/.agents/skills/yasdo"
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/codex"
chmod +x "$tmp/bin/codex"
PATH="$tmp/bin:/usr/bin:/bin" run || fail 'auto both install'
has "$test_home/.agents/skills/yasdo/SKILL.md"
has "$test_home/.agents/skills/yasdo/agents/openai.yaml"
ok 'provider detection'

fresh
run --provider codex || fail 'initial install'
printf '\nUpdated.\n' >> "$source_dir/skills/yasdo/SKILL.md"
run --provider codex || fail 'owned update'
rg -q 'Updated' "$test_home/.agents/skills/yasdo/SKILL.md" || fail 'update missing'
printf '\nUser edit.\n' >> "$test_home/.agents/skills/yasdo/SKILL.md"
if run --provider codex; then fail 'modified skill overwritten'; fi
rg -q 'User edit' "$test_home/.agents/skills/yasdo/SKILL.md" || fail 'user edit lost'
if undo --provider codex; then fail 'modified skill removed'; fi
has "$test_home/.agents/skills/yasdo/SKILL.md"
ok 'update and modified skill protection'

fresh
run --provider codex || fail 'initial Codex policy install'
printf '# Updated.\n' >> "$source_dir/skills/yasdo/agents/openai.yaml"
run --provider codex || fail 'owned Codex policy update'
rg -q 'Updated' "$test_home/.agents/skills/yasdo/agents/openai.yaml" || fail 'policy update missing'
printf '# User edit.\n' >> "$test_home/.agents/skills/yasdo/agents/openai.yaml"
if run --provider codex; then fail 'modified Codex policy overwritten'; fi
rg -q 'User edit' "$test_home/.agents/skills/yasdo/agents/openai.yaml" || fail 'policy user edit lost'
if undo --provider codex; then fail 'modified Codex policy removed'; fi
has "$test_home/.agents/skills/yasdo/agents/openai.yaml"
ok 'Codex policy update and modified file protection'

fresh
run --provider claude || fail 'rollback fixture install'
mkdir -p -- "$tmp/failbin"
cat > "$tmp/failbin/mv" <<'MV'
#!/usr/bin/env bash
if [[ ${2:-} == */record ]]; then exit 1; fi
exec /bin/mv "$@"
MV
chmod +x "$tmp/failbin/mv"
if PATH="$tmp/failbin:$PATH" run --provider claude; then fail 'failed move accepted'; fi
cmp "$source_dir/skills/yasdo/SKILL.md" "$test_home/.claude/skills/yasdo/SKILL.md" >/dev/null || fail 'rollback lost skill'
cmp "$source_dir/skills/yasdo/SKILL.md" "$test_home/.local/share/yasdo/ownership/claude/skill/SKILL.md" >/dev/null || fail 'rollback lost ownership'
ok 'failed update restores skill and ownership'

fresh
for selected in claude codex; do
  if [[ $selected == claude ]]; then skill=$test_home/.claude/skills/yasdo; agents=$test_home/.claude/agents; ext=md
  else skill=$test_home/.agents/skills/yasdo; agents=$test_home/.codex/agents; ext=toml; fi
  record=$test_home/.local/share/yasdo/ownership/$selected
  mkdir -p -- "$skill/references" "$record/skill/references" "$agents"
  printf 'old skill\n' > "$skill/SKILL.md"
  printf 'old instruction\n' > "$skill/references/planner.md"
  cp -R -- "$skill/." "$record/skill/"
  for role in developer documenter; do
    printf 'old agent\n' > "$agents/yasdo-$role.$ext"
    cp -- "$agents/yasdo-$role.$ext" "$record/yasdo-$role.$ext"
  done
done
mkdir -p -- "$test_home/project/.yasdo-state/unfinished"
printf 'unfinished\n' > "$test_home/project/.yasdo-state/unfinished/plan.md"
printf 'user instructions\n' > "$test_home/AGENTS.md"
printf 'user instructions\n' > "$test_home/CLAUDE.md"
run --provider all || fail 'legacy migration'
only_skill "$test_home/.claude/skills/yasdo"
codex_skill "$test_home/.agents/skills/yasdo"
for path in "$test_home/.claude/agents/yasdo-developer.md" "$test_home/.claude/agents/yasdo-documenter.md" "$test_home/.codex/agents/yasdo-developer.toml" "$test_home/.codex/agents/yasdo-documenter.toml"; do lacks "$path"; done
undo --provider all || fail 'legacy uninstall'
has "$test_home/project/.yasdo-state/unfinished/plan.md"
[[ $(cat "$test_home/AGENTS.md") == 'user instructions' ]] || fail 'AGENTS.md changed'
[[ $(cat "$test_home/CLAUDE.md") == 'user instructions' ]] || fail 'CLAUDE.md changed'
ok 'owned legacy instructions and agents removed; project work preserved'

fresh
mkdir -p -- "$test_home/.claude/skills/yasdo/references" "$test_home/.claude/agents" "$test_home/.local/share/yasdo/ownership/claude/skill/references"
printf 'old skill\n' > "$test_home/.claude/skills/yasdo/SKILL.md"
printf 'old instruction\n' > "$test_home/.claude/skills/yasdo/references/planner.md"
cp -R -- "$test_home/.claude/skills/yasdo/." "$test_home/.local/share/yasdo/ownership/claude/skill/"
printf 'old agent\n' > "$test_home/.claude/agents/yasdo-developer.md"
cp -- "$test_home/.claude/agents/yasdo-developer.md" "$test_home/.local/share/yasdo/ownership/claude/yasdo-developer.md"
undo --provider claude || fail 'direct legacy uninstall'
lacks "$test_home/.claude/skills/yasdo"
lacks "$test_home/.claude/agents/yasdo-developer.md"
ok 'direct uninstall removes owned legacy files'

fresh
mkdir -p -- "$test_home/.claude/agents"
printf 'user agent\n' > "$test_home/.claude/agents/yasdo-developer.md"
if run --provider claude; then fail 'unowned agent removed'; fi
lacks "$test_home/.claude/skills/yasdo"
if undo --provider claude; then fail 'unowned agent removed by uninstall'; fi
[[ $(cat "$test_home/.claude/agents/yasdo-developer.md") == 'user agent' ]] || fail 'unowned agent changed'
ok 'unowned agent preserved'

fresh
mkdir -p -- "$test_home/.codex/agents" "$test_home/.local/share/yasdo/ownership/codex"
printf 'old agent\n' > "$test_home/.local/share/yasdo/ownership/codex/yasdo-developer.toml"
printf 'user edit\n' > "$test_home/.codex/agents/yasdo-developer.toml"
if run --provider codex; then fail 'modified agent removed'; fi
if undo --provider codex; then fail 'modified agent removed by uninstall'; fi
has "$test_home/.codex/agents/yasdo-developer.toml"
ok 'modified legacy agent preserved'

fresh
mkdir -p -- "$test_home/.codex/agents"
printf 'unowned\n' > "$test_home/.codex/agents/yasdo-documenter.toml"
if run --provider all; then fail 'all-provider preflight missed conflict'; fi
lacks "$test_home/.claude/skills/yasdo"
lacks "$test_home/.agents/skills/yasdo"
ok 'all-provider preflight avoids partial installation'

fresh
if run --provider invalid; then fail 'invalid provider accepted'; fi
if run --provider; then fail 'missing provider value accepted'; fi
if run --unknown; then fail 'unknown option accepted'; fi
mv -- "$source_dir/skills/yasdo/SKILL.md" "$tmp/skill.saved"
if run --provider claude; then fail 'missing source accepted'; fi
lacks "$test_home/.claude/skills/yasdo"
ok 'invalid options and missing source'

fresh
mkdir -p -- "$source_dir/skills/yasdo/agents"
if [[ -f $source_dir/skills/yasdo/agents/openai.yaml ]]; then
  mv -- "$source_dir/skills/yasdo/agents/openai.yaml" "$tmp/policy.saved"
fi
if run --provider codex; then fail 'missing Codex policy accepted'; fi
lacks "$test_home/.agents/skills/yasdo"
if run --provider all; then fail 'all-provider install accepted missing Codex policy'; fi
lacks "$test_home/.claude/skills/yasdo"
run --provider claude || fail 'Claude install with absent Codex policy'
only_skill "$test_home/.claude/skills/yasdo"
ok 'Codex policy required only for Codex installation'

printf 'Passed %d installer scenarios.\n' "$passed"
