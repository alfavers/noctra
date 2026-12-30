load helper

# Two private tmux servers: "outer" is the one the user works in, "noctra-ai" belongs to the panel.
setup() {
  command -v tmux >/dev/null || skip "tmux is missing"
  clean_env
  ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd -P)
  # The path of a socket is limited to about 100 characters.
  HOME=$(mktemp -d /tmp/sd.XXXXXX) || return 1
  HOME=$(cd "$HOME" && pwd -P)
  export HOME ROOT TMUX_TMPDIR=$HOME LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 TERM=xterm-256color SHELL=/bin/sh
  unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME ZDOTDIR LC_MESSAGES TMUX TMUX_PANE
  export DBUS_SESSION_BUS_ADDRESS=disabled: # never the keyring of the real user
  mkdir -p "$HOME/.local/bin" "$HOME/.config/noctra" "$HOME/one/.git" "$HOME/one/sub" "$HOME/two.x y/.git"
  ln -s "$ROOT/bin/noctra" "$HOME/.local/bin/noctra"
  export PATH=$HOME/.local/bin:$PATH
  echo ai_provider=claude-code >"$HOME/.config/noctra/settings.conf"
  cat >"$HOME/.local/bin/claude" <<'STUB'
#!/bin/sh
echo "$$ $PWD" >>"$HOME/started"
[ ! -e "$HOME/broken" ] || { echo broken; exit 1; }
echo "agent $$"
while read -r line; do [ "$line" != quit ] || exit 0; echo "got $line"; done
STUB
  chmod +x "$HOME/.local/bin/claude"
  cd "$HOME" || return 1
}

teardown() {
  [ -n "${TMUX_TMPDIR:-}" ] && [ "$TMUX_TMPDIR" = "$HOME" ] || return 0
  local server
  for server in term outer noctra-ai default; do tmux -L "$server" kill-server 2>/dev/null || true; done
  cd / && rm -rf "$HOME"
}

outer() { tmux -L outer "$@"; }
side() { tmux -L noctra-ai "$@"; }

start() { # dir width
  outer -f "$ROOT/config/tmux/tmux.conf" new-session -d -x "$2" -y 30 -c "$1" cat
}

toggle() { outer run-shell -t "${1:-:}" 'TMUX_PANE=#{pane_id} noctra ai side'; }
panels() { outer list-panes -s -f '#{@noctra_side}' -F '#{pane_id}' | wc -l | tr -d ' '; }

wait_for() { # command...
  local i
  for ((i = 0; i < 100; i++)); do
    if "$@"; then return 0; fi
    sleep 0.05
  done
  echo "timeout: $*"
  outer capture-pane -p || true
  return 1
}
shows() { side capture-pane -p -t "$(side list-sessions -F '#{session_id}' | head -n 1)" 2>/dev/null | grep -qF "$1"; }
attached() { [ "$(side list-clients 2>/dev/null | wc -l | tr -d ' ')" = "$1" ]; }
sessions() { [ "$(side list-sessions 2>/dev/null | wc -l | tr -d ' ')" = "$1" ]; }

@test "the panel closes and opens again with the same agent" {
  start "$HOME/one/sub" 160
  toggle
  wait_for shows "agent "
  wait_for attached 1
  [ "$(panels)" = 1 ]
  # Full height on the right, about 38 %.
  [ "$(outer display-message -p '#{pane_at_right}#{pane_at_top}#{pane_at_bottom} #{pane_width}')" = '111 60' ]
  # Keys reach the agent.
  outer send-keys hello Enter
  wait_for shows "got hello"
  toggle
  wait_for attached 0
  [ "$(panels)" = 0 ]
  toggle
  wait_for attached 1
  shows "got hello"
  [ "$(wc -l <"$HOME/started")" -eq 1 ]
  [ "$(cut -d' ' -f2- "$HOME/started")" = "$HOME/one" ]
  # The end of the agent closes the panel.
  outer send-keys quit Enter
  wait_for sessions 0
  wait_for eval '[ "$(panels)" = 0 ]'
}

@test "every project has its own agent, also with odd folder names" {
  mkdir -p "$HOME/three #(touch pwned) #S/.git"
  start "$HOME/one" 160
  toggle
  wait_for sessions 1
  outer new-window -c "$HOME/two.x y" cat
  toggle
  wait_for sessions 2
  outer new-window -c "$HOME/three ##(touch pwned) ##S" cat
  toggle
  wait_for sessions 3
  wait_for eval '[ "$(wc -l <"$HOME/started")" -eq 3 ]'
  [ "$(cut -d' ' -f2- "$HOME/started" | sort)" = "$(printf '%s\n' "$HOME/one" "$HOME/three #(touch pwned) #S" "$HOME/two.x y")" ]
  [ -z "$(find "$HOME" -name pwned)" ]
  [ "$(panels)" = 3 ]
  # A toggle only concerns its own window.
  toggle
  [ "$(panels)" = 2 ]
  # The same project again, from another window.
  outer new-window -c "$HOME/one/sub" cat
  toggle
  wait_for attached 3
  sessions 3
}

@test "keys toggle in the window of the client, two quick presses cancel out" {
  start "$HOME/one" 100
  # A client needs a terminal: a third server lends one.
  tmux -L term -f /dev/null new-session -d -x 100 -y 30 "env -u TMUX tmux -L outer attach"
  press() { tmux -L term send-keys "$@"; }
  wait_for eval '[ -n "$(outer list-clients)" ]'
  press C-a a
  wait_for attached 1
  # Narrow window: half of it.
  width=$(outer display-message -p '#{pane_width}')
  [ "$width" -ge 49 ] && [ "$width" -le 50 ]
  press C-a a
  wait_for attached 0
  # The sequence that kitty sends for Ctrl+Shift+I.
  press -l $'\e[5790;90~'
  wait_for attached 1
  press -l $'\e[5790;90~'
  wait_for attached 0
  press C-a a C-a a
  outer run-shell true
  sleep 1
  [ "$(panels)" = 0 ]
  [ "$(wc -l <"$HOME/started")" -eq 1 ]
}

@test "an error stays readable until a key is pressed" {
  start "$HOME/one" 160
  touch "$HOME/broken"
  toggle
  wait_for shows "Press any key"
  shows broken
  outer send-keys x
  wait_for sessions 0
  wait_for eval '[ "$(panels)" = 0 ]'
  # Closing the panel instead also forgets the error.
  toggle
  wait_for shows "Press any key"
  toggle
  wait_for sessions 0
  rm "$HOME/broken"
  toggle
  wait_for shows "agent "
}

@test "outside a project the reason is shown" {
  command -v python3 >/dev/null || skip "python3 is missing"
  echo ai_provider=claude >"$HOME/.config/noctra/settings.conf"
  start "$HOME" 160
  toggle
  wait_for shows "Press any key"
  shows "✗"
}

@test "outside tmux the panel runs in place and works without tmux" {
  tmux -L term -f /dev/null new-session -d -x 100 -y 30 -c "$HOME/one" \
    "env -u TMUX -u TMUX_PANE noctra ai side; echo left; cat"
  wait_for shows "agent "
  # The key of kitty leaves it again.
  tmux -L term send-keys -l $'\e[5790;90~'
  wait_for eval 'tmux -L term capture-pane -p | grep -q left'
  sessions 1
  mkdir "$HOME/bin"
  for tool in bash env dirname basename readlink uname sed tail tr cksum cut cat; do ln -s "$(command -v "$tool")" "$HOME/bin/"; done
  ln -s "$(command -v python3)" "$HOME/bin/" || true
  cd "$HOME/one/sub"
  PATH=$HOME/bin run "$ROOT/bin/noctra" ai side <<<quit
  [ "$status" -eq 0 ]
  [[ $output == *"agent "* ]]
}

@test "in a wide window without tmux the panel opens beside the shell, and nothing of it stays" {
  printf '#!/bin/sh\necho left side $FOO; exec cat\n' >"$HOME/shell" && chmod +x "$HOME/shell"
  mkdir -p "$HOME/two.x y/a#{pid};"
  # The first server stands for the terminal, the second one is the usual server of the user.
  tmux -L term -f /dev/null new-session -d -x 160 -y 30 -c "$HOME/two.x y" \
    "cd 'a#{pid};'; env -u TMUX -u TMUX_PANE TMPDIR='$HOME' XDG_RUNTIME_DIR='$HOME' FOO='b\"ar' SHELL='$HOME/shell' noctra ai side; echo back; cat"
  wait_for shows "agent "
  # The variables of this shell arrive, although a server of tmux may have others.
  wait_for eval "tmux -L term capture-pane -p | grep -qF 'left side b\"ar'"
  [ "$(tmux list-panes -a | wc -l)" -eq 2 ]
  [ "$(tmux display-message -p '#{pane_width}')" = 60 ]
  # Alt+I closes the panel, the shell stays.
  tmux -L term send-keys M-i
  wait_for eval '[ "$(tmux list-panes -a | wc -l)" -eq 1 ]'
  tmux -L term send-keys C-d
  wait_for eval 'tmux -L term capture-pane -p | grep -q back'
  ! tmux list-sessions 2>/dev/null
  ! ls "$HOME"/noctra.* 2>/dev/null
  sessions 1
}

@test "both keys open the panel from the command line of zsh" {
  command -v zsh >/dev/null || skip "zsh is missing"
  noctra install --config-only --yes >/dev/null
  echo ai_provider=claude-code >>"$HOME/.config/noctra/settings.conf"
  for key in $'\ei' $'\e[5790;90~'; do
    rm -f "$HOME/started"
    tmux -L term -f /dev/null new-session -d -x 160 -y 30 -c "$HOME/one" "env -u TMUX -u TMUX_PANE SHELL=/bin/sh zsh -d -i"
    wait_for eval 'tmux -L term capture-pane -p | grep -q "[^ ]"'
    sleep 1
    tmux -L term send-keys -l "$key"
    wait_for shows "agent "
    # What counts is the screen of the user: panel and typed text.
    wait_for eval 'tmux -L term capture-pane -p | grep -q "agent "'
    tmux -L term send-keys -l 'typed text'
    wait_for eval 'tmux -L term capture-pane -p | grep -q "typed text"'
    [ "$(tmux list-panes -a | wc -l)" -eq 2 ]
    # Beside the panel runs zsh again, even if the desktop still names another shell, and in new windows as well.
    left=$(tmux list-panes -a -f '#{pane_at_left}' -F '#{pane_id}')
    tmux send-keys -t "$left" 'echo "zsh-${ZSH_VERSION:+yes}"' Enter
    wait_for eval 'tmux capture-pane -p -t "$left" | grep -qx "zsh-yes"'
    [ "$(basename "$(tmux show-options -gv default-shell)")" = zsh ]
    # The greeting is there again, once and in one piece, and stays when the panel closes.
    [ "$(tmux capture-pane -p -t "$left" | grep -c '██║ ╚████║╚██████╔╝')" = 1 ]
    [ "$(tmux capture-pane -p -t "$left" | grep -c ' noctra  menu')" = 1 ]
    tmux -L term send-keys -l $'\ei'
    wait_for eval '[ "$(tmux list-panes -a | wc -l)" -eq 1 ]'
    # However often it opens and closes, nothing is pushed out of the window.
    before=$(tmux capture-pane -p -t "$left" | head -9)
    for panes in 2 1 2 1; do
      tmux -L term send-keys -l $'\ei'
      wait_for eval '[ "$(tmux list-panes -a | wc -l)" -eq "$panes" ]'
      sleep 0.3
    done
    [ "$(tmux capture-pane -p -t "$left" | head -9)" = "$before" ]
    tmux -L term kill-server
    side kill-server
    wait_for eval '! tmux list-sessions 2>/dev/null'
  done
}

@test "the kitten for kitty opens, closes and hands over to tmux" {
  command -v python3 >/dev/null || skip "python3 is missing"
  mkdir -p "$HOME/kittens/tui"
  echo 'result_handler = lambda **options: lambda function: function' >"$HOME/kittens/tui/handler.py"
  PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$HOME:$ROOT/config/kitty python3 - <<'PY'
from types import SimpleNamespace as Fake
import side

class Tab(list):
    enabled_layouts = ["splits", "stack"]
    current_layout = Fake(name="stack")
    def goto_layout(self, name): self.current_layout = Fake(name=name)
    def layout_action(self, name, args): calls.append((name, *args))

calls = []
window = Fake(user_vars={}, write_to_child=calls.append)
tab = Tab([window])
boss = Fake(active_window=window, active_tab=tab, mark_window_for_close=calls.append,
            call_remote_control=lambda source, args: calls.append(args[0]))
def press():
    calls.clear()
    side.handle_result([], None, 1, boss)
    return list(calls)

side.in_tmux = lambda window: False
assert press() == ["launch", ("move_to_screen_edge", "right"), ("bias", "38")]
assert tab.current_layout.name == "splits"
side.in_tmux = lambda window: True
assert press() == [side.TMUX_KEY]
# A program that only sets the variable does not get its window closed.
tab.append(Fake(user_vars={"noctra_side": "1"}, child=Fake(argv=["zsh"])))
assert press() == [side.TMUX_KEY]
panel = Fake(user_vars={"noctra_side": "1"}, child=Fake(argv=["zsh", "-ic", "exec noctra _side"]))
tab.append(panel)
assert press() == [panel]
PY
  noctra theme night >/dev/null
  grep -qxF "map kitty_mod+i kitten \"$ROOT/config/kitty/side.py\"" "$HOME/.cache/noctra/theme/kitty.conf"
  # The key has to be the same everywhere.
  for file in tmux/tmux.conf tmux/side.conf kitty/side.py; do grep -qF '[5790;90~"' "$ROOT/config/$file"; done
  for file in tmux/tmux.conf tmux/side.conf; do grep -q '^bind -n M-i ' "$ROOT/config/$file"; done
}
