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
  [[ $output == *"✗ lazygit"* && $output == *"✓ git"* && $output == *"~/.zshrc"* ]]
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
