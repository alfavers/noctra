#!/usr/bin/env bats
load helper

@test "every scene runs in every size and answers the mouse" {
  python3 "$ROOT/tests/test_worlds.py"
}

@test "the screensaver is off at first and reaches tmux and zsh" {
  noctra install --config-only --yes --lang en --theme night
  theme=$HOME/.cache/noctra/theme
  ! grep -q lock- "$theme/tmux.conf"
  noctra scene saver | grep -q 'is off'
  noctra scene saver 10 | grep -q 'after 10 minutes'
  grep -qx 'set -g lock-after-time 600' "$theme/tmux.conf"
  [ "$(cat "$theme/saver")" = 600 ]
  noctra scene saver off
  [ "$(cat "$theme/saver")" = 0 ]
  for wrong in 0 -1 x 1000 "5 5"; do
    run noctra scene saver "$wrong"
    [ "$status" -eq 2 ]
  done
  run noctra scene </dev/null
  [ "$status" -eq 2 ]
}

@test "the screensaver never replaces a lock of the user, and the AI panel has none" {
  command -v tmux >/dev/null || skip "no tmux"
  noctra install --config-only --yes --lang en --theme night
  theme=$HOME/.cache/noctra/theme/tmux.conf
  TMUX_TMPDIR=$(mktemp -d /tmp/nt.XXXXXX)
  export TMUX_TMPDIR
  unset TMUX
  lock() { tmux -L "$1" show -gv lock-after-time && tmux -L "$1" show -gv lock-command; }
  for name in plain own noctra-ai; do tmux -L "$name" -f /dev/null new-session -d 'sleep 60'; done
  tmux -L own set -g lock-after-time 300 \; set -g lock-command vlock
  noctra scene saver 10
  for name in plain own noctra-ai; do tmux -L "$name" source-file "$theme"; done
  plain=$(lock plain) own=$(lock own) ai=$(lock noctra-ai)
  noctra scene saver 5
  tmux -L plain source-file "$theme"
  changed=$(lock plain)
  noctra scene saver off
  for name in plain own; do tmux -L "$name" source-file "$theme"; done
  plain_off=$(lock plain) own_off=$(lock own)
  for name in plain own noctra-ai; do tmux -L "$name" kill-server; done
  rm -rf "${TMUX_TMPDIR:?}"
  echo "$plain / $own / $ai / $changed / $plain_off / $own_off"
  [[ $plain == 600*'scene --saver' ]] || false
  [[ $changed == 300*'scene --saver' ]] || false
  [ "$own" = $'300\nvlock' ]
  [ "$own_off" = "$own" ]
  [[ $ai == 0* && $ai != *noctra* ]] || false
  [[ $plain_off == 0* && $plain_off != *noctra* ]] || false
}

@test "zsh: a time limit and an alarm of the user stay, and the limit is not exported" {
  noctra install --config-only --yes --lang en --theme night
  noctra scene saver 10
  unset TMUX
  show='echo "T=$TMOUT F=${functions[TRAPALRM]:+yes} $(env | grep -c ^TMOUT=)"'
  [[ $(TMOUT='' zsh -ic "$show" 2>/dev/null | tail -1) == 'T=600 F=yes 0' ]] || false
  mkdir -p "$HOME/.config/noctra"
  echo 'TMOUT=77' >"$HOME/.config/noctra/local.zsh"
  [[ $(zsh -ic "$show" 2>/dev/null | tail -1) == 'T=77 F= 0' ]] || false
  echo 'TRAPALRM() { : mine }' >"$HOME/.config/noctra/local.zsh"
  [[ $(zsh -ic "$show" 2>/dev/null | tail -1) == 'T= F=yes 0' ]] || false
}
