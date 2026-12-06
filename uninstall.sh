#!/usr/bin/env bash
set -euo pipefail

provider=all
usage() { printf 'Usage: ./uninstall.sh [--provider claude|codex|all] [--help]\n'; }
die() { printf 'yasdo: %s\n' "$*" >&2; exit 1; }
while (($#)); do
  case $1 in
    --provider) (($# >= 2)) || die '--provider needs a value'; provider=$2; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done
case $provider in claude|codex|all) ;; *) die "invalid provider: $provider" ;; esac
[[ -n ${HOME:-} ]] || die 'HOME is not set'
if [[ $provider == all ]]; then providers=(claude codex); else providers=("$provider"); fi
ownership=$HOME/.local/share/yasdo/ownership
status=0

remove_owned() {
  local target=$1 record=$2
  if [[ -L $target || -L $record ]]; then
    printf 'yasdo: preserved symlink: %s\n' "$target" >&2; status=1; return
  fi
  if [[ ! -e $record ]]; then
    if [[ -e $target ]]; then printf 'yasdo: preserved unowned path: %s\n' "$target" >&2; status=1; fi
    return
  fi
  if [[ -e $target ]] && ! diff -qr -- "$target" "$record" >/dev/null; then
    printf 'yasdo: preserved modified path: %s\n' "$target" >&2; status=1; return
  fi
  if [[ -e $target ]]; then
    if [[ -d $target ]]; then rm -r -- "$target"; else rm -- "$target"; fi
    printf 'yasdo: removed %s\n' "$target"
  fi
  if [[ -d $record ]]; then rm -r -- "$record"; else rm -- "$record"; fi
}
for selected in "${providers[@]}"; do
  if [[ $selected == claude ]]; then
    skill=$HOME/.claude/skills/yasdo; agents=$HOME/.claude/agents; ext=md
  else
    skill=$HOME/.agents/skills/yasdo; agents=$HOME/.codex/agents; ext=toml
  fi
  remove_owned "$skill" "$ownership/$selected/skill"
  for role in developer documenter; do
    remove_owned "$agents/yasdo-$role.$ext" "$ownership/$selected/yasdo-$role.$ext"
  done
  rmdir -- "$ownership/$selected" 2>/dev/null || true
done
rmdir -- "$ownership" "${ownership%/ownership}" 2>/dev/null || true
exit "$status"
