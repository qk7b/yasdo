#!/usr/bin/env bash
set -euo pipefail

usage() { printf 'Usage: state.sh init <task-id> | cleanup <task-id> <pr-url> <head> <base>\n' >&2; exit 2; }
die() { printf 'yasdo state: %s\n' "$*" >&2; exit 1; }

[[ $# -ge 2 ]] || usage
action=$1 task_id=$2
[[ $task_id =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ && $task_id != . && $task_id != .. ]] || die 'invalid task ID'
repo=$(git rev-parse --show-toplevel) || die 'not in a Git repository'
repo=$(cd -- "$repo" && pwd -P)
root=$repo/.yasdo-state
task_dir=$root/$task_id
[[ ! -L $root && ! -L $task_dir ]] || die 'state path is a symlink'
[[ ! -e $root || -d $root ]] || die 'state root is not a directory'
[[ ! -e $task_dir || -d $task_dir ]] || die 'task state is not a directory'

case $action in
  init)
    [[ $# -eq 2 ]] || usage
    # Older runs may have put revisions beside the task directory. Inspect
    # those before creating another directory for the same logical task.
    marker=$task_dir/.yasdo-task-id
    if [[ ! -f $marker || -L $marker || $(cat -- "$marker") != "$task_id" ]]; then
      for candidate in "$root/$task_id"-iteration* "$root/$task_id"-revision* "$root/$task_id"-rev* "$root/$task_id"_iteration*; do
        [[ ! -e $candidate && ! -L $candidate ]] || die "possible legacy state exists: $candidate"
      done
    fi
    [[ -z $(git -C "$repo" ls-files -- .yasdo-state) ]] || die '.yasdo-state is tracked by Git'
    exclude=$(git -C "$repo" rev-parse --git-path info/exclude)
    [[ $exclude = /* ]] || exclude=$repo/$exclude
    [[ -f $exclude && ! -L $exclude ]] || die 'local Git exclude is unavailable'
    if ! git -C "$repo" check-ignore -q --no-index .yasdo-state/probe; then
      printf '\n# YASDO temporary task state\n/.yasdo-state/\n' >> "$exclude"
    fi
    mkdir -p -- "$task_dir"
    if [[ -e $marker || -L $marker ]]; then
      [[ -f $marker && ! -L $marker && $(cat -- "$marker") == "$task_id" ]] || die 'task marker does not match'
    else
      # Existing unmarked directories are legacy state. They need inspection
      # before this helper can claim ownership or clean them up.
      [[ -z $(find "$task_dir" -mindepth 1 -print -quit) ]] || die 'unmarked legacy task state needs inspection'
      printf '%s\n' "$task_id" > "$marker"
    fi
    printf '%s\n' "$task_dir"
    ;;
  cleanup)
    [[ $# -eq 5 ]] || usage
    pr_url=$3 head=$4 base=$5
    [[ -d $task_dir ]] || exit 0
    marker=$task_dir/.yasdo-task-id
    [[ -f $marker && ! -L $marker && $(cat -- "$marker") == "$task_id" ]] || die 'unmarked or mismatched task state; preserved'
    [[ -f $task_dir/state.json && ! -L $task_dir/state.json ]] || die 'missing or unsafe state.json; preserved'
    grep -Fq '"task_id": "'"$task_id"'"' "$task_dir/state.json" || die 'task ID is not recorded in state; preserved'
    grep -Fq '"branch": "'"$head"'"' "$task_dir/state.json" || die 'head branch is not recorded in state; preserved'
    grep -Fq '"base_branch": "'"$base"'"' "$task_dir/state.json" || die 'base branch is not recorded in state; preserved'
    grep -Eq '"phase"[[:space:]]*:[[:space:]]*"completed"' "$task_dir/state.json" || die 'task is not completed; preserved'
    grep -Fq '"pr_url": "'"$pr_url"'"' "$task_dir/state.json" || die 'PR URL is not recorded in state; preserved'
    for artifact in "$task_dir"/* "$task_dir"/.[!.]* "$task_dir"/..?*; do
      [[ -e $artifact || -L $artifact ]] || continue
      [[ ! -L $artifact && -f $artifact ]] || die "unexpected task artifact: $artifact; preserved"
      case ${artifact##*/} in .yasdo-task-id|plan.md|implementation.md|state.json) ;; *) die "unexpected task artifact: $artifact; preserved" ;; esac
    done
    command -v gh >/dev/null || die 'gh is unavailable; preserved'
    repo_url=$(gh repo view --json url --jq .url) || die 'cannot verify repository; preserved'
    [[ $pr_url == "$repo_url"/pull/* ]] || die 'PR belongs to a different repository; preserved'
    verified=$(gh pr view "$pr_url" --json url,headRefName,baseRefName --jq '[.url,.headRefName,.baseRefName] | @tsv') || die 'cannot verify PR; preserved'
    IFS=$'\t' read -r actual_url actual_head actual_base <<< "$verified"
    [[ $actual_url == "$pr_url" && $actual_head == "$head" && $actual_base == "$base" ]] || die 'PR URL, head, or base does not match; preserved'
    rm -r -- "$task_dir"
    ;;
  *) usage ;;
esac
