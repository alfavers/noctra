#!/bin/sh
# The bar of tmux starts this every few seconds. Once a minute it notes where the sessions are, otherwise it ends at once.
folder=${XDG_STATE_HOME:-$HOME/.local/state}/noctra/workspaces
[ -z "$(find "$folder/stamp" -mmin -1 2>/dev/null)" ] || exit 0
umask 077
mkdir -p "$folder" && : >"$folder/stamp" || exit 0
exec python3 "$(dirname "$0")/noctra_gadgets.py" workspace save >/dev/null 2>&1
