#!/usr/bin/env bash
set -euo pipefail

repo=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
fixture=$(mktemp -d "${TMPDIR:-/tmp}/yasdo-state-test.XXXXXX")
trap 'rm -rf -- "$fixture"' EXIT
cd "$fixture"
git init -q
script=$repo/skills/yasdo/scripts/state.sh
mkdir -p bin
cat > bin/gh <<'SH'
#!/usr/bin/env bash
[[ ${GH_TEST_FAIL:-} != 1 ]] || exit 1
if [[ $1 == repo && $2 == view ]]; then
  printf 'https://github.com/example/project\n'
elif [[ $1 == pr && $2 == view ]]; then
  printf 'https://github.com/example/project/pull/12\tfeature\tmain\n'
else
  exit 1
fi
SH
chmod +x bin/gh
export PATH="$fixture/bin:$PATH"
url=https://github.com/example/project/pull/12

bash "$script" init task-one >/dev/null
bash "$script" init task-one >/dev/null
[[ $(rg -c '^/\.yasdo-state/$' .git/info/exclude) == 1 ]]
git check-ignore -q .yasdo-state/task-one/state.json
[[ ! -e .gitignore ]]

bash "$script" init task-two >/dev/null
printf '{"task_id": "task-one", "branch": "feature", "base_branch": "main", "phase": "blocked", "pr_url": "%s"}\n' "$url" > .yasdo-state/task-one/state.json
if bash "$script" cleanup task-one "$url" feature main >/dev/null 2>&1; then exit 1; fi
[[ -d .yasdo-state/task-one ]]

printf '{"task_id": "task-one", "branch": "feature", "base_branch": "main", "phase": "completed", "pr_url": "%s"}\n' "$url" > .yasdo-state/task-one/state.json
if GH_TEST_FAIL=1 bash "$script" cleanup task-one "$url" feature main >/dev/null 2>&1; then exit 1; fi
if bash "$script" cleanup task-one "$url" wrong main >/dev/null 2>&1; then exit 1; fi
if bash "$script" cleanup task-one https://github.com/other/project/pull/12 feature main >/dev/null 2>&1; then exit 1; fi
[[ -d .yasdo-state/task-one ]]
printf 'task-two\n' > .yasdo-state/task-one/.yasdo-task-id
if bash "$script" cleanup task-one "$url" feature main >/dev/null 2>&1; then exit 1; fi
printf 'task-one\n' > .yasdo-state/task-one/.yasdo-task-id

printf 'temporary\n' > .yasdo-state/task-one/unknown.txt
if bash "$script" cleanup task-one "$url" feature main >/dev/null 2>&1; then exit 1; fi
[[ -f .yasdo-state/task-one/unknown.txt ]]
rm .yasdo-state/task-one/unknown.txt
printf 'hidden\n' > .yasdo-state/task-one/..unknown
if bash "$script" cleanup task-one "$url" feature main >/dev/null 2>&1; then exit 1; fi
rm .yasdo-state/task-one/..unknown
bash "$script" cleanup task-one "$url" feature main
bash "$script" cleanup task-one "$url" feature main
[[ ! -e .yasdo-state/task-one && -d .yasdo-state/task-two ]]

mkdir .yasdo-state/legacy
printf 'unfinished\n' > .yasdo-state/legacy/plan.md
if bash "$script" init legacy >/dev/null 2>&1; then exit 1; fi
if bash "$script" cleanup legacy "$url" feature main >/dev/null 2>&1; then exit 1; fi
[[ -f .yasdo-state/legacy/plan.md ]]
ln -s legacy .yasdo-state/linked
if bash "$script" init linked >/dev/null 2>&1; then exit 1; fi
[[ -L .yasdo-state/linked ]]
mkdir .yasdo-state/old-iteration-2
if bash "$script" init old >/dev/null 2>&1; then exit 1; fi
[[ -d .yasdo-state/old-iteration-2 ]]
mkdir .yasdo-state/old
printf 'old\n' > .yasdo-state/old/.yasdo-task-id
bash "$script" init old >/dev/null
[[ -d .yasdo-state/old-iteration-2 ]]

printf 'State lifecycle tests passed.\n'
