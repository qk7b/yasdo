#!/usr/bin/env bash
set -u

repo=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P) || exit 1
tmp=$(mktemp -d "${TMPDIR:-/tmp}/yasdo-tests.XXXXXX") || exit 1
trap 'rm -rf -- "$tmp"' EXIT
passed=0
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { passed=$((passed+1)); printf 'ok %s\n' "$*"; }
run() { HOME=$test_home "$source_dir/install.sh" "$@" >"$tmp/output" 2>&1; }
undo() { HOME=$test_home "$source_dir/uninstall.sh" "$@" >"$tmp/output" 2>&1; }
fresh() {
  test_home=$tmp/home-$passed' with spaces'
  source_dir=$tmp/source-$passed' with spaces'
  mkdir -p -- "$test_home" "$source_dir"
  cp -R -- "$repo/install.sh" "$repo/uninstall.sh" "$repo/skills" "$source_dir/"
}
has() { [[ -e $1 ]] || fail "missing $1"; }
lacks() { [[ ! -e $1 ]] || fail "unexpected $1"; }

fresh
run --provider claude || fail 'Claude install'
has "$test_home/.claude/skills/yasdo/templates/feature-doc.md"
has "$test_home/.claude/skills/yasdo/templates/state.json"
has "$test_home/.claude/skills/yasdo/scripts/state.sh"
has "$test_home/.claude/agents/yasdo-developer.md"
has "$test_home/.claude/agents/yasdo-documenter.md"
lacks "$test_home/.codex/agents/yasdo-developer.toml"
run --provider claude || fail 'Claude idempotent install'
undo --provider claude || fail 'Claude uninstall'
lacks "$test_home/.claude/skills/yasdo"
ok 'Claude only, complete skill, idempotence and uninstall'

fresh
run --provider codex || fail 'Codex install'
has "$test_home/.agents/skills/yasdo/references/workflow.md"
has "$test_home/.codex/agents/yasdo-developer.toml"
has "$test_home/.codex/agents/yasdo-documenter.toml"
lacks "$test_home/.claude/agents/yasdo-developer.md"
python3 - "$test_home" "$repo" <<'PY' || fail 'TOML parsing or canonical prompt mismatch'
import pathlib, sys, tomllib
home, repo = map(pathlib.Path, sys.argv[1:])
for role in ('developer', 'documenter'):
    path = home / '.codex/agents' / f'yasdo-{role}.toml'
    with path.open('rb') as stream:
        agent = tomllib.load(stream)
    assert agent['name'] == f'yasdo-{role}'
    assert agent['developer_instructions'] == (repo / 'skills/yasdo/references' / f'{role}.md').read_text()
    assert 'permissionMode' not in agent
PY
undo --provider codex || fail 'Codex uninstall'
ok 'Codex only, parseable TOML and canonical prompts'

fresh
run --provider all || fail 'both-provider install'
has "$test_home/.claude/skills/yasdo/SKILL.md"
has "$test_home/.agents/skills/yasdo/SKILL.md"
cmp "$test_home/.claude/skills/yasdo/SKILL.md" "$test_home/.agents/skills/yasdo/SKILL.md" >/dev/null || fail 'different skills'
for role in developer documenter; do
  cmp "$repo/skills/yasdo/references/$role.md" <(tail -n +7 "$test_home/.claude/agents/yasdo-$role.md") >/dev/null || fail "Claude $role prompt differs"
done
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
ok 'auto detection'

fresh
run --provider codex || fail 'initial update fixture install'
printf '\nUpdate marker.\n' >> "$source_dir/skills/yasdo/references/planner.md"
run --provider codex || fail 'update of owned files'
rg -q 'Update marker' "$test_home/.agents/skills/yasdo/references/planner.md" || fail 'update missing'
printf '\nuser edit\n' >> "$test_home/.agents/skills/yasdo/references/planner.md"
if run --provider codex; then fail 'modified skill overwritten'; fi
rg -q 'user edit' "$test_home/.agents/skills/yasdo/references/planner.md" || fail 'modified skill lost'
if undo --provider codex; then fail 'modified skill removed on uninstall'; fi
has "$test_home/.agents/skills/yasdo/references/planner.md"
run --provider codex --replace-modified || fail 'explicit replacement'
rg -q 'user edit' "$test_home/.local/share/yasdo/backups" || fail 'backup missing user edit'
ok 'update, modified conflict, scoped uninstall and backup'

fresh
mkdir -p -- "$test_home/.claude/agents"
printf 'user agent\n' > "$test_home/.claude/agents/yasdo-developer.md"
if run --provider claude; then fail 'unknown conflict overwritten'; fi
[[ $(cat "$test_home/.claude/agents/yasdo-developer.md") == 'user agent' ]] || fail 'unknown file changed'
lacks "$test_home/.claude/skills/yasdo"
run --provider claude --replace-modified || fail 'unknown conflict replacement'
rg -q 'user agent' "$test_home/.local/share/yasdo/backups" || fail 'unknown file backup missing'
ok 'unknown conflict and explicit replacement'

fresh
if run --provider invalid; then fail 'invalid provider accepted'; fi
if run --provider; then fail 'missing provider value accepted'; fi
if run --unknown; then fail 'unknown option accepted'; fi
mv "$source_dir/skills/yasdo/references/workflow.md" "$tmp/workflow.saved"
if run --provider claude; then fail 'missing source accepted'; fi
lacks "$test_home/.claude/skills/yasdo"
ok 'invalid flags and missing source'

fresh
printf 'block directory\n' > "$test_home/.codex"
if run --provider all; then fail 'unwritable target accepted'; fi
lacks "$test_home/.claude/skills/yasdo"
lacks "$test_home/.agents/skills/yasdo"
ok 'target failure leaves no partial installation'

fresh
run --provider claude || fail 'rollback fixture install'
mkdir -p -- "$tmp/failbin"
cat > "$tmp/failbin/mv" <<'SH'
#!/usr/bin/env bash
for arg in "$@"; do
  if [[ $arg == */old-target ]]; then exit 1; fi
done
exec /bin/mv "$@"
SH
chmod +x "$tmp/failbin/mv"
if PATH="$tmp/failbin:$PATH" run --provider claude; then fail 'simulated move failure accepted'; fi
has "$test_home/.claude/skills/yasdo/SKILL.md"
has "$test_home/.claude/agents/yasdo-developer.md"
ok 'failed move preserves existing installation'

printf 'Passed %d installer scenarios.\n' "$passed"
