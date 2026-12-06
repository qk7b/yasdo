#!/usr/bin/env bash
set -u

provider=auto
usage() { printf 'Usage: ./uninstall.sh [--provider claude|codex|all] [--help]\n'; }
die() { printf 'yasdo: %s\n' "$*" >&2; exit 1; }
while (($#)); do
  case "$1" in
    --provider) (($# >= 2)) || die '--provider needs claude, codex, or all'; provider=$2; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done
case "$provider" in claude|codex|all|auto) ;; *) die "invalid provider: $provider" ;; esac
[[ -n ${HOME:-} ]] || die 'HOME is not set'
state_root=$HOME/.local/share/yasdo/ownership
providers=()
case "$provider" in
  all|auto) providers=(claude codex) ;;
  *) providers=("$provider") ;;
esac
status=0
for selected in "${providers[@]}"; do
  if [[ $selected == claude ]]; then
    base=$HOME/.claude; skillbase=$base; extension=md
  else
    base=$HOME/.codex; skillbase=$HOME/.agents; extension=toml
  fi
  for item in skill developer documenter; do
    if [[ $item == skill ]]; then
      target=$skillbase/skills/yasdo
      snapshot=$state_root/$selected/skill
    else
      target=$base/agents/yasdo-$item.$extension
      snapshot=$state_root/$selected/yasdo-$item.$extension
    fi
    if [[ -L $target || -L $snapshot ]]; then
      printf 'yasdo: preserved symlink conflict: %s\n' "$target" >&2; status=1; continue
    fi
    if [[ ! -e $snapshot ]]; then
      [[ ! -e $target ]] || { printf 'yasdo: preserved unowned path: %s\n' "$target" >&2; status=1; }
      continue
    fi
    if [[ -e $target ]] && ! diff -qr -- "$target" "$snapshot" >/dev/null 2>&1; then
      printf 'yasdo: preserved modified path: %s\n' "$target" >&2; status=1; continue
    fi
    [[ ! -e $target ]] || rm -rf -- "$target" || { printf 'yasdo: cannot remove %s\n' "$target" >&2; status=1; continue; }
    rm -rf -- "$snapshot" || { printf 'yasdo: cannot remove snapshot for %s\n' "$target" >&2; status=1; continue; }
    printf 'yasdo: removed %s\n' "$target"
  done
  rmdir -- "$state_root/$selected" 2>/dev/null || true
done
rmdir -- "$state_root" "${state_root%/ownership}" 2>/dev/null || true
exit "$status"
