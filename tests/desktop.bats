#!/usr/bin/env bats
load helper

# Stand-in for the settings service: one file per schema and key.
gnome() {
  export NOCTRA_SETTINGS_TEST=1 STORE=$HOME/store
  mkdir -p "$HOME/fake" "$STORE"
  cat >"$HOME/fake/gsettings" <<'X'
#!/usr/bin/env python3
import os, pathlib, sys
store, (action, *rest) = pathlib.Path(os.environ["STORE"]), sys.argv[1:]
name = lambda *parts: store / "|".join(parts).replace("/", "_")
default = {("org.gnome.Ptyxis", "profile-uuids"): os.environ.get("PTYXIS_LIST", "['first', 'mine']"), ("org.gnome.Ptyxis", "default-profile-uuid"): os.environ.get("PTYXIS_DEFAULT", "'mine'"),
           ("org.gnome.Terminal.ProfilesList", "list"): "['b1dcc9dd']", ("org.gnome.Terminal.ProfilesList", "default"): "'b1dcc9dd'"}
if action == "get":
    file = name(*rest)
    print(file.read_text() if file.exists() else default.get(tuple(rest), "''"))
elif action == "set" and "READONLY" not in os.environ:
    value = rest[2]
    name(*rest[:2]).write_text(value if value[:1] in "['" or value in ("true", "false") else repr(value))
elif action == "reset":
    name(*rest).unlink(missing_ok=True)
elif action == "reset-recursively":
    for file in store.glob(name(rest[0]).name + "|*"):
        file.unlink()
X
  chmod +x "$HOME/fake/gsettings"
  PATH=$HOME/fake:$PATH
}

# Runs functions of Noctra on the system given in SYSTEM.
lib() {
  # shellcheck disable=SC2016
  bash -euo pipefail -c 'NOCTRA_HOME=$1; . "$1/lib/env.sh"; for l in "$1"/lib/*.sh; do case $l in */env.sh) ;; *) . "$l" ;; esac; done
    OS=${SYSTEM:-$OS}; ITERM_DIR=$HOME/iterm; ITERM_FILE=$ITERM_DIR/DynamicProfiles/noctra.json; i18n_load en; eval "$2"' - "$ROOT" "$1"
}

linux() { [ "$(uname -s)" = Linux ] || skip "Linux only"; }
install_config() { noctra install --config-only --yes --lang en --theme "${1:-night}"; }

@test "GNOME Terminal and Ptyxis get a profile of their own that follows the theme" {
  linux
  gnome
  run install_config
  [[ $output == *'Ptyxis: new tabs still use'* && $output == *'GNOME Terminal: new tabs still use'* ]]
  [[ $(gsettings get org.gnome.Ptyxis profile-uuids) == "['first', 'mine', '6e6f"* ]]
  [[ $(gsettings get org.gnome.Terminal.ProfilesList list) == "['b1dcc9dd', '6e6f"* ]]
  [ "$(gsettings get org.gnome.Ptyxis default-profile-uuid)" = "'mine'" ]
  # Ptyxis must know every theme before the first change to it.
  [ "$(ls "$HOME"/.local/share/org.gnome.Ptyxis/palettes/*.palette | wc -l)" -eq "$(ls "$ROOT"/themes/*.sh | wc -l)" ]
  grep -q '^Color15=#' "$HOME/.local/share/org.gnome.Ptyxis/palettes/noctra-night.palette"
  grep -qx "'noctra-night'" "$STORE"/*Ptyxis.Profile*palette
  grep -qE "^\['#[0-9a-f]{6}'(, '#[0-9a-f]{6}'){15}\]$" "$STORE"/*Legacy.Profile*palette
  # What the user changes in the profile stays, apart from the colours.
  echo "'Hack 16'" >"$(ls "$STORE"/*Legacy.Profile*'|font')"
  noctra theme dawn
  grep -qx "'noctra-dawn'" "$STORE"/*Ptyxis.Profile*palette
  grep -q 'Hack 16' "$STORE"/*Legacy.Profile*'|font'
  [ "$(gsettings get org.gnome.Ptyxis profile-uuids | grep -o 6e6f | wc -l)" -eq 1 ]
}

@test "uninstall leaves the settings of GNOME as they were, also if Noctra was the default" {
  linux
  gnome
  install_config
  gsettings set org.gnome.Ptyxis default-profile-uuid 6e6f637472614a0080007465726d696e
  noctra uninstall
  [ "$(gsettings get org.gnome.Ptyxis profile-uuids)" = "['first', 'mine']" ]
  [ "$(gsettings get org.gnome.Ptyxis default-profile-uuid)" = "'mine'" ]
  [ "$(gsettings get org.gnome.Terminal.ProfilesList list)" = "['b1dcc9dd']" ]
  ! ls "$STORE" | grep -i profile: 
  ! ls "$HOME"/.local/share/org.gnome.Ptyxis/palettes/noctra-* 2>/dev/null
}

@test "without a session at the screen the rest is set up" {
  linux
  gnome
  READONLY=1 run install_config
  [ "$status" -eq 0 ]
  [[ $output == *'could not be created'* ]]
  [ -s "$HOME/.cache/noctra/theme/starship.toml" ]
}

@test "doctor --fix makes Noctra the default with its font, and uninstall takes both back" {
  linux
  gnome
  export PTYXIS_VERSION=50 STORE
  unset TMUX KITTY_WINDOW_ID TERM_PROGRAM
  install_config
  mkdir -p "$HOME/.local/share/fonts/noctra" && touch "$HOME/.local/share/fonts/noctra/.version"
  gsettings set org.gnome.Ptyxis use-system-font true
  gsettings set org.gnome.Ptyxis font-name 'Mine 9'
  run noctra doctor
  [ "$status" -eq 1 ] && [[ $output == *'→ noctra doctor --fix'* ]]
  # An update must not switch anything on its own.
  [ "$(gsettings get org.gnome.Ptyxis default-profile-uuid)" = "'mine'" ]
  # Only this part: the complete repair would install tools and change the login shell of the computer.
  lib 'terminal_activate Ptyxis; DOCTOR_TERMINAL=Ptyxis; doctor_fix'
  [[ $(gsettings get org.gnome.Ptyxis default-profile-uuid) == *6e6f6374* ]]
  [ "$(gsettings get org.gnome.Ptyxis font-name)" = "'JetBrainsMono Nerd Font 12'" ]
  # A second run must not take the new font for the one of the user.
  gsettings set org.gnome.Ptyxis use-system-font true
  lib 'terminal_activate Ptyxis'
  run noctra doctor
  [[ $output == *'✓ Ptyxis opens new tabs with Noctra'* ]]
  noctra uninstall
  [ "$(gsettings get org.gnome.Ptyxis default-profile-uuid)" = "'mine'" ]
  [ "$(gsettings get org.gnome.Ptyxis font-name)" = "'Mine 9'" ]
  [[ $(gsettings get org.gnome.Ptyxis use-system-font) == *true* ]]
}

@test "a terminal that is older than the font gets a hint to start it again" {
  linux
  gnome
  printf '#!/bin/sh\necho "500 ptyxis"\necho "9999 bash"\n' >"$HOME/fake/ps" && chmod +x "$HOME/fake/ps"
  mkdir -p "$HOME/.local/share/fonts/noctra" && touch "$HOME/.local/share/fonts/noctra/.version"
  lib '! gnome_old_fonts Ptyxis'
  gsettings set org.gnome.Ptyxis font-name 'JetBrainsMono Nerd Font 12'
  gsettings set org.gnome.Ptyxis use-system-font false
  lib 'gnome_old_fonts Ptyxis; ! gnome_old_fonts "GNOME Terminal"; ! gnome_old_fonts kitty'
  touch -t 202001010000 "$HOME/.local/share/fonts/noctra/.version"
  lib '! gnome_old_fonts Ptyxis'
}

@test "without a session, uninstall says that the profile is still there" {
  linux
  gnome
  install_config
  READONLY=1 run noctra uninstall
  [[ $output == *'Ptyxis: the profile Noctra is still there'* ]]
  ls "$HOME"/.local/share/org.gnome.Ptyxis/palettes/noctra-night.palette
}

@test "before the first start of Ptyxis, Noctra does not become the default" {
  linux
  gnome
  export PTYXIS_LIST='@as []' PTYXIS_DEFAULT="''"
  install_config
  [[ $(gsettings get org.gnome.Ptyxis profile-uuids) == "['"????????????????????????????????"', '6e6f"* ]]
  [[ $(gsettings get org.gnome.Ptyxis default-profile-uuid) != *6e6f6374* ]]
}

@test "a broken python does not stop the other colours" {
  mkdir "$HOME/bad"
  printf '#!/bin/sh\n[ "$1" = -c ]\n' >"$HOME/bad/python3"
  chmod +x "$HOME/bad/python3"
  sed 's/^PATH=.*NOCTRA_BIN.*/&\nOS=macos/' "$ROOT/lib/env.sh" >"$HOME/env.sh"
  # shellcheck disable=SC2016
  PATH=$HOME/bad:$PATH bash -euc '. "$2/env.sh"; NOCTRA_HOME=$1; for l in env i18n ui theme terminals wsl hub gnome linux apple motion backdrop gadgets rooms; do [ "$l" = env ] || . "$1/lib/$l.sh"; done
    i18n_load; OS=macos; theme_render night' - "$ROOT" "$HOME"
  [ -s "$HOME/.cache/noctra/theme/palette.lua" ]
  ! ls "$HOME"/.cache/noctra/theme/*.terminal
}

@test "another home folder never touches the settings of the real user" {
  gnome
  unset NOCTRA_SETTINGS_TEST
  install_config
  noctra uninstall
  [ -z "$(ls "$STORE")" ] && [ ! -e "$HOME/.local/share/org.gnome.Ptyxis" ]
}

@test "the profile for Terminal.app holds the colours and the font" {
  # shellcheck disable=SC2016
  bash -euc '. "$1/lib/env.sh"; OS=macos NOCTRA_HOME=$1; . "$1/lib/theme.sh"; THEME_DIR=$2; . "$1/lib/apple.sh"; . "$1/themes/night.sh"
    apple_render night "#010203" $(for i in $(seq 15); do echo "#ff0000"; done)' - "$ROOT" "$HOME"
  python3 - "$HOME/Noctra Night.terminal" <<'X'
import plistlib, sys
data = plistlib.load(open(sys.argv[1], "rb"))
assert data["name"] == "Noctra Night" and data["type"] == "Window Settings"
assert sum(key.startswith("ANSI") for key in data) == 16
black, font = plistlib.loads(data["ANSIBlackColor"]), plistlib.loads(data["Font"])
root = black["$objects"][black["$top"]["root"].data]
assert root["NSRGB"] == b"0.003922 0.007843 0.011765\0", root
assert black["$objects"][root["$class"].data]["$classname"] == "NSColor"
root = font["$objects"][1]
assert font["$objects"][root["NSName"].data] == "JetBrainsMonoNF-Regular" and font["$objects"][root["$class"].data]["$classname"] == "NSFont"
X
}

# Stand-ins for the settings of macOS. The script for Terminal.app is not run, only its result.
mac() {
  export NOCTRA_SETTINGS_TEST=1 SYSTEM=macos STORE=$HOME/store
  mkdir -p "$HOME/fake" "$STORE" "$HOME/iterm/DynamicProfiles" "$HOME/.cache/noctra/theme"
  cat >"$HOME/fake/defaults" <<'X'
#!/bin/sh
file="$STORE/$2.$3"
case $1 in
  read) cat "$file" 2>/dev/null ;;
  write) printf '%s\n' "$5" >"$file" ;;
  delete) rm "$file" ;;
esac
X
  cat >"$HOME/fake/osascript" <<'X'
#!/bin/sh
cat >/dev/null
[ -z "${DENIED:-}" ] || exit 1
echo "$2" >"$STORE/com.apple.Terminal.Default Window Settings"
case $2 in Noctra*) echo "$2" ;; *) echo "$3" ;; esac >"$STORE/com.apple.Terminal.Startup Window Settings"
X
  printf '#!/bin/sh\n[ "$1" = -r ] && echo 25.1.0 || echo Darwin\n' >"$HOME/fake/uname"
  chmod +x "$HOME/fake/"*
  PATH=$HOME/fake:$PATH
  printf '"Command": "/bin/zsh",\n"Initial Text": "",\n' >"$HOME/iterm/DynamicProfiles/noctra.json"
  touch "$HOME/.cache/noctra/theme/Noctra Night.terminal"
}

@test "iTerm2: Noctra becomes the default, and the profile of the user comes back" {
  mac
  file="$STORE/com.googlecode.iterm2.Default Bookmark Guid"
  echo mine >"$file"
  [[ $(lib 'NOCTRA_YES=1 terminal_offer') == *'iTerm2: new tabs still use'* ]]
  [ "$(cat "$file")" = mine ]
  [[ $(lib 'terminal_activate iTerm2') == *'after a restart'* ]]
  [[ $(cat "$file") == noctra-* ]]
  lib 'terminal_activate iTerm2; iterm_remove'
  [ "$(cat "$file")" = mine ]
  # Settings in a folder of the user win at every start, so it must not claim success.
  echo 1 >"$STORE/com.googlecode.iterm2.LoadPrefsFromCustomFolder"
  run lib 'terminal_activate iTerm2'
  [ "$status" -ne 0 ] && [[ $output == *'did not work'* ]]
}

@test "Terminal.app: a changed theme is loaded again after a question, or the user is told how" {
  mac
  mkdir -p "$HOME/.config/noctra/themes"
  echo 'BG=#101010' >"$HOME/.config/noctra/themes/sea.theme"
  echo '    "Noctra Sea" = {' >"$STORE/com.apple.Terminal.Window Settings"
  changed="$HOME/.cache/noctra/theme/Noctra Sea.changed"
  touch "$HOME/.cache/noctra/theme/Noctra Sea.terminal" "$changed"
  # Nobody is there to answer, so it is kept for later.
  [ -z "$(lib 'NOCTRA_YES=0 apple_stale sea' </dev/null)" ]
  [ -f "$changed" ]
  [ -z "$(lib 'NOCTRA_YES=1 apple_stale sea')" ]
  [ ! -f "$changed" ]
  touch "$changed"
  [[ $(DENIED=1 lib 'NOCTRA_YES=1 apple_stale sea') == *'Noctra Sea.terminal'* ]]
}

@test "Terminal.app: Noctra becomes the default, and both choices of the user come back" {
  mac
  export TERM_PROGRAM=Apple_Terminal
  echo Basic >"$STORE/com.apple.Terminal.Default Window Settings"
  echo Pro >"$STORE/com.apple.Terminal.Startup Window Settings"
  DENIED=1 run lib 'terminal_activate Terminal.app'
  [ "$status" -ne 0 ] && [[ $output == *'did not work'* ]]
  [[ $(lib 'terminal_activate Terminal.app') == *'now uses Noctra'* ]]
  [ "$(cat "$STORE/com.apple.Terminal.Default Window Settings")" = 'Noctra Night' ]
  lib 'terminal_activate Terminal.app; apple_remove'
  [ "$(cat "$STORE/com.apple.Terminal.Default Window Settings")" = Basic ]
  [ "$(cat "$STORE/com.apple.Terminal.Startup Window Settings")" = Pro ]
}
