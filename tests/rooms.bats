#!/usr/bin/env bats
load helper

# A tmux of its own for each test, with a path that is short enough for its socket.
setup_file() { command -v tmux >/dev/null || skip "no tmux"; }

begin() {
  TMUX_TMPDIR=$(mktemp -d /tmp/nt.XXXXXX)
  export TMUX_TMPDIR SHELL=/bin/sh
}

teardown() {
  [ -z "${TMUX_TMPDIR##/tmp/nt.*}" ] && {
    tmux kill-server 2>/dev/null || true
    rm -rf "${TMUX_TMPDIR:?}"
  }
  background_done
}

places() { tmux list-panes -a -F '#{session_name}|#{window_index}|#{window_name}|#{window_active}|#{pane_current_path}' | sort; }

@test "workspaces come back after the end of tmux, with names, folders and layout" {
  begin
  mkdir -p "$HOME/a b" "$HOME/größe"
  tmux -f /dev/null new-session -d -s "my 'shop'" -n 'co de' -x 120 -y 40 -c "$HOME/a b"
  tmux split-window -h -t "=my 'shop':" -c "$HOME/größe"
  tmux split-window -v -t "=my 'shop':" -c "$HOME"
  tmux new-window -t "=my 'shop':5" -n 'x|y #{z}' -c "$HOME/größe"
  tmux new-session -d -s float-main
  tmux new-session -d -s servers-12
  tmux set-option -t float-main: @noctra_passing 1
  tmux set-option -t servers-12: @noctra_passing 1
  before=$(places | grep -v 'float-\|servers-')
  layout=$(tmux display-message -p -t "=my 'shop':0" '#{window_layout}')
  noctra workspace save
  [ "$(stat -c %a "$HOME"/.local/state/noctra/workspaces/*.json 2>/dev/null || stat -f %Lp "$HOME"/.local/state/noctra/workspaces/*.json)" = 600 ]
  # What runs now is nothing to restore.
  noctra workspace restore && return 1
  tmux kill-server
  rmdir "$HOME/größe" && mkdir "$HOME/größe"
  noctra workspace | grep -q "my 'shop'"
  noctra workspace offer | grep -q "my 'shop'"
  noctra workspace restore
  [ "$(places)" = "$before" ]
  # The sizes without the numbers of the panes and the checksum.
  plain() { sed 's/"I":"%[0-9]*"//g; s/"[al]":[a-z0-9]*,//g; s/^[0-9a-f]*,//; s/\([0-9]*x[0-9]*,[0-9]*,[0-9]*\),[0-9]*/\1/g'; }
  [ "$(tmux display-message -p -t "=my 'shop':0" '#{window_layout}' | plain)" = "$(printf '%s\n' "$layout" | plain)" ]
  noctra workspace restore | grep -q 'already running'
  [ -z "$(noctra workspace offer)" ]
}

@test "a folder that is gone and a strange file do not stop it" {
  begin
  mkdir -p "$HOME/there/deep" "$HOME/.local/state/noctra/workspaces"
  tmux -f /dev/null new-session -d -s one -c "$HOME/there/deep"
  noctra workspace save
  tmux kill-server
  rmdir "$HOME/there/deep"
  cd "$HOME/.local/state/noctra/workspaces"
  echo '{"sessions": [1, {"name": "bad"}, {"name": "x", "windows": [{"panes": []}]}]}' >9999999999-1.json
  echo 'no json' >9999999999-2.json
  echo '{"sessions": 5}' >9999999999-3.json
  pane='"panes": [{"folder": "/", "program": "sh", "active": true}]'
  echo '{"sessions": [{"name": "y", "last": Infinity, "windows": [{"index": 0, "name": "", "active": true, "layout": "", "size": [80, 24], '"$pane"'}]}]}' >9999999999-4.json
  echo '{"sessions": [{"name": "y\u0000", "windows": [{"index": 0, "name": "\ud800", "active": true, "layout": "", "size": [], '"$pane"'}]}]}' >9999999999-5.json
  python3 -c 'print("[" * 200000)' >9999999999-6.json
  noctra workspace | grep -q one
  noctra workspace restore
  places | grep -q "^one|0|.*|1|$HOME/there$"
  [ "$(tmux list-sessions | wc -l)" -eq 1 ]
  noctra workspace forget
  noctra workspace | grep -q 'Nothing to restore'
}

@test "a name never runs a command, and comes back as it was" {
  begin
  # The files would appear in the folder of the test or next to the new session.
  mkdir -p "$HOME/w/#(touch ran-dir)" "$HOME/w/#[x]#S"
  cd "$HOME/w/#(touch ran-dir)"
  tmux -f /dev/null new-session -d -s 'a##(touch ran-ses)#[y]' -n 'w##(touch ran-win)##{pid}'
  cd "$HOME/w/#[x]#S"
  # With a name: for a moment tmux calls a new window after itself.
  tmux new-window -d -t a -n '###S'
  tmux split-window -d -t a:1
  before=$(places)
  [[ $before == *'a#(touch ran-ses)'*'w#(touch ran-win)#{pid}'*'/w/#(touch ran-dir)'* ]] || false
  cd "$HOME"
  noctra workspace save
  tmux kill-server
  noctra workspace restore
  [ "$(places)" = "$before" ]
  git init -q "$HOME/w/#(touch ran-dir)"
  cd "$HOME/w/#(touch ran-dir)"
  noctra float 2>/dev/null </dev/null || true
  noctra project . 2>/dev/null </dev/null || true
  tmux list-sessions | grep -q '^float-main'
  tmux list-panes -a -F '#{window_name} #{pane_current_path}' | grep -qF "git $HOME/w/#(touch ran-dir)"
  sleep 1
  [ -z "$(find "$HOME" "$ROOT" -name 'ran-*' -not -path "$ROOT/.git/*")" ]
}

@test "a tmux that still runs elsewhere is not over" {
  begin
  tmux -f /dev/null new-session -d -s one
  noctra workspace save
  [ -z "$(noctra workspace offer)" ]
  # Seen from a second server, the first one is not over.
  first=$TMUX_TMPDIR file=$(echo "$HOME"/.local/state/noctra/workspaces/*.json)
  TMUX_TMPDIR=$(mktemp -d /tmp/nt.XXXXXX)
  tmux -f /dev/null new-session -d -s other
  offered=$(noctra workspace offer)
  # Saved before the start of the computer: the number now belongs to another one.
  touch -t 200001010000 "$file"
  older=$(noctra workspace offer)
  tmux kill-server
  rm -rf "${TMUX_TMPDIR:?}"
  TMUX_TMPDIR=$first
  [ -z "$offered" ]
  [[ $older == *one* ]] || false
}

@test "a locked folder does not stop the other sessions" {
  begin
  [ "$(id -u)" -ne 0 ] || skip "root may open everything"
  mkdir -p "$HOME/locked/in"
  tmux -f /dev/null new-session -d -s one -c "$HOME/locked/in"
  tmux new-session -d -s two -c "$HOME"
  noctra workspace save
  tmux kill-server
  sleep 0.3
  chmod 000 "$HOME/locked"
  noctra workspace restore
  found=$(places)
  chmod 700 "$HOME/locked"
  [[ $found == *"one|0|"*"|$HOME"*"two|0|"* ]] || false
}

@test "the bar saves once a minute, and only as long as it is wanted" {
  begin
  noctra install --config-only --yes --lang en --theme night
  grep -q 'NOCTRA_ROOMS' "$HOME/.cache/noctra/theme/tmux.conf"
  tmux -f /dev/null new-session -d -s one
  sh "$ROOT/gadgets/rooms-save.sh"
  file=$(echo "$HOME"/.local/state/noctra/workspaces/*.json)
  grep -q one "$file"
  tmux rename-session -t one two
  sh "$ROOT/gadgets/rooms-save.sh"
  ! grep -q two "$file"
  rm "$HOME/.local/state/noctra/workspaces/stamp"
  sh "$ROOT/gadgets/rooms-save.sh"
  grep -q two "$file"
  noctra workspace off
  ! grep -q 'NOCTRA_ROOMS' "$HOME/.cache/noctra/theme/tmux.conf"
  run noctra workspace nonsense
  [ "$status" -eq 2 ]
}

@test "notes belong to the project and only to the user" {
  noctra note show | grep -q 'No notes'
  mkdir -p shop/src && git init -q shop && cd shop/src
  noctra note call "the \$(client)" '`today`'
  noctra note second
  file=$(echo "$HOME"/.local/share/noctra/notes/shop-*.md)
  [ "$(cat "$file")" = "$(printf '# shop\n\n- call the $(client) `today`\n- second')" ]
  [ "$(noctra note show)" = "$(cat "$file")" ]
  [ "$(stat -c %a "$file" 2>/dev/null || stat -f %Lp "$file")" = 600 ]
  EDITOR='echo open' VISUAL='' noctra note | grep -q "open $file"
  cd "$HOME"
  noctra note general
  [ -s "$HOME/.local/share/noctra/notes/general.md" ]
}
