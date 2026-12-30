#!/usr/bin/env bats
load helper

# A stand-in for Windows: drive C is a folder, and powershell.exe answers and keeps its script.
windows() {
  export WSL_DISTRO_NAME="Ubuntu 24.04" C="$HOME/win c" CALLS=$HOME/calls
  DATA="$C/Users/Jörg/AppData/Local" WT="$C/Users/Jörg/AppData/Local/Microsoft/Windows Terminal/Fragments/Noctra-WSL"
  mkdir -p "$HOME/fake" "$DATA"
  cat >"$HOME/fake/wslpath" <<'X'
#!/bin/sh
printf '%s\n' "$2" | sed "s|^C:|$C|" | tr '\\' /
X
  cat >"$HOME/fake/powershell.exe" <<'X'
#!/bin/sh
for script; do :; done
printf '%s\n' "$script" >>"$CALLS"
case $script in
  *'"'*) exit 9 ;;
  *HKCU*) ;;
  *LocalApplicationData*) printf 'C:\\Users\\J\303\266rg\\AppData\\Local\r\n' ;;
esac
X
  chmod +x "$HOME"/fake/*
  PATH=$HOME/fake:$PATH
}

install_config() { noctra install --config-only --yes --lang en --theme "${1:-night}"; }

@test "the profile for Windows Terminal follows the theme and leaves with Noctra" {
  windows
  run install_config
  [[ $output == *'Noctra (Ubuntu 24.04)'* ]]
  file="$WT/Ubuntu_24.04.json"
  python3 - "$file" <<'X'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
profile, scheme = data["profiles"][0], data["schemes"][0]
assert profile["commandline"] == '%SystemRoot%\\System32\\wsl.exe -d "Ubuntu 24.04" --cd ~', profile
assert profile["colorScheme"] == scheme["name"]
assert len(scheme) == 21 and all(value.startswith("#") for key, value in scheme.items() if key != "name"), scheme
X
  before=$(cat "$file")
  noctra theme dawn
  [ "$before" != "$(cat "$file")" ]
  # Windows is asked for its folder only once.
  [ "$(wc -l <"$CALLS")" -eq 1 ]
  WT_SESSION=1 TERM_PROGRAM='' KITTY_WINDOW_ID='' ALACRITTY_WINDOW_ID='' TMUX='' run noctra doctor
  [[ $output == *"✓"*"Windows Terminal"* ]]
  noctra uninstall
  [ ! -e "$WT" ] && [ -d "$DATA/Microsoft/Windows Terminal/Fragments" ]
}

@test "without access to Windows the rest is set up" {
  windows
  printf '#!/bin/sh\nexit 1\n' >"$HOME/fake/powershell.exe"
  install_config
  [ -s "$HOME/.cache/noctra/theme/kitty.conf" ] && [ ! -e "$DATA/Microsoft" ]
}

@test "a theme reaches the other tools even if the profile cannot be written" {
  windows
  install_config
  rm -r "$WT"
  touch "$WT"
  rm "$HOME/.cache/noctra/theme/starship.toml"
  noctra theme dawn
  [ -s "$HOME/.cache/noctra/theme/starship.toml" ]
}

@test "outside of WSL nothing asks for Windows" {
  windows
  unset WSL_DISTRO_NAME
  install_config
  [ ! -e "$CALLS" ] && [ ! -e "$HOME/.cache/noctra/theme/colours" ]
}

@test "the font is copied and registered for the user" {
  windows
  fonts=$HOME/.local/share/fonts/noctra
  [ "$(uname -s)" != Darwin ] || fonts=$HOME/Library/Fonts/noctra
  mkdir -p "$fonts"
  for style in Regular Bold Italic BoldItalic; do echo $style >"$fonts/JetBrainsMonoNerdFont-$style.ttf"; done
  # shellcheck disable=SC2016
  for i in 1 2; do bash -euc 'NOCTRA_HOME=$1; for l in env i18n ui theme terminals wsl tools; do . "$1/lib/$l.sh"; done; i18n_load; wsl_font' - "$ROOT"; done
  [ "$(ls "$DATA/Microsoft/Windows/Fonts" | wc -l)" -eq 4 ]
  grep -q "Set-ItemProperty" "$CALLS"
}

@test "zsh gives a new tab the current colours, but not inside of tmux" {
  command -v zsh >/dev/null || skip "zsh missing"
  windows
  install_config
  tab() { WT_SESSION=1 TMUX=$1 TERM=xterm-256color python3 -c 'import pty, sys; pty.spawn(["zsh", "-dic", "exit"])' </dev/null; }
  [[ $(tab '') == *$'\e]11;#'* ]]
  [[ $(tab x) != *$'\e]11;#'* ]]
  # Programs that read the output of zsh must not get them.
  [[ $(WT_SESSION=1 TMUX='' TERM=xterm-256color zsh -dic 'echo hello' 2>/dev/null) == hello ]]
}

@test "install.ps1 is safe for Windows PowerShell 5.1" {
  # Without a BOM it reads the file as ANSI. The part for bash must not contain double quotes.
  ! LC_ALL=C grep -n '[^ -~]' "$ROOT/install.ps1"
  part=$(sed -n "/^\$script = @'/,/^'@/p" "$ROOT/install.ps1" | sed '1d;$d')
  [ -n "$part" ] && [[ $part != *'"'* ]]
  bash -n <<<"$part"
}

@test "install.ps1 starts the installer in the chosen distribution" {
  command -v pwsh >/dev/null || skip "pwsh missing"
  mkdir "$HOME/fake"
  cat >"$HOME/fake/wsl.exe" <<'X'
#!/bin/bash
if [ "$1" = --list ]; then printf 'docker-desktop\r\nUbuntu\r\nDebian\r\n' | if [ -n "$OLD" ]; then iconv -t UTF-16LE; else cat; fi; exit; fi
printf '%s|' "$2" "$4" "$5" "$6" "$7" >"$HOME/call"
exit 5
X
  chmod +x "$HOME/fake/wsl.exe"
  PATH=$HOME/fake:$PATH
  run pwsh -NoProfile -File "$ROOT/install.ps1"
  [ "$status" -eq 5 ] && [ "$(cat "$HOME/call")" = 'Ubuntu|~|--exec|bash|-c|' ]
  run pwsh -NoProfile -File "$ROOT/install.ps1" -Distribution Debian
  [[ $(cat "$HOME/call") == Debian* ]]
  rm "$HOME/call"
  OLD=1 run pwsh -NoProfile -File "$ROOT/install.ps1"
  [[ $(cat "$HOME/call") == Ubuntu* ]]
  run pwsh -NoProfile -File "$ROOT/install.ps1" -Distribution Arch
  [ "$status" -eq 1 ]
}
