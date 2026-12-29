#!/usr/bin/env bats
load helper

# Stand-in for the settings service: one file per schema and key.
gnome() {
  export NOCTRA_GSETTINGS_TEST=1 STORE=$HOME/store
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
    name(*rest[:2]).write_text(value if value[:1] in "['" else repr(value))
elif action == "reset":
    name(*rest).unlink(missing_ok=True)
elif action == "reset-recursively":
    for file in store.glob(name(rest[0]).name + "|*"):
        file.unlink()
X
  chmod +x "$HOME/fake/gsettings"
  PATH=$HOME/fake:$PATH
}

linux() { [ "$(uname -s)" = Linux ] || skip "Linux only"; }
install_config() { noctra install --config-only --yes --lang en --theme "${1:-night}"; }

@test "GNOME Terminal and Ptyxis get a profile of their own that follows the theme" {
  linux
  gnome
  run install_config
  [[ $output == *'Ptyxis: choose the profile Noctra'* && $output == *'GNOME Terminal: choose the profile Noctra'* ]]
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
  PATH=$HOME/bad:$PATH bash -euc '. "$2/env.sh"; NOCTRA_HOME=$1; for l in env i18n ui theme terminals wsl hub gnome apple motion; do [ "$l" = env ] || . "$1/lib/$l.sh"; done
    i18n_load; OS=macos; theme_render night' - "$ROOT" "$HOME"
  [ -s "$HOME/.cache/noctra/theme/palette.lua" ]
  ! ls "$HOME"/.cache/noctra/theme/*.terminal
}

@test "another home folder never touches the settings of the real user" {
  gnome
  unset NOCTRA_GSETTINGS_TEST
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
