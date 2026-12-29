#!/usr/bin/env bats
load helper

install_config() { noctra install --config-only --yes --lang en --theme "${1:-night}"; }

# Empty folders are enough to count as installed.
everything_there() {
  CONF=$HOME/.config THEME=$HOME/.cache/noctra/theme ITERM="$HOME/Library/Application Support/iTerm2"
  mkdir -p "$CONF/ghostty" "$CONF/alacritty" "$CONF/wezterm" "$ITERM"
}

toml() { python3 -c 'import sys
try: import tomllib
except ImportError: sys.exit(0)
print(tomllib.load(open(sys.argv[1], "rb")))' "$1"; }

@test "nothing is written for terminals that are not there" {
  hash ghostty alacritty wezterm 2>/dev/null && skip "installed here"
  install_config
  [ ! -e "$HOME/.config/ghostty" ] && [ ! -e "$HOME/.config/alacritty" ] && [ ! -e "$HOME/.config/wezterm" ] && [ ! -e "$HOME/Library" ]
}

@test "all terminals are set up, follow the theme and leave no trace" {
  everything_there
  echo 'font-size = 20' >"$CONF/ghostty/config"
  echo '[window]' >"$CONF/alacritty/alacritty.toml"
  before=$(snapshot)
  install_config night
  install_config night
  [ "$(tail -n 1 "$CONF/ghostty/config")" = 'font-size = 20' ]
  grep -qF "theme = $THEME/ghostty.conf" "$CONF/ghostty/config"
  toml "$CONF/alacritty/alacritty.toml" && toml "$THEME/alacritty.toml"
  grep -qF "$THEME/wezterm.lua" "$CONF/wezterm/wezterm.lua"
  night=$(cat "$THEME/ghostty.conf" "$THEME/alacritty.toml" "$THEME/wezterm.lua" "$ITERM/DynamicProfiles/noctra.json" | cksum)
  noctra theme dawn
  [ "$night" != "$(cat "$THEME/ghostty.conf" "$THEME/alacritty.toml" "$THEME/wezterm.lua" "$ITERM/DynamicProfiles/noctra.json" | cksum)" ]
  noctra uninstall
  [ "$(snapshot)" = "$before" ]
}

@test "own settings that exclude an import are left alone" {
  everything_there
  printf '[general]\nlive_config_reload = true\n' >"$CONF/alacritty/alacritty.toml"
  echo 'return {}' >"$CONF/wezterm/wezterm.lua"
  before=$(snapshot)
  run install_config
  [ "$status" -eq 0 ]
  [[ $output == *'list import in'* && $output == *'pcall(dofile, '* ]]
  cksum "$CONF/alacritty/alacritty.toml" "$CONF/wezterm/wezterm.lua" | while read -r sum size file; do
    grep -qF "$sum $size $file" <<<"$before"
  done
}

@test "the iTerm2 profile is complete for every theme" {
  everything_there
  for theme in "$ROOT"/themes/*.sh; do
    install_config "$(basename "$theme" .sh)"
    python3 - "$ITERM/DynamicProfiles/noctra.json" <<'EOF'
import json, sys
profile, = json.load(open(sys.argv[1]))["Profiles"]
colors = [v for k, v in profile.items() if k.endswith(" Color")]
assert len(colors) == 24 and profile["Name"] == "Noctra" and profile["Guid"]
assert all(0 <= c[part + " Component"] <= 1 for c in colors for part in ("Red", "Green", "Blue"))
assert all(key["Text"] == "[5790;90~" for key in profile["Keyboard Map"].values())
EOF
  done
  [ "$(ls -A "$ITERM/DynamicProfiles")" = noctra.json ]
}

@test "doctor names the terminal and finds a missing theme" {
  everything_there
  unset TMUX KITTY_WINDOW_ID
  install_config
  TERM_PROGRAM=ghostty run noctra doctor
  [[ $output == *"✓ Terminal Ghostty"* ]]
  # Whether it is the default is a check of its own, see desktop.bats.
  TERM_PROGRAM=iTerm.app run noctra doctor
  [[ $output == *"✓ Terminal iTerm2"* ]]
  rm "$ITERM/DynamicProfiles/noctra.json"
  TERM_PROGRAM=iTerm.app run noctra doctor
  [[ $output == *"✗ Terminal iTerm2"* ]]
}

@test "a match early in a long Alacritty configuration is found" {
  { echo '[general]'; for _ in $(seq 20000); do echo '# a comment that fills the pipe'; done; } >"$HOME/long.toml"
  # shellcheck disable=SC2016
  bash -euo pipefail -c 'NOCTRA_HOME=$1; . "$1/lib/env.sh"; for l in "$1"/lib/*.sh; do case $l in */env.sh) ;; *) . "$l" ;; esac; done
    _alacritty_taken "$2"' - "$ROOT" "$HOME/long.toml"
}

@test "an Alacritty configuration never becomes invalid or ignored" {
  everything_there
  file=$CONF/alacritty/alacritty.toml
  echo 'window: {}' >"$CONF/alacritty/alacritty.yml"
  run install_config
  [[ $output == *'alacritty migrate'* ]] && [ ! -e "$file" ]
  rm "$CONF/alacritty/alacritty.yml"
  for own in '["general"]' "[ 'general' ]" 'general.live_config_reload = true' 'import = ["~/mine.toml"]'; do
    printf '%s\n' "$own" >"$file"
    install_config
    [ "$(cat "$file")" = "$own" ]
  done
  echo '[window]' >"$file"
  install_config
  printf '[general]\nlive_config_reload = true\n' >>"$file"
  install_config
  toml "$file"
  ! grep -q noctra "$file"
}

@test "fonts and links of the user stay" {
  everything_there
  echo 'font-family = Fira Code' >"$CONF/ghostty/config"
  ln -s "$HOME/dotfiles/wezterm.lua" "$CONF/wezterm/wezterm.lua"
  mkdir "$HOME/dotfiles"
  install_config
  ! grep -q font-family "$THEME/ghostty.conf"
  [ ! -e "$HOME/dotfiles/wezterm.lua" ]
  noctra uninstall
  [ -L "$CONF/wezterm/wezterm.lua" ]
}

@test "odd characters in the home folder are escaped" {
  HOME="$HOME/a\"b\\t c"
  mkdir -p "$HOME"
  everything_there
  install_config
  toml "$CONF/alacritty/alacritty.toml" | grep -qF 'a"b' || ! python3 -c 'import tomllib'
  grep -qF 'a\"b\\t c' "$CONF/wezterm/wezterm.lua"
}

@test "doctor makes no claim about terminals without a theme" {
  unset TMUX KITTY_WINDOW_ID
  TERM_PROGRAM=vscode run noctra doctor
  [[ $output == *"Terminal: VS Code"* && $output != *"VS Code uses"* ]]
}
