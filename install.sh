#!/usr/bin/env bash
# Noctra bootstrap: puts the program into ~/.local/share/noctra and starts the installer.
#   ./install.sh [options]        see: ./install.sh --help
#   ./install.sh --dev [options]  use this checkout directly
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
target=${XDG_DATA_HOME:-$HOME/.local/share}/noctra

case ${1:-} in
  --dev)
    shift
    exec "$here/bin/noctra" install "$@"
    ;;
  -h | --help) exec "$here/bin/noctra" install --help ;;
esac

# Dev containers clone this repository as dotfiles and run this file without a terminal.
if [ $# -eq 0 ] && [ ! -t 0 ] && { [ -e /.dockerenv ] || [ -e /run/.containerenv ] || [ -n "${CODESPACES:-}" ]; }; then
  exec "$here/bin/noctra" install --yes --lean
fi

command -v git >/dev/null 2>&1 || {
  echo "git is required / git wird benötigt" >&2
  exit 1
}

if [ "$here" != "$target" ]; then
  if [ -d "$target/.git" ]; then
    git -C "$target" pull --ff-only
  else
    git clone "$(git -C "$here" remote get-url origin 2>/dev/null || printf '%s' "$here")" "$target"
  fi
fi
exec "$target/bin/noctra" install "$@"
