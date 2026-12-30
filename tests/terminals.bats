#!/usr/bin/env bats
load helper

install_config() { noctra install --config-only --yes --lang en --theme "${1:-night}"; }

# Empty folders are enough to count as installed.
everything_there() {
  CONF=$HOME/.config THEME=$HOME/.cache/noctra/theme ITERM="$HOME/Library/Application Support/iTerm2"
  mkdir -p "$CONF/ghostty" "$CONF/alacritty" "$CONF/wezterm" "$CONF/foot" "$ITERM"
}

toml() { python3 -c 'import sys
try: import tomllib
except ImportError: sys.exit(0)
print(tomllib.load(open(sys.argv[1], "rb")))' "$1"; }

@test "nothing is written for terminals that are not there" {
  for tool in ghostty alacritty wezterm foot konsole terminator cosmic-term; do ! command -v "$tool" >/dev/null || skip "$tool is installed here"; done
  for app in iTerm Ghostty WezTerm Alacritty; do [ ! -d "/Applications/$app.app" ] || skip "$app is installed here"; done
  install_config
  [ ! -e "$HOME/.config/ghostty" ] && [ ! -e "$HOME/.config/alacritty" ] && [ ! -e "$HOME/.config/wezterm" ] && [ ! -e "$HOME/Library" ]
  for dir in foot terminator cosmic; do [ ! -e "$HOME/.config/$dir" ]; done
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
  # An empty folder would count as an installed iTerm2.
  [ ! -e "$ITERM" ]
}

@test "open Ghostty tabs follow the theme, colours of the user stay" {
  command -v zsh >/dev/null || skip "zsh missing"
  everything_there
  install_config night
  tab() { env WT_SESSION= TERM_PROGRAM=ghostty TERM=xterm-ghostty "$1" python3 -c 'import pty, sys; pty.spawn(sys.argv[1:])' "${@:2}" </dev/null; }
  painted() { [[ $(tab "$1" zsh -dic exit) == *$'\e]11;#'* ]]; }
  [[ $(tab A= zsh -dic exit) == *$'\e]11;#0f111a'* ]]
  # Nothing for tmux, other terminals that inherit the name, and pipes.
  for other in TMUX=x TERM=xterm-kitty TERM=xterm-256color ZELLIJ=0; do ! painted "$other" || { echo "$other"; return 1; }; done
  [[ $(tab A= "$ROOT/bin/noctra" theme dawn) == *$'\e]11;#'* ]]
  [[ $(TERM_PROGRAM=ghostty TERM=xterm-ghostty noctra theme dawn) != *$'\e]11;#'* ]]
  # Own colours count at once, in every file that Ghostty reads.
  mac="$HOME/Library/Application Support/com.mitchellh.ghostty"
  mkdir -p "$mac"
  for file in "$CONF/ghostty/config" "$mac/config"; do
    for line in '  background = #123456' 'config-file = colours' 'theme=mine'; do
      cp "$file" "$HOME/kept" 2>/dev/null || : >"$HOME/kept"
      printf %s "$line" >>"$file"
      ! painted A= || { echo "$file $line"; return 1; }
      [[ $(tab A= "$ROOT/bin/noctra" theme night) != *$'\e]11;#'* ]]
      cp "$HOME/kept" "$file"
      painted A=
    done
  done
}

@test "iTerm2 starts zsh even if the profile of the user has another shell" {
  everything_there
  install_config
  python3 - "$ITERM/DynamicProfiles/noctra.json" <<'P'
import json, sys
profile = json.load(open(sys.argv[1]))["Profiles"][0]
assert (profile["Custom Command"], profile["Command"]) == ("Custom Shell", "/bin/zsh"), profile
assert profile["Initial Text"] == "", profile
P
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
  # A profile of an older version still starts what the user has set for others.
  sed -i.bak '/Initial Text/d' "$ITERM/DynamicProfiles/noctra.json"
  TERM_PROGRAM=iTerm.app run noctra doctor
  [[ $output == *"✗ Terminal iTerm2"* && $output == *"noctra install --config-only"* ]]
  install_config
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

# Programs that are only there. The settings service of Xfce is a folder with one file for each key.
linux_desktop() {
  [ "$(uname -s)" = Linux ] || skip "Linux only"
  FAKE=$HOME/fake XF=$HOME/xf CONF=$HOME/.config KONSOLE=$HOME/.local/share/konsole
  mkdir -p "$FAKE" "$XF" "$CONF"
  for tool in konsole terminator cosmic-term; do printf '#!/bin/sh\n' >"$FAKE/$tool"; done
  printf '#!/bin/sh\necho "xfce4-terminal 1.2.0 (Xfce 4.20)"\n' >"$FAKE/xfce4-terminal"
  cat >"$FAKE/xfconf-query" <<EOF
#!/bin/bash
[ -z "\$NO_SESSION" ] || exit 1
[ "\$1" != -l ] || exit 0
while [ \$# -gt 0 ]; do case \$1 in -p) key=\$2; shift 2 ;; -s) value=\$2 set=1; shift 2 ;; -c | -t) shift 2 ;; -r) del=1; shift ;; *) shift ;; esac; done
if [ -n "\$del" ]; then rm -f "$XF\$key"; elif [ -n "\$set" ]; then printf '%s\n' "\$value" >"$XF\$key"; else cat "$XF\$key"; fi
EOF
  chmod +x "$FAKE"/*
  export PATH=$FAKE:$PATH NOCTRA_SETTINGS_TEST=1
}

activate() {
  bash -euo pipefail -c 'NOCTRA_HOME=$1; . "$1/lib/env.sh"; for l in "$1"/lib/*.sh; do [ "$l" = "$1/lib/env.sh" ] || . "$l"; done
    i18n_load; terminal_activate "$2"; terminal_active "$2"' - "$ROOT" "$1"
}

linux_state() {
  (cd "$HOME" && find .config/konsolerc .config/terminator .config/cosmic .local/share/konsole xf -type f 2>/dev/null | sort | while read -r file; do echo "$file"; cat "$file"; done)
}

@test "Linux desktops: the default changes only on request and everything comes back" {
  linux_desktop
  mkdir -p "$CONF/terminator" "$CONF/cosmic/com.system76.CosmicTerm/v1"
  printf '[Desktop Entry]\nDefaultProfile=Mine.profile\n\n[MainWindow]\nState=x\n' >"$CONF/konsolerc"
  printf '[global_config]\n[profiles]\n  [[default]]\n    font = Mono 9\n[layouts]\n' >"$CONF/terminator/config"
  printf '"Mine"' >"$CONF/cosmic/com.system76.CosmicTerm/v1/syntax_theme_dark"
  echo '#123456' >"$XF/color-background"
  before=$(linux_state)
  run install_config
  [ "$status" -eq 0 ] && [[ $output == *Terminator* ]]
  grep -q 'DefaultProfile=Mine.profile' "$CONF/konsolerc" && grep -q '"Mine"' "$CONF/cosmic/com.system76.CosmicTerm/v1/syntax_theme_dark"
  [ "$(cat "$XF/color-background")" = '#123456' ]
  for name in Konsole "Xfce Terminal" "COSMIC Terminal"; do
    activate "$name"
    # A second time must not forget what was there before.
    activate "$name"
  done
  dark=$(cat "$XF/color-background")
  # A font chosen by the user stays when the theme changes.
  echo 'Mono 20' >"$XF/font-name"
  sed -i.bak 's/^Font=.*/Font=Mine/' "$KONSOLE/Noctra.profile" && rm "$KONSOLE/Noctra.profile.bak"
  noctra theme dawn
  [ "$(cat "$XF/color-background")" != "$dark" ] && [ "$(cat "$XF/font-name")" = 'Mono 20' ]
  grep -q '^Font=Mine' "$KONSOLE/Noctra.profile"
  [ "$(grep -c '\[\[Noctra\]\]' "$CONF/terminator/config")" = 1 ] && [ "$(grep -c 'background_color' "$CONF/terminator/config")" = 1 ]
  grep -q 'font = Mono 9' "$CONF/terminator/config"
  noctra uninstall --yes
  [ "$(cat "$XF/font-name")" = 'Mono 20' ] && rm "$XF/font-name"
  diff <(echo "$before") <(linux_state)
}

@test "Linux desktops: without own settings nothing is left" {
  linux_desktop
  install_config
  grep -q 'profile = Noctra' "$CONF/terminator/config"
  for name in Konsole "Xfce Terminal" "COSMIC Terminal"; do activate "$name"; done
  KONSOLE_VERSION=261200 run noctra doctor
  [[ $output == *Konsole* ]]
  noctra uninstall --yes
  [ -z "$(linux_state)" ]
}

@test "Terminator: every valid way to write the file stays valid" {
  linux_desktop
  file=$CONF/terminator/config
  mkdir -p "$CONF/terminator"
  for head in '[profiles]' '  [profiles]' '[ profiles ]' '["profiles"]' "['profiles'] # mine"; do
    printf '%s\n  [[ "default" ]]\n    font = Mono 9\n[layouts]\n  [[Noctra]]\n    [[[child0]]]\n      type = Window\n\n\n' "$head" >"$file"
    cp "$file" "$HOME/before"
    install_config
    noctra theme dawn
    [ "$(grep -c 'profiles' "$file")" = 1 ] && [ "$(grep -c '^  \[\[Noctra\]\]' "$file")" = 2 ]
    ls "$HOME/.local/state/noctra/backups"/*/.config/terminator/config || find "$HOME/.local/state/noctra" | grep terminator
    noctra uninstall --yes
    cmp "$file" "$HOME/before"
  done
}

@test "Linux desktops: what the user changed after the switch stays, the rest comes back" {
  linux_desktop
  cosmic=$CONF/cosmic/com.system76.CosmicTerm/v1
  mkdir -p "$cosmic"
  printf '"Old"' >"$cosmic/font_name"
  echo 'Old 9' >"$XF/font-name"
  install_config
  for round in 1 2; do
    activate "Xfce Terminal"
    activate "COSMIC Terminal"
    echo '#1;#2' >"$XF/color-palette"
    printf '"Mine"' >"$cosmic/syntax_theme_dark"
  done
  # Without a session the old values are kept for later.
  NO_SESSION=1 run noctra uninstall --yes
  [ "$status" -eq 0 ] && [[ $output == *"Xfce Terminal"* ]]
  noctra uninstall --yes
  [ "$(cat "$XF/font-name")" = 'Old 9' ] && [ "$(cat "$XF/color-palette")" = '#1;#2' ] && [ ! -e "$XF/color-background" ]
  [ "$(cat "$cosmic/font_name")" = '"Old"' ] && [ "$(cat "$cosmic/syntax_theme_dark")" = '"Mine"' ]
}

@test "COSMIC Terminal keeps schemes of the user" {
  linux_desktop
  file=$CONF/cosmic/com.system76.CosmicTerm/v1/color_schemes_dark
  mkdir -p "$(dirname "$file")"
  printf '{\n    1: (name: "Mine"),\n}\n' >"$file"
  run install_config
  [[ $output == *cosmic.ron* ]] && [ -s "$HOME/.cache/noctra/theme/cosmic.ron" ]
  noctra uninstall --yes
  grep -q '"Mine"' "$file"
}

@test "Foot starts with the file of every theme" {
  everything_there
  for theme in night dawn; do
    install_config "$theme"
    grep -qF "include=$THEME/foot.ini" "$CONF/foot/foot.ini"
    grep -q '^background=[0-9a-f]\{6\}$' "$THEME/foot.ini"
    ! command -v foot >/dev/null || foot --check-config -c "$CONF/foot/foot.ini"
  done
  noctra uninstall --yes
  [ ! -e "$CONF/foot/foot.ini" ]
  for line in 'spawn-terminal=Control+Shift+i:0' 'spawn-terminal=Shift+Control+I:0' 'clipboard-paste=Control+Shift+Insert:1' '#x=Control+Shift+i:1'; do
    mkdir -p "$CONF/foot"
    printf '[key-bindings]\n%s\n' "${line%:*}" >"$CONF/foot/foot.ini"
    install_config
    [ "$(grep -c 5790 "$THEME/foot.ini")" = "${line##*:}" ]
    ! command -v foot >/dev/null || foot --check-config -c "$CONF/foot/foot.ini"
  done
}
