load helper

seed() {
  mkdir -p "$HOME/.config/kitty"
  printf 'export MINE=1' >"$HOME/.zshrc" # no trailing newline on purpose
  printf 'font_size 9\n' >"$HOME/.config/kitty/kitty.conf"
  printf '[user]\n\tname = Test\n' >"$HOME/.gitconfig"
}

@test "installing twice changes nothing the second time" {
  seed
  noctra install --config-only
  before=$(snapshot)
  run noctra install --config-only
  [ "$status" -eq 0 ]
  [ "$before" = "$(snapshot)" ]
  [ "$(find "$HOME/.local/state/noctra/backups" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1 ]
}

@test "uninstall leaves user files byte for byte as before" {
  seed
  before=$(snapshot)
  noctra install --config-only
  [ "$before" != "$(snapshot)" ]
  noctra uninstall
  [ "$before" = "$(snapshot)" ]
}

@test "text the user adds around the block survives" {
  noctra install --config-only
  printf 'alias a=b\n' >>"$HOME/.zshrc"
  { printf '# first\n'; cat "$HOME/.zshrc"; } >"$HOME/x" && mv "$HOME/x" "$HOME/.zshrc"
  noctra install --config-only
  noctra uninstall
  [ "$(cat "$HOME/.zshrc")" = "$(printf '# first\nalias a=b')" ]
}

@test "a symlinked file stays a symlink" {
  mkdir "$HOME/dot" && printf 'x=1\n' >"$HOME/dot/zshrc" && ln -s dot/zshrc "$HOME/.zshrc"
  noctra install --config-only
  [ -L "$HOME/.zshrc" ]
  grep -q noctra "$HOME/dot/zshrc"
}

@test "a damaged block is refused and the file is untouched" {
  printf '# >>> noctra >>>\nx=1\n' >"$HOME/.zshrc"
  before=$(cat "$HOME/.zshrc")
  run noctra install --config-only
  [ "$status" -eq 1 ]
  [ "$before" = "$(cat "$HOME/.zshrc")" ]
}

@test "restore brings back the old content" {
  seed
  noctra install --config-only
  id=$(ls "$HOME/.local/state/noctra/backups")
  noctra restore "$id"
  [ "$(cat "$HOME/.zshrc")" = 'export MINE=1' ]
}

@test "restore refuses paths" {
  run noctra restore ../../..
  [ "$status" -eq 2 ]
}

@test "invalid choices change nothing" {
  seed
  before=$(snapshot)
  run noctra install --config-only --theme nope
  [ "$status" -eq 2 ]
  run noctra install --config-only --stacks node,nope
  [ "$status" -eq 2 ]
  run noctra install --config-only --theme
  [ "$status" -eq 2 ]
  [ "$before" = "$(snapshot)" ]
}

@test "without consent nothing happens" {
  seed
  before=$(snapshot)
  NOCTRA_YES=0 run noctra install --config-only </dev/null
  [ "$status" -eq 1 ]
  [ "$before" = "$(snapshot)" ]
}

@test "git reads the included configuration and user values win" {
  printf '[pull]\n\tff = only\n[init]\n\tdefaultBranch = trunk\n' >"$HOME/.gitconfig"
  noctra install --config-only
  [ "$(git config --global --includes init.defaultBranch)" = trunk ]
  [ "$(git config --global --includes merge.conflictStyle)" = diff3 ]
}

@test "a wrong checksum is rejected" {
  # shellcheck disable=SC2016
  run bash -c 'NOCTRA_HOME=$ROOT; for l in env i18n ui fetch; do . "$ROOT/lib/$l.sh"; done; i18n_load en
    curl() { while [ $# -gt 0 ]; do [ "$1" = -o ] && echo evil >"$2"; shift; done; }
    fetch https://example.invalid 0000 "$HOME/file"'
  [ "$status" -eq 1 ]
  [ ! -e "$HOME/file" ]
}

@test "no backup, no change" {
  seed
  before=$(cat "$HOME/.zshrc")
  mkdir -p "$HOME/.local/state/noctra"
  : >"$HOME/.local/state/noctra/backups" # a file where the directory belongs
  run noctra install --config-only
  [ "$status" -eq 1 ]
  [ "$before" = "$(cat "$HOME/.zshrc")" ]
}

@test "a failing copy never truncates the user file" {
  seed
  before=$(cat "$HOME/.zshrc")
  mkdir "$HOME/stub"
  printf '#!/bin/sh\necho "disk full" >&2\nexit 1\n' >"$HOME/stub/cat" && chmod +x "$HOME/stub/cat"
  # shellcheck disable=SC2016
  run bash -c 'NOCTRA_HOME=$ROOT; for l in env i18n ui backup block; do . "$ROOT/lib/$l.sh"; done; i18n_load en
    PATH=$HOME/stub:$PATH; block_set "$HOME/.zshrc" new || exit 7'
  [ "$status" -eq 7 ]
  [ "$before" = "$(cat "$HOME/.zshrc")" ]
}

@test "lines git adds inside the block survive update and uninstall" {
  seed
  noctra install --config-only
  git config --global --add include.path "$HOME/work.inc"
  noctra install --config-only
  git config --global --get-all include.path | grep -qx "$HOME/work.inc"
  noctra uninstall
  [ "$(git config --global --get-all include.path)" = "$HOME/work.inc" ]
}

@test "uninstall finds files after the environment changed" {
  mkdir "$HOME/z"
  ZDOTDIR=$HOME/z noctra install --config-only
  : >"$HOME/.tmux.conf"
  noctra uninstall
  [ ! -e "$HOME/z/.zshrc" ]
  [ ! -e "$HOME/.config/tmux/tmux.conf" ]
}

@test "restore handles files outside the home directory" {
  export XDG_CONFIG_HOME=$BATS_TEST_TMPDIR/outside
  mkdir -p "$XDG_CONFIG_HOME/kitty"
  printf 'font_size 9\n' >"$XDG_CONFIG_HOME/kitty/kitty.conf"
  noctra install --config-only
  noctra restore "$(ls "$HOME/.local/state/noctra/backups")"
  [ "$(cat "$XDG_CONFIG_HOME/kitty/kitty.conf")" = 'font_size 9' ]
}

@test "stack lists may contain blanks" {
  noctra install --config-only --stacks 'node, go'
  noctra stack | grep -qx '\* node'
  noctra stack | grep -qx '\* go'
}

@test "git works without delta" {
  noctra install --config-only
  git init -q r && cd r
  git -c user.name=a -c user.email=a@b commit -q --allow-empty -m first
  PATH=/usr/bin:/bin run git -p log --oneline
  [ "$status" -eq 0 ]
}

@test "doctor names what is missing and shortens paths" {
  noctra install --config-only
  mkdir "$HOME/bin"
  for tool in bash dirname basename readlink cat tr sed grep locale id uname awk cut head env git; do
    command -v "$tool" >/dev/null || continue
    ln -s "$(command -v "$tool")" "$HOME/bin/$tool"
  done
  PATH=$HOME/bin run "$HOME/bin/bash" "$ROOT/bin/noctra" doctor
  [ "$status" -eq 1 ]
  [[ $output == *"✗ lazygit"* && $output == *"✓ git"* && $output == *"~/.zshrc"* && $output == *"✗ btop"* ]]
  # There is no build of btop for macOS, so it is only a hint there.
  rm "$HOME/bin/uname"
  printf '#!/bin/sh\n[ "$1" = -r ] && echo 27.0.0 || echo Darwin\n' >"$HOME/bin/uname"
  chmod +x "$HOME/bin/uname"
  PATH=$HOME/bin run "$HOME/bin/bash" "$ROOT/bin/noctra" doctor
  [[ $output != *"✗ btop"* && $output == *"brew install btop"* && $output == *"✗ lazygit"* ]]
}

@test "doctor: options that need a terminal are no message, real messages are" {
  command -v zsh >/dev/null || skip "zsh missing"
  noctra install --config-only --lang en
  # Like the start script of fzf, and a session without any terminal like a service.
  echo 'eval "setopt zle"' >>"$HOME/.zshrc"
  # A question, something for the terminal itself, and a tmux that starts on its own.
  printf '%s\n' 'read answer' 'read answer </dev/tty' 'stty -ixon' "printf '\\e[5 q' >/dev/tty" '[[ -n $TMUX ]] || { echo tmux; }' >>"$HOME/.zshrc"
  run python3 -c 'import os, subprocess, sys; os.setsid() if os.getpid() != os.getsid(0) else 0; sys.exit(subprocess.run(sys.argv[1:], stdin=subprocess.DEVNULL).returncode)' "$ROOT/bin/noctra" doctor
  [[ $output == *'✓ Zsh starts'* ]]
  echo 'echo trouble' >>"$HOME/.zshrc"
  run noctra doctor
  [[ $output == *'✗ Zsh starts'* ]]
}

@test "doctor names another shell in tmux, but it is no error" {
  command -v tmux >/dev/null || skip "tmux missing"
  noctra install --config-only --lang en
  tmux -f /dev/null new-session -d 'sleep 60' 3>&-
  tmux set -g default-shell /bin/sh
  run noctra doctor
  bad=$(grep -c '✗' <<<"$output") || true
  [[ $output == *'tmux starts sh instead of Zsh'*'set -g default-shell '*zsh* ]]
  # A command of its own wins over the shell.
  tmux set -g default-command zsh
  run noctra doctor
  [[ $output != *'tmux starts'* ]]
  tmux set -g default-command ''
  tmux set -g default-shell "$(command -v zsh)"
  run noctra doctor
  tmux kill-server
  [[ $output != *'tmux starts'* ]]
  [ "$(grep -c '✗' <<<"$output")" = "$bad" ]
}

@test "every command explains itself, and menu is a word for the menu" {
  for command in $(. "$ROOT/lib/env.sh"; echo $NOCTRA_COMMANDS); do
    run noctra "$command" --help
    [ "$status" -eq 0 ] || { echo "$command: $output"; return 1; }
    [ -n "$output" ]
  done
  run noctra menu </dev/null
  [[ $output != *menu* ]]
}

@test "on macOS nothing asks for a build of btop that does not exist" {
  python3 - "$ROOT/config/mise/core.toml" <<'P'
import sys
try: import tomllib
except ImportError: sys.exit(0)
assert tomllib.load(open(sys.argv[1], "rb"))["tools"]["btop"]["os"] == ["linux"]
P
}

@test "the menu shows a name and a version for every tool of every stack" {
  for file in "$ROOT"/config/mise/stacks/*.toml; do
    run noctra _tools "$(basename "$file" .toml)"
    [[ $output =~ ^[a-z0-9]+\ [0-9][0-9.+]*(\ ·\ [a-z0-9]+\ [0-9][0-9.+]*)*$ ]] || { echo "$file: $output"; return 1; }
  done
}

@test "downloads outside of mise have a checksum for every system" {
  [ "$(grep -c 'url = ' "$ROOT/config/mise/stacks/php.toml")" -eq 5 ]
  ! grep -h 'url = ' "$ROOT"/config/mise/stacks/*.toml | grep -vE 'checksum = "sha256:[0-9a-f]{64}"'
}
