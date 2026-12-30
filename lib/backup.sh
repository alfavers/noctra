# shellcheck shell=bash
# Every user file is copied before it is changed. One directory per run.
# Files outside the home directory are kept below _root/.

BACKUP_DIR=

_backup_dir() {
  local root=$NOCTRA_STATE/backups stamp dir n=0
  [ -z "$BACKUP_DIR" ] || return 0
  stamp=$(date +%Y%m%d-%H%M%S)
  dir=$root/$stamp
  while [ -e "$dir" ]; do
    n=$((n + 1))
    dir=$root/$stamp-$n
  done
  mkdir -p "$dir" && chmod 700 "$NOCTRA_STATE" "$root" "$dir" || return 1
  BACKUP_DIR=$dir
}

backup_file() { # absolute path [file with the old content]
  local rel
  [ -e "$1" ] || return 0
  _backup_dir || return 1
  case $1 in
    "$HOME"/*) rel=${1#"$HOME"/} ;;
    *) rel=_root$1 ;;
  esac
  [ ! -e "$BACKUP_DIR/$rel" ] || return 0
  mkdir -p "$(dirname "$BACKUP_DIR/$rel")" && cp -pL "${2:-$1}" "$BACKUP_DIR/$rel"
}

_backup_files() { # backup directory -> relative paths
  (cd "$1" && find . -type f | sed 's|^\./||' | sort)
}

_backup_target() { # relative path -> absolute path
  case $1 in
    _root/*) printf '%s' "${1#_root}" ;;
    *) printf '%s' "$HOME/$1" ;;
  esac
}

cmd_restore() {
  local id=${1:-} src file rel root=$NOCTRA_STATE/backups
  if [ -z "$id" ]; then
    if [ ! -d "$root" ] || [ -z "$(ls -A "$root")" ]; then
      info "$(t restore_none)"
      return 0
    fi
    for src in "$root"/*; do
      printf '%s%s%s\n' "$C_ACCENT" "$(basename "$src")" "$C_RESET"
      _backup_files "$src" | sed 's|^|  |'
    done
    info "$(t restore_hint)"
    return 0
  fi
  src=$root/$id
  case $id in
    */* | .*) src= ;;
  esac
  if [ -z "$src" ] || [ ! -d "$src" ]; then
    err "$(t restore_unknown "$id")"
    return 2
  fi
  _backup_files "$src"
  confirm "$(t restore_confirm)" || return 1
  while IFS= read -r rel; do
    file=$(_backup_target "$rel")
    if [ -e "$file" ]; then
      backup_file "$file" || return 1
      # Write through symlinks instead of replacing them.
      cat "$src/$rel" >"$file" || return 1
    else
      mkdir -p "$(dirname "$file")" && cp -p "$src/$rel" "$file" || return 1
    fi
    ok "$file"
  done <<EOF
$(_backup_files "$src")
EOF
}
