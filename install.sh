#!/usr/bin/env bash
set -euo pipefail

root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
source_skill=$root/skills/yasdo/SKILL.md
source_policy=$root/skills/yasdo/agents/openai.yaml
provider=auto
usage() { printf 'Usage: ./install.sh [--provider claude|codex|all] [--help]\n'; }
die() { printf 'yasdo: %s\n' "$*" >&2; exit 1; }
while (($#)); do
  case $1 in
    --provider) (($# >= 2)) || die '--provider needs a value'; provider=$2; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done
case $provider in claude|codex|all|auto) ;; *) die "invalid provider: $provider" ;; esac
[[ -n ${HOME:-} && -f $source_skill ]] || die 'HOME or skills/yasdo/SKILL.md is missing'

providers=()
case $provider in
  all) providers=(claude codex) ;;
  claude|codex) providers=("$provider") ;;
  auto)
    command -v claude >/dev/null 2>&1 && providers+=(claude)
    command -v codex >/dev/null 2>&1 && providers+=(codex)
    ((${#providers[@]})) || die 'no provider found; pass --provider explicitly'
    ;;
esac
ownership=$HOME/.local/share/yasdo/ownership

paths() {
  local selected=$1
  if [[ $selected == claude ]]; then
    skill=$HOME/.claude/skills/yasdo
    agents=$HOME/.claude/agents
    ext=md
  else
    skill=$HOME/.agents/skills/yasdo
    agents=$HOME/.codex/agents
    ext=toml
  fi
  snapshot=$ownership/$selected/skill
}
check_owned() {
  local target=$1 record=$2
  [[ ! -L $target && ! -L $record ]] || die "symlink conflict: $target"
  if [[ -e $target ]]; then
    [[ -e $record ]] || die "unowned path: $target"
    diff -qr -- "$target" "$record" >/dev/null || die "modified path: $target"
  fi
}

# Check every destination before making changes. Never guess ownership from a name.
for selected in "${providers[@]}"; do
  if [[ $selected == codex && ! -f $source_policy ]]; then die 'skills/yasdo/agents/openai.yaml is missing'; fi
  paths "$selected"
  check_owned "$skill" "$snapshot"
  for role in developer documenter; do
    agent=$agents/yasdo-$role.$ext
    record=$ownership/$selected/yasdo-$role.$ext
    check_owned "$agent" "$record"
  done
done

for selected in "${providers[@]}"; do
  paths "$selected"
  mkdir -p -- "$(dirname -- "$skill")" "$(dirname -- "$snapshot")"
  stage=$(mktemp -d "$(dirname -- "$skill")/.yasdo-install.XXXXXX")
  mkdir -- "$stage/new"
  cp -- "$source_skill" "$stage/new/SKILL.md"
  if [[ $selected == codex ]]; then
    mkdir -- "$stage/new/agents"
    cp -- "$source_policy" "$stage/new/agents/openai.yaml"
  fi
  cp -R -- "$stage/new" "$stage/record"
  if [[ -e $snapshot ]]; then mv -- "$snapshot" "$stage/old-record"; fi
  if [[ -e $skill ]] && ! mv -- "$skill" "$stage/old"; then
    [[ ! -e $stage/old-record ]] || mv -- "$stage/old-record" "$snapshot"
    die "cannot replace $skill"
  fi
  if ! mv -- "$stage/new" "$skill" || ! mv -- "$stage/record" "$snapshot"; then
    [[ ! -e $skill ]] || rm -r -- "$skill"
    [[ ! -e $snapshot ]] || rm -r -- "$snapshot"
    [[ ! -e $stage/old ]] || mv -- "$stage/old" "$skill"
    [[ ! -e $stage/old-record ]] || mv -- "$stage/old-record" "$snapshot"
    if [[ ! -e $stage/old && ! -e $stage/old-record ]]; then rm -r -- "$stage"; fi
    die "cannot install $skill; inspect $stage if rollback failed"
  fi
  [[ ! -e $stage/old ]] || rm -r -- "$stage/old"
  [[ ! -e $stage/old-record ]] || rm -r -- "$stage/old-record"
  rmdir -- "$stage"
  printf 'yasdo: installed %s\n' "$skill"

  for role in developer documenter; do
    agent=$agents/yasdo-$role.$ext
    record=$ownership/$selected/yasdo-$role.$ext
    if [[ -e $agent ]]; then rm -- "$agent"; printf 'yasdo: removed legacy %s\n' "$agent"; fi
    [[ ! -e $record ]] || rm -- "$record"
  done
  if ! command -v "$selected" >/dev/null 2>&1; then
    printf 'yasdo: %s binary absent; runtime verification pending\n' "$selected"
  fi
done
