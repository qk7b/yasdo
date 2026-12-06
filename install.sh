#!/usr/bin/env bash
set -u

root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
provider=auto
replace=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--provider claude|codex|all] [--replace-modified] [--help]

Install YASDO into detected providers, or the selected provider(s).
--replace-modified backs up existing conflicting YASDO paths before replacement.
EOF
}
die() { printf 'yasdo: %s\n' "$*" >&2; exit 1; }

while (($#)); do
  case "$1" in
    --provider)
      (($# >= 2)) || die '--provider needs claude, codex, or all'
      provider=$2; shift 2 ;;
    --replace-modified) replace=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done
case "$provider" in claude|codex|all|auto) ;; *) die "invalid provider: $provider" ;; esac
[[ -n ${HOME:-} ]] || die 'HOME is not set'

for file in SKILL.md references/planner.md references/developer.md references/documenter.md references/workflow.md scripts/state.sh templates/plan.md templates/implementation.md templates/feature-doc.md templates/state.json; do
  [[ -f "$root/skills/yasdo/$file" ]] || die "missing source: skills/yasdo/$file"
done

providers=()
case "$provider" in
  all) providers=(claude codex) ;;
  claude|codex) providers=("$provider") ;;
  auto)
    command -v claude >/dev/null 2>&1 && providers+=(claude)
    command -v codex >/dev/null 2>&1 && providers+=(codex)
    ((${#providers[@]})) || die 'no supported provider binary found; use --provider claude, codex, or all to prepare files'
    ;;
esac

state_root=$HOME/.local/share/yasdo
cleanup() {
  local stage
  for stage in "${stages[@]:-}"; do
    [[ -n $stage && -d $stage ]] || continue
    # Keep a stage containing an unrestored original if rollback failed.
    [[ -e $stage/old-target || -e $stage/old-snapshot ]] || rm -rf -- "$stage"
  done
}
trap cleanup EXIT

targets=() sources=() snapshots=() stages=() old_targets=() old_snapshots=() changed=() backup_entries=()
add_entry() {
  targets+=("$1"); sources+=("$2"); snapshots+=("$3")
}
for selected in "${providers[@]}"; do
  if [[ $selected == claude ]]; then
    base=$HOME/.claude
    extension=md
  else
    base=$HOME/.codex
    extension=toml
  fi
  if [[ $selected == codex ]]; then skillbase=$HOME/.agents; else skillbase=$base; fi
  add_entry "$skillbase/skills/yasdo" "$root/skills/yasdo" "$state_root/ownership/$selected/skill"
  for role in developer documenter; do
    # Older releases installed native agents. Remove them during an update.
    add_entry "$base/agents/yasdo-$role.$extension" '' "$state_root/ownership/$selected/yasdo-$role.$extension"
  done
  if ! command -v "$selected" >/dev/null 2>&1; then
    printf 'yasdo: %s binary absent; files will be installed, runtime verification pending\n' "$selected"
  fi
done

# Preflight installation and legacy removals before changing anything.
for ((i=0; i<${#targets[@]}; i++)); do
  target=${targets[i]}; snapshot=${snapshots[i]}
  [[ ! -L $target && ! -L $snapshot ]] || die "symlink conflict: $target or ownership snapshot"
  if [[ -e $target ]]; then
    if [[ ! -e $snapshot ]]; then
      ((replace)) || die "unknown existing path: $target (use --replace-modified to back it up)"
      backup_entries+=("$i")
    elif ! diff -qr -- "$target" "$snapshot" >/dev/null 2>&1; then
      ((replace)) || die "modified installed path: $target (use --replace-modified to back it up)"
      backup_entries+=("$i")
    fi
  fi
  if [[ -e $snapshot && ! -e $target ]]; then
    if [[ -n ${sources[i]} ]]; then
      printf 'yasdo: reinstalling missing owned path: %s\n' "$target"
    fi
  fi
done

backup_dir=
if ((${#backup_entries[@]})); then
  mkdir -p -- "$state_root/backups" || die 'cannot create backup directory'
  backup_dir=$(mktemp -d "$state_root/backups/backup.XXXXXX") || die 'cannot create backup directory'
  for i in "${backup_entries[@]}"; do
    cp -R -- "${targets[i]}" "$backup_dir/entry-$i" || die "cannot back up ${targets[i]}"
  done
fi

rollback() {
  local j
  for ((j=${#changed[@]}-1; j>=0; j--)); do
    i=${changed[j]}
    # A failed move can leave the original at its destination. Only remove a
    # destination when its staged new copy was actually moved there.
    if [[ -e ${old_targets[i]} ]]; then
      [[ ! -e ${targets[i]} ]] || rm -rf -- "${targets[i]}"
      mv -- "${old_targets[i]}" "${targets[i]}" || printf 'yasdo: rollback failed for %s; original remains at %s\n' "${targets[i]}" "${old_targets[i]}" >&2
    elif [[ -n ${sources[i]} && ! -e ${stages[i]}/new ]]; then
      [[ ! -e ${targets[i]} ]] || rm -rf -- "${targets[i]}"
    fi
    if [[ -e ${old_snapshots[i]} ]]; then
      [[ ! -e ${snapshots[i]} ]] || rm -rf -- "${snapshots[i]}"
      mv -- "${old_snapshots[i]}" "${snapshots[i]}" || printf 'yasdo: rollback failed for ownership snapshot %s; original remains at %s\n' "${snapshots[i]}" "${old_snapshots[i]}" >&2
    elif [[ -n ${sources[i]} && ! -e ${stages[i]}/snapshot ]]; then
      [[ ! -e ${snapshots[i]} ]] || rm -rf -- "${snapshots[i]}"
    fi
  done
}

for ((i=0; i<${#targets[@]}; i++)); do
  target=${targets[i]}; snapshot=${snapshots[i]}
  mkdir -p -- "$(dirname -- "$target")" "$(dirname -- "$snapshot")" || { rollback; die "cannot create destination for $target"; }
  stage=$(mktemp -d "$(dirname -- "$target")/.yasdo-stage.XXXXXX") || { rollback; die "cannot stage $target"; }
  stages[i]=$stage
  if [[ -n ${sources[i]} ]]; then
    cp -R -- "${sources[i]}" "$stage/new" || { rollback; die "cannot stage source for $target"; }
    cp -R -- "${sources[i]}" "$stage/snapshot" || { rollback; die "cannot stage ownership snapshot for $target"; }
  fi
  old_targets[i]=$stage/old-target
  old_snapshots[i]=$stage/old-snapshot
done

for ((i=0; i<${#targets[@]}; i++)); do
  changed+=("$i")
  target=${targets[i]}; snapshot=${snapshots[i]}; stage=${stages[i]}
  if [[ -e $target ]]; then mv -- "$target" "${old_targets[i]}" || { rollback; die "cannot replace $target"; }; fi
  if [[ -e $snapshot ]]; then mv -- "$snapshot" "${old_snapshots[i]}" || { rollback; die "cannot replace snapshot for $target"; }; fi
  if [[ -n ${sources[i]} ]]; then
    mv -- "$stage/new" "$target" || { rollback; die "cannot install $target"; }
    mv -- "$stage/snapshot" "$snapshot" || { rollback; die "cannot record ownership for $target"; }
  fi
done

for ((i=0; i<${#targets[@]}; i++)); do
  if [[ -n ${sources[i]} ]]; then
    printf 'yasdo: installed %s\n' "${targets[i]}"
  elif [[ -e ${old_targets[i]} || -e ${old_snapshots[i]} ]]; then
    printf 'yasdo: removed legacy %s\n' "${targets[i]}"
  fi
  rm -rf -- "${stages[i]}"
done
[[ -z $backup_dir ]] || printf 'yasdo: backups: %s\n' "$backup_dir"
