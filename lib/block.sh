# shellcheck shell=bash
# Managed blocks: Noctra only ever owns the lines between its two markers.
# Blocks go to the top of a file, so settings of the user come later and win.
#
# These functions run inside `try` and `&&` chains, where bash ignores `set -e`.
# Every step that protects user data therefore checks its result explicitly.

BLOCK_BEGIN='# >>> noctra >>>'
BLOCK_END='# <<< noctra <<<'

_block_line() { # marker file -> line number of the first match
  grep -nxF -- "$1" "$2" 2>/dev/null | head -n 1 | cut -d: -f1 || true
}

# Copy of the block body as Noctra wrote it.
_block_record() { # file
  printf '%s/blocks/%s' "$NOCTRA_STATE" "$(printf '%s' "$1" | cksum | tr ' ' '-')"
}

# Lines somebody else added inside the block, for example `git config --add include.path`.
_block_foreign() { # file first last
  local record extra section
  record=$(_block_record "$1")
  [ -s "$record" ] && [ $(($3 - $2)) -gt 1 ] || return 0
  extra=$(sed -n "$(($2 + 1)),$(($3 - 1))p" "$1" | grep -vxFf "$record") || true
  [ -n "$extra" ] || return 0
  section=$(head -n 1 "$record")
  case $section in
    '['*) printf '%s\n' "$section" ;;
  esac
  printf '%s\n' "$extra"
}

# Prints the file without the block, byte for byte.
_block_strip() { # file
  local first last
  [ -f "$1" ] || return 0
  first=$(_block_line "$BLOCK_BEGIN" "$1")
  last=$(_block_line "$BLOCK_END" "$1")
  if [ -z "$first" ] && [ -z "$last" ]; then
    cat "$1" || return 1
    return 0
  fi
  if [ -z "$first" ] || [ -z "$last" ] || [ "$last" -lt "$first" ]; then
    err "$(t block_broken "$1")"
    return 1
  fi
  if [ "$first" -gt 1 ]; then
    head -n $((first - 1)) "$1" || return 1
  fi
  _block_foreign "$1" "$first" "$last" || return 1
  tail -n +$((last + 1)) "$1" || return 1
}

block_has() { # file
  [ -f "$1" ] && [ -n "$(_block_line "$BLOCK_BEGIN" "$1")" ]
}

_block_write() { # file content rest-file new-file
  local file=$1 record
  _block_strip "$file" >"$3" || return 1
  { printf '%s\n%s\n%s\n' "$BLOCK_BEGIN" "$2" "$BLOCK_END" && cat "$3"; } >"$4" || return 1
  record=$(_block_record "$file")
  mkdir -p "$(dirname "$record")" || return 1
  if [ -f "$file" ] && cmp -s "$4" "$file"; then
    info "$(t block_unchanged "$file")"
  else
    mkdir -p "$(dirname "$file")" || return 1
    if [ -e "$file" ]; then
      backup_file "$file" || return 1
    else
      printf '%s\n' "$file" >>"$NOCTRA_STATE/created" || return 1
    fi
    cat "$4" >"$file" || return 1
    ok "$(t block_written "$file")"
  fi
  printf '%s\n' "$2" >"$record" || return 1
  if ! grep -qxF -- "$file" "$NOCTRA_STATE/managed" 2>/dev/null; then
    printf '%s\n' "$file" >>"$NOCTRA_STATE/managed" || return 1
  fi
}

block_set() { # file content
  local dir status=0
  dir=$(mktemp -d) || return 1
  _block_write "$1" "$2" "$dir/rest" "$dir/new" || status=1
  rm -rf "$dir"
  [ "$status" -eq 0 ] || err "$(t block_failed "$1")"
  return "$status"
}

_block_clear() { # file new-file
  _block_strip "$1" >"$2" || return 1
  backup_file "$1" || return 1
  if [ ! -s "$2" ] && grep -qxF -- "$1" "$NOCTRA_STATE/created" 2>/dev/null; then
    rm -f "$1" || return 1
    rmdir "$(dirname "$1")" 2>/dev/null || true
  else
    cat "$2" >"$1" || return 1
  fi
}

block_remove() { # file
  local tmp status=0
  block_has "$1" || return 0
  tmp=$(mktemp) || return 1
  _block_clear "$1" "$tmp" || status=1
  rm -f "$tmp"
  if [ "$status" -ne 0 ]; then
    err "$(t block_failed "$1")"
    return 1
  fi
  ok "$(t block_removed "$1")"
}
