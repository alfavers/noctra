#!/usr/bin/env bats
load helper

@test "the gadgets work without network and with strange values" {
  python3 "$ROOT/tests/test_gadgets.py"
}

@test "gadgets can be switched one by one and all at once, with the bar of tmux and the greeting" {
  noctra install --config-only --yes --lang en --theme night
  bar=$HOME/.cache/noctra/theme/tmux.conf conf=$HOME/.config/noctra/settings.conf
  grep -q 'NOCTRA_GADGETS.* bar #{client_width}' "$bar"
  noctra gadgets | grep -q '^● cpu'
  noctra gadgets | grep -q '^○ github'
  noctra gadgets off cpu cat
  noctra gadgets list | grep -q '^○ cpu'
  grep -qx 'gadgets_set=-cpu,-cat' "$conf"
  printf 'gadgets_bar=off\n' >>"$conf"
  [ -z "$(noctra _gadget bar 200)" ]
  noctra gadgets bar on
  noctra gadgets bar off
  ! grep -q noctra_gadgets "$bar"
  noctra gadgets bar on
  noctra gadgets off
  ! grep -q noctra_gadgets "$bar"
  [ "$(noctra gadgets list | grep -c '^●')" -eq 0 ]
  [ -z "$(noctra _gadget bar 200)" ]
  noctra gadgets on
  noctra gadgets list | grep -q '^○ cpu'
  noctra gadgets list | grep -q '^● memory'
  noctra gadgets quality eco
  grep -qx gadgets_quality=eco "$conf"
  run noctra gadgets quality best
  [ "$status" -eq 2 ]
  run noctra gadgets off nonsense
  [ "$status" -eq 2 ]
  run noctra gadgets welcome maybe
  [ "$status" -eq 2 ]
}

@test "a gadget of your own: created, tested, shown, switched off" {
  run noctra gadgets new Tea
  [ "$status" -eq 2 ]
  run noctra gadgets new cpu
  [ "$status" -eq 2 ]
  noctra gadgets new tea
  run noctra gadgets new tea
  [ "$status" -eq 1 ]
  noctra gadgets test tea | grep -q 'Hello'
  noctra gadgets list | grep -q '^● tea *Tea$'
  COLUMNS=100 noctra dash --once >/dev/null
  noctra gadgets off tea
  noctra gadgets list | grep -q '^○ tea'
  printf '#!/bin/sh\necho why >&2; exit 4\n' >"$HOME/.config/noctra/gadgets/tea"
  run noctra gadgets test tea
  [ "$status" -eq 1 ]
  [[ $output == *why*4* ]]
  chmod o+w "$HOME/.config/noctra/gadgets/tea"
  run noctra gadgets test tea
  [ "$status" -eq 1 ]
  [[ $output != *why* ]]
  run noctra gadgets test nothing
  [ "$status" -eq 2 ]
}

@test "without python3 only the gadgets are missing" {
  mkdir "$HOME/few"
  for tool in bash sh cat sed grep mkdir mktemp mv rm rmdir ln readlink dirname basename uname cut tr awk git date head tail sort cksum id getent hostname tput stat ls cp chmod cmp find env xcode-select defaults osascript sw_vers sleep; do
    ! command -v "$tool" >/dev/null || ln -sf "$(command -v "$tool")" "$HOME/few/$tool"
  done
  PATH=$HOME/few noctra theme night
  ! grep -q noctra_gadgets "$HOME/.cache/noctra/theme/tmux.conf"
  PATH=$HOME/few run noctra dash
  [ "$status" -eq 1 ]
  [[ $output == *python3* ]]
}

@test "tasks and focus timer" {
  noctra todo 'Call Anna; $(touch x)'
  noctra todo Second task
  [ "$(noctra todo | grep -c 󰄱)" -eq 2 ]
  noctra todo done 1
  [ "$(cat "$HOME/.config/noctra/todo.txt")" = 'Second task' ]
  run noctra todo done
  [ "$status" -eq 2 ]
  noctra todo list | grep -q Second
  run noctra todo done 5
  [ "$status" -eq 2 ]
  run noctra focus 9999
  [ "$status" -eq 2 ]
  noctra focus 25
  noctra focus status | grep -q '25 min'
  noctra focus stop
  noctra focus status | grep -q 'No focus session'
}

@test "the end of a focus session is told once" {
  mkdir "$HOME/fake"
  printf '#!/bin/sh\necho "$@" >>"$HOME/told"\n' | tee "$HOME/fake/notify-send" >"$HOME/fake/osascript"
  chmod +x "$HOME"/fake/*
  [ "$(uname -s)" = Linux ] || skip "macOS uses the program of the system"
  mkdir -p "$HOME/.local/state/noctra"
  end=$(python3 -c 'import time; print(round(time.time() + 1, 3))')
  printf '{"end": %s, "minutes": 25}' "$end" >"$HOME/.local/state/noctra/focus.json"
  PATH=$HOME/fake:$PATH NOCTRA_LANG=en noctra _gadget focus-wait "$end"
  [ "$(wc -l <"$HOME/told")" -eq 1 ]
  grep -q 'Time for a break' "$HOME/told"
  noctra focus status | grep -q 'today: 1'
}

@test "commits of all projects count once and only the own ones" {
  command -v fd >/dev/null || skip "needs fd"
  mkdir -p "$HOME/projects/a"
  git init -q "$HOME/projects/a"
  git -C "$HOME/projects/a" config user.name A && git -C "$HOME/projects/a" config user.email a@example.com
  git -C "$HOME/projects/a" commit -q --allow-empty -m one
  git -C "$HOME/projects/a" commit -q --allow-empty -m two --author='B <b@example.com>'
  git clone -q "$HOME/projects/a" "$HOME/projects/b"
  git -C "$HOME/projects/b" config user.email a@example.com
  [ -n "$(noctra _projects)" ] || skip "no folder for projects"
  noctra _gadget refresh git
  grep -q "\"$(date +%F)\": 1}" "$HOME/.cache/noctra/gadgets/git.json"
}

@test "the dashboard draws, takes keys and leaves the terminal as it was" {
  command -v tmux >/dev/null || skip "needs tmux"
  noctra theme night
  unset TMUX
  tmux -L dash -f /dev/null new-session -d -s d -x 120 -y 40 "$ROOT/bin/noctra dash; stty -a | grep -o ' echo ' ; echo left; sleep 30"
  for _ in $(seq 60); do tmux -L dash capture-pane -p -t d | grep -q Processor && break || sleep 0.1; done
  tmux -L dash capture-pane -p -t d | grep -q Processor
  tmux -L dash send-keys -t d e
  for _ in $(seq 40); do tmux -L dash capture-pane -p -t d | grep -q 'Sky and season' && break || sleep 0.1; done
  tmux -L dash send-keys -t d Space Escape
  for _ in $(seq 40); do grep -qs -- -cat "$HOME/.config/noctra/settings.conf" && break || sleep 0.1; done
  grep -q -- '-cat' "$HOME/.config/noctra/settings.conf"
  sleep 0.6
  tmux -L dash send-keys -t d q
  for _ in $(seq 40); do tmux -L dash capture-pane -p -t d | grep -q left && break || sleep 0.1; done
  tmux -L dash capture-pane -p -t d >"$HOME/end"
  tmux -L dash kill-server
  grep -q left "$HOME/end" && grep -q echo "$HOME/end"
}

@test "a new tab shows the values below the greeting, also while something is typed" {
  command -v tmux >/dev/null && command -v zsh >/dev/null || skip "needs tmux and zsh"
  noctra install --config-only --yes --lang en --theme night --name Hadi
  unset TMUX
  export SHLVL=0 TERM=xterm-256color
  for switch in on off; do
    noctra gadgets welcome $switch
    tmux -L tab -f /dev/null new-session -d -s t -x 120 -y 30 'env -u TMUX zsh -d -i'
    for _ in $(seq 80); do tmux -L tab capture-pane -p -t t | grep -q Hadi && break || sleep 0.1; done
    tmux -L tab send-keys -t t 'echo typed'
    for _ in $(seq 40); do tmux -L tab capture-pane -p -t t | grep -q '=.\..=' && break || sleep 0.1; done
    tmux -L tab capture-pane -p -t t >"$HOME/$switch"
    tmux -L tab kill-server
  done
  # One line below the keys: logo from 2 to 7, greeting 9, keys 10.
  sed -n 11p "$HOME/on" | grep -q '=.\..=.*%'
  grep -q 'echo typed' "$HOME/on"
  ! grep -q '=.\..=' "$HOME/off"
}

@test "the bar of a fresh tmux shows values, whatever the folder is called" {
  command -v tmux >/dev/null || skip "needs tmux"
  unset TMUX
  odd="$HOME/a)b %H \$HOME 'c"
  mkdir "$odd"
  cp -R "$ROOT/bin" "$ROOT/lib" "$ROOT/gadgets" "$ROOT/themes" "$ROOT/locales" "$ROOT/config" "$odd/"
  "$odd/bin/noctra" theme night
  tmux -L bar -f "$HOME/.cache/noctra/theme/tmux.conf" new-session -d -s b
  tmux -L bar show-options -gv status-right >"$HOME/line"
  tmux -L bar show-environment -g NOCTRA_GADGETS >"$HOME/path"
  tmux -L bar kill-server
  # Version 3.4 shows a backslash in front of each dollar sign, the value has none.
  tr -d '\\' <"$HOME/line" | grep -qF '"$NOCTRA_GADGETS"'
  [ "$(tr -d '\\' <"$HOME/path")" = "NOCTRA_GADGETS=$odd/gadgets/noctra_gadgets.py" ]
  # What the shell of the bar gets from tmux.
  NOCTRA_GADGETS=$odd/gadgets/noctra_gadgets.py sh -c 'python3 "$NOCTRA_GADGETS" bar 200' | grep -q '%'
}
