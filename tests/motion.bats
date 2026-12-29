#!/usr/bin/env bats
load helper

@test "animations can be switched off and on everywhere, and stay off with another theme" {
  noctra install --config-only --yes --lang en --theme night
  theme=$HOME/.cache/noctra/theme
  [ "$(noctra motion)" = 'Animations are on' ]
  ! grep -q cursor_trail "$theme/kitty.conf"
  grep -q 'motion = true' "$theme/palette.lua"
  noctra motion off
  noctra theme dawn
  [ "$(noctra motion)" = 'Animations are off' ]
  grep -q '^cursor_trail 0' "$theme/kitty.conf" && grep -q 'motion = false' "$theme/palette.lua" && [ -e "$theme/still" ]
  noctra motion on
  ! grep -q cursor_trail "$theme/kitty.conf"
  [ ! -e "$theme/still" ]
  run noctra motion maybe
  [ "$status" -eq 2 ]
}

@test "the setting of the desktop counts until the user chooses" {
  [ "$(uname -s)" = Linux ] || skip "Linux only"
  mkdir "$HOME/fake"
  printf '#!/bin/sh\n[ "$3" != enable-animations ] || echo false\n' >"$HOME/fake/gsettings"
  chmod +x "$HOME/fake/gsettings"
  export NOCTRA_GSETTINGS_TEST=1 PATH=$HOME/fake:$PATH
  [ "$(LC_ALL=en_US.UTF-8 noctra motion)" = 'Animations are off' ]
  noctra motion on
  [ "$(LC_ALL=en_US.UTF-8 noctra motion)" = 'Animations are on' ]
}

@test "the menu opens in a terminal that tput does not know" {
  # shellcheck disable=SC2016
  TERM=unknown-thing bash -euo pipefail -c '. "$1/lib/env.sh"; NOCTRA_HOME=$1; for l in hub gnome motion; do . "$1/lib/$l.sh"; done; motion_logo; echo open' - "$ROOT" | grep -qx open
}
