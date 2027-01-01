# shellcheck shell=bash disable=SC2034
# Paths, versions and settings.

NOCTRA_VERSION=1.35.1
# shellcheck disable=SC2034
NOCTRA_COMMANDS='install update uninstall doctor theme motion backdrop gadgets dash cat focus todo agenda status speed scene notify lang stack project workspace float note run env db new ssh container sync ai commit bench keys guide restore'

NOCTRA_CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}/noctra
NOCTRA_STATE=${XDG_STATE_HOME:-$HOME/.local/state}/noctra
NOCTRA_CACHE=${XDG_CACHE_HOME:-$HOME/.cache}/noctra
NOCTRA_DATA=${XDG_DATA_HOME:-$HOME/.local/share}
NOCTRA_PLUGINS=$NOCTRA_DATA/noctra-plugins
NOCTRA_BIN=$HOME/.local/bin
CONFIG_ROOT=${XDG_CONFIG_HOME:-$HOME/.config}
SETTINGS=$NOCTRA_CONFIG/settings.conf

case $(uname -s) in
  Darwin) OS=macos ;;
  *) OS=linux ;;
esac
case $(uname -m) in
  arm64 | aarch64) ARCH=arm64 ;;
  *) ARCH=x64 ;;
esac

# Tools installed by Noctra must be found even before the shell is set up.
PATH=$NOCTRA_BIN:$PATH
export PATH

has() { command -v "$1" >/dev/null 2>&1; }

# Git hooks and some dotfile setups name a repository in the environment. The own repositories of Noctra must never be mixed up with it.
git_own() {
  # shellcheck disable=SC2046
  ! has git || unset $(git rev-parse --local-env-vars 2>/dev/null) GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_AUTHOR_DATE \
    GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL GIT_COMMITTER_DATE
}

# Settings are plain key=value lines. They are read, never executed.
conf_get() { # key default
  local value=
  [ ! -f "$SETTINGS" ] || value=$(sed -n "s/^$1=//p" "$SETTINGS" | tail -n 1)
  printf '%s' "${value:-${2:-}}"
}

conf_set() { # key value
  [ "$(conf_get "$1")" != "$2" ] || return 0
  mkdir -p "$NOCTRA_CONFIG"
  local tmp
  tmp=$(mktemp "$NOCTRA_CONFIG/.settings.XXXXXX")
  [ ! -f "$SETTINGS" ] || grep -v "^$1=" "$SETTINGS" >"$tmp" || true
  printf '%s=%s\n' "$1" "$2" >>"$tmp"
  mv "$tmp" "$SETTINGS"
}

# In a Turkish environment [a-z] leaves out the "i", so patterns must not depend on the language of the user.
matches() ( # text pattern
  LC_ALL=C
  [[ $1 =~ $2 ]]
)

# Reads all input: with pipefail an early exit would fail the writing side.
in_list() { grep -xF -- "$1" >/dev/null; }
