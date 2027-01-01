#!/usr/bin/env bats
load helper

fake_kitty() { # version
  mkdir -p "$HOME/fake"
  printf '#!/bin/sh\necho "kitty %s created by Kovid Goyal"\n' "$1" >"$HOME/fake/kitty"
  chmod +x "$HOME/fake/kitty"
  export PATH=$HOME/fake:$PATH
}

@test "a moving background gets the colours of the theme and goes away again" {
  fake_kitty 0.51.1
  noctra install --config-only --yes --lang en --theme night
  theme=$HOME/.cache/noctra/theme
  ! grep -q custom_shaders "$theme/kitty.conf"
  ! grep -q custom-shader "$theme/ghostty.conf"
  noctra backdrop space strong | grep -q 'Star clouds, Strong'
  grep -qxF "custom_shaders \"$theme/backdrop/noctra.pipeline\"" "$theme/kitty.conf"
  grep -qxF "custom-shader = $theme/backdrop/noctra.glsl" "$theme/ghostty.conf"
  grep -q 'user-activity' "$theme/backdrop/noctra.pipeline"
  grep -q 'space(p, wide, time) \* 0.42' "$theme/backdrop/noctra.slang"
  before=$(grep '^static const float3 BLUE' "$theme/backdrop/noctra.slang")
  # Every colour is there, and no number is missing.
  [ "$(grep -cE '^static const float3 [A-Z]+ = float3\([01]\.[0-9]{5}, [01]\.[0-9]{5}, [01]\.[0-9]{5}\);$' "$theme/backdrop/noctra.slang")" -eq 12 ]
  # Another theme keeps the picture and brings its own colours.
  noctra theme dawn
  grep -q 'space(p, wide, time)' "$theme/backdrop/noctra.slang"
  [ "$before" != "$(grep '^static const float3 BLUE' "$theme/backdrop/noctra.slang")" ]
  noctra backdrop off | grep -q 'No moving background'
  [ ! -e "$theme/backdrop" ]
  ! grep -q custom_shaders "$theme/kitty.conf"
  ! grep -q custom-shader "$theme/ghostty.conf"
}

@test "every background is in the list and in the file with the pictures" {
  noctra install --config-only --yes --lang en --theme night
  [ "$(noctra backdrop list | wc -l)" -eq 5 ]
  for scene in aurora space pond snow embers; do
    noctra backdrop list | grep -q "$scene"
    grep -q "^float3 $scene(float2 p, float wide, float time)" "$ROOT/config/backdrop/scenes.glsl"
  done
}

@test "without animations the background stands still" {
  fake_kitty 0.49.0
  noctra install --config-only --yes --lang en --theme night
  theme=$HOME/.cache/noctra/theme
  noctra backdrop pond
  noctra motion off
  ! grep -q 'animation_start' "$theme/backdrop/noctra.pipeline"
  ! grep -qE 'wrapped_time|iTime' "$theme/backdrop/noctra.slang" "$theme/backdrop/noctra.glsl"
  grep -qx 'custom-shader-animation = false' "$theme/ghostty.conf"
}

@test "an older kitty gets no line that it does not know" {
  fake_kitty 0.48.2
  noctra install --config-only --yes --lang en --theme night
  noctra backdrop snow
  ! grep -q custom_shaders "$HOME/.cache/noctra/theme/kitty.conf"
  TERM=xterm-kitty KITTY_WINDOW_ID=1 noctra backdrop 2>&1 | grep -q 'too old'
  TERM=xterm-256color TERM_PROGRAM=iTerm.app noctra backdrop 2>&1 | grep -q 'Open kitty or Ghostty'
  TERM=tmux-256color TERM_PROGRAM=tmux TMUX=/x,1,0 noctra backdrop 2>&1 | grep -q 'Needs kitty 0.49'
  # Unless the newer one is in the home folder.
  mkdir -p "$HOME/.local/kitty.app/bin"
  printf '#!/bin/sh\necho "kitty 0.51.1 created by Kovid Goyal"\n' >"$HOME/.local/kitty.app/bin/kitty"
  chmod +x "$HOME/.local/kitty.app/bin/kitty"
  noctra backdrop snow
  grep -q custom_shaders "$HOME/.cache/noctra/theme/kitty.conf"
}

@test "a wrong word changes nothing" {
  noctra install --config-only --yes --lang en --theme night
  noctra backdrop snow soft
  for wrong in lava 'pond lava' 'pond soft strong' 'aurora space' 'soft strong' '../x'; do
    # shellcheck disable=SC2086
    run noctra backdrop $wrong
    [ "$status" -eq 2 ]
  done
  noctra backdrop | grep -q 'Snow, Soft'
}

@test "a damaged setting is no command and counts as off" {
  noctra install --config-only --yes --lang en --theme night
  noctra backdrop snow strong
  settings=$HOME/.config/noctra/settings.conf
  for key in backdrop backdrop_light; do
    for value in "x[\$(touch $HOME/ran)]" 'a b' '%s%n'; do
      noctra backdrop snow strong
      grep -v "^$key=" "$settings" >"$HOME/new"
      printf '%s=%s\n' "$key" "$value" >>"$HOME/new"
      cp "$HOME/new" "$settings"
      run noctra backdrop
      [ "$status" -eq 0 ]
      [[ $output == *'No moving background'* || $output == *'Snow, Normal'* ]] || false
      noctra _card backdrop >/dev/null
      noctra theme night
      [ ! -e "$HOME/ran" ]
    done
  done
}

@test "an own custom_shaders line stays, and Noctra says so" {
  fake_kitty 0.51.1
  noctra install --config-only --yes --lang en --theme night
  echo 'custom_shaders crt' >>"$HOME/.config/kitty/kitty.conf"
  KITTY_WINDOW_ID=1 noctra backdrop aurora 2>&1 | grep -q 'of its own'
  tail -n 1 "$HOME/.config/kitty/kitty.conf" | grep -qx 'custom_shaders crt'
  # With the file of Noctra in it there is nothing to say, and the file stays there after "off".
  file=$HOME/.cache/noctra/theme/backdrop/noctra.pipeline
  echo "custom_shaders crt \"$file\"" >>"$HOME/.config/kitty/kitty.conf"
  run env KITTY_WINDOW_ID=1 "$ROOT/bin/noctra" backdrop aurora
  [[ $output != *'of its own'* ]] || false
  noctra backdrop off
  grep -q 'user:noctra-never' "$file"
}
