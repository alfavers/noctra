# shellcheck shell=bash
# Variables of a project from the keyring or a .env file. The work is done by agent/noctra_env.py.

# -E: a PYTHONPATH of the project must not bring other modules in.
_project_env() {
  NOCTRA_LANG=$NOCTRA_LANG NOCTRA_YES=${NOCTRA_YES:-0} NOCTRA_LC_CTYPE=${LC_CTYPE:-} python3 -E "$NOCTRA_HOME/agent/noctra_env.py" "$@"
}

cmd_env() {
  has python3 || {
    err "$(t ai_no_python)"
    return 1
  }
  _project_env "$@"
}

# True if something is saved for this folder or one above it. A note that cannot be read counts as well.
_env_noted() {
  local dir
  set -- "$NOCTRA_CONFIG"/env/*.json
  [ -f "$1" ] || return 1
  dir=$(pwd -P)
  case $dir in *[\"\\[:cntrl:]]*) return 0 ;; esac
  [ "$(LC_ALL=C grep -lF '"path": "' "$@" | wc -l)" -eq $# ] || return 0
  # A name that is not valid UTF-8 stands there with a replacement character.
  ! LC_ALL=C grep -F $'\xef\xbf\xbd' "$@" >/dev/null || return 0
  while :; do
    ! LC_ALL=C grep -iF "\"path\": \"$dir\"" "$@" >/dev/null || return 0
    [ "$dir" != / ] || return 1
    dir=$(dirname "$dir")
  done
}

# Starts a command with the variables of the project. Whoever has none does not depend on Python.
env_start() { # command...
  if [ "${NOCTRA_ENV:-}" != 0 ] && _env_noted; then _project_env _start "$@"; else "$@"; fi
}
