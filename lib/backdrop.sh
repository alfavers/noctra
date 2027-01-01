# shellcheck shell=bash
# A moving background behind the text. Only kitty from 0.49 on and Ghostty can draw one: their graphics card
# runs a small program for every picture. The pictures are in config/backdrop/scenes.glsl, here they get the
# colours of the theme and the frame that each of the two terminals asks for.

# settings.conf may be damaged or come from somewhere else, so only known words leave these two.
backdrop_scene() {
  local scene
  scene=$(conf_get backdrop off)
  if backdrop_names | in_list "$scene"; then echo "$scene"; else echo off; fi
}
backdrop_light() {
  case $(conf_get backdrop_light) in soft) echo soft ;; strong) echo strong ;; *) echo normal ;; esac
}

backdrop_names() { printf '%s\n' aurora space pond snow embers; }

# Is there a kitty that is new enough? The installer of kitty itself puts it into the home folder.
_backdrop_kitty() {
  local program version
  for program in kitty "$HOME/.local/kitty.app/bin/kitty" /Applications/kitty.app/Contents/MacOS/kitty; do
    has "$program" || continue
    version=$("$program" --version 2>/dev/null | sed -n 's/^kitty \([0-9]*\)\.\([0-9]*\).*/\1 \2/p')
    [ -n "$version" ] || continue
    # An old one of the system may come first, while the user works in the other one.
    if [ "${version% *}" -gt 0 ] || [ "${version#* }" -ge 49 ]; then return 0; fi
  done
  return 1
}

# Colours as light, because that is how both pictures are mixed.
_backdrop_colours() { # declaration type
  printf '%s\n' "FG $FG" "RED $RED" "ORANGE $ORANGE" "YELLOW $YELLOW" "GREEN $GREEN" "CYAN $CYAN" "BLUE $BLUE" "PURPLE $PURPLE" "PINK $PINK" "BACK $BG" "ALT $BG_ALT" "SEL $BG_SEL" |
    LC_ALL=C awk -v start="$1" -v type="$2" -v kind="$THEME_KIND" '
      function part(hex, at) { return index("0123456789abcdef", substr(hex, at, 1)) * 16 + index("0123456789abcdef", substr(hex, at + 1, 1)) - 17 }
      function light(v) { v /= 255; return v <= 0.04045 ? v / 12.92 : exp(2.4 * log((v + 0.055) / 1.055)) }
      { hex = tolower($2); line[$1] = sprintf("%s(%.5f, %.5f, %.5f)", type, light(part(hex, 2)), light(part(hex, 4)), light(part(hex, 6))) }
      END {
        # Stars and snow are bright. On a light background blue takes their part, since black dots look like dirt.
        line["SPARK"] = kind == "dark" ? line["FG"] : line["BLUE"]; delete line["FG"]
        for (name in line) printf "%s %s %s = %s;\n", start, type, name, line[name]
      }' | LC_ALL=C sort
}

# What both languages share: how bright it may become, and how it gets behind the text.
_backdrop_body() { # scene
  local strength=0.28 most=0.045
  case $(backdrop_light) in
    soft) strength=0.15 most=0.025 ;;
    strong) strength=0.42 most=0.085 ;;
  esac
  cat "$NOCTRA_HOME/config/backdrop/scenes.glsl"
  cat <<EOF

// Never brighter than MOST, so that text stays readable on it.
float3 picture(float2 p, float wide, float time) {
    float3 light = $1(p, wide, time) * $strength;
    return light * $most / ($most + max(light.x, max(light.y, light.z)));
}

bool same(float3 a, float3 b) {
    float3 apart = abs(a - b);
    return max(apart.x, max(apart.y, apart.z)) < 0.0008f;
}

float3 behind(float3 shown, float3 back, float3 light) {
    // Bars and selections are almost as dark as the background, so they are named.
    if (same(shown, ALT) || same(shown, SEL)) return shown;
    // What else differs from the background is text, a picture or a coloured cell, and it stays as it is.
    float3 apart = abs(shown - back);
    float free = 1.0f - clamp(max(apart.x, max(apart.y, apart.z)) * 9.0f, 0.0f, 1.0f);
EOF
  if [ "$THEME_KIND" = dark ]; then
    echo '    return shown + light * free;'
  else
    echo '    float peak = max(light.x, max(light.y, light.z));'
    echo '    return max(shown - (float3(peak, peak, peak) * 1.15f - light) * 7.0f * free, float3(0.0f, 0.0f, 0.0f));'
  fi
  echo '}'
}

# Two steps: the picture in a quarter of the pixels, then the mix with the text. The first one is the
# expensive one. Both run whenever kitty draws, so the picture also fits after a change of size. A third step
# of a few pixels does nothing but ask for new pictures, and only while somebody works in the window.
_backdrop_slang() { # scene time
  printf 'import kitty_custom_shader_types;\n\nstatic const int STEP = 0;\n'
  _backdrop_colours 'static const' float3
  _backdrop_body "$1"
  cat <<EOF

public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    if (STEP == 2) return color;
    if (STEP == 0) {
        float wide = float(d.viewport_size_pixels.x) / float(d.viewport_size_pixels.y);
        float3 light = picture(t.pos, wide, ${2:-d.wrapped_time(3600)});
        // Eight bits would show as steps in the dark: stored as a root, with a little noise.
        return float4(sqrt(light * 8.0f) + (chance(t.pos * 917.0f) - 0.5f) / 255.0f, 1.0f);
    }
    float3 back = (d.active_window_background.a > 0.0f ? d.active_window_background.rgb : d.background.rgb) * color.a;
    float3 light = t.a.Sample(t.pos * 0.5f).rgb;
    return float4(behind(color.rgb, back, light * light / 8.0f), color.a);
}
EOF
}

_backdrop_glsl() { # scene time
  printf '#define float2 vec2\n#define float3 vec3\n#define frac fract\n#define lerp mix\n\n'
  _backdrop_colours const vec3
  _backdrop_body "$1"
  cat <<EOF

vec3 linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

void mainImage(out vec4 result, in vec2 at) {
    vec2 p = at / iResolution.xy;
    vec4 color = texture(iChannel0, p);
    vec3 light = picture(vec2(p.x, 1.0 - p.y), iResolution.x / iResolution.y, ${2:-mod(iTime, 3600.0)});
    vec3 shown = behind(linear(color.rgb), BACK * color.a, light);
    result = vec4(mix(shown * 12.92, 1.055 * pow(shown, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, shown)), color.a);
}
EOF
}

# A line of the user for shaders. kitty takes only the last line of this kind.
_backdrop_own() {
  _block_strip "$CONFIG_ROOT/kitty/kitty.conf" 2>/dev/null | grep -E '^[[:space:]]*custom_shaders[[:space:]]' | tail -n 1
}
_backdrop_named() { _backdrop_own | grep -F "backdrop/noctra.pipeline" >/dev/null; }

# Called while a theme is written, after the files of the terminals.
backdrop_render() { # folder
  local out=$1/backdrop scene still=''
  scene=$(backdrop_scene)
  rm -rf "$out"
  if [ "$scene" = off ]; then
    # Whoever named the file in a line of their own gets an error from kitty at every start if it is gone.
    _backdrop_named || return 0
    mkdir -p "$out"
    printf 'import kitty_custom_shader_types;\n\npublic float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) { return color; }\n' >"$out/noctra.slang"
    printf 'startgroup\n    animation_start user:noctra-never\n    shaders noctra\nendgroup\n' >"$out/noctra.pipeline"
    return 0
  fi
  mkdir -p "$out"
  # Without animations it is one still picture.
  motion_on || still=40.0
  if _backdrop_kitty; then
    _backdrop_slang "$scene" "$still" >"$out/noctra.slang"
    {
      printf 'textures a\n'
      [ -n "$still" ] || cat <<'EOF'

startgroup
    animation_start os-window-focus-in | user-activity
    animation_stop os-window-focus-out | user-idle
    animation_step 50
    var int STEP 2
    viewport_size 0.01 0.01
    output_texture a
    shaders noctra
endgroup
EOF
      cat <<'EOF'

startgroup
    animation_step 0
    var int STEP 0
    viewport_size 0.5 0.5
    output_texture a
    shaders noctra
endgroup

startgroup
    animation_step 0
    var int STEP 1
    shaders noctra
endgroup
EOF
    } >"$out/noctra.pipeline"
    printf '\ncustom_shaders %s\n' "$(_backdrop_path "$out")" >>"$1/kitty.conf"
  fi
  _backdrop_glsl "$scene" "$still" >"$out/noctra.glsl"
  printf 'custom-shader = %s\n' "$out/noctra.glsl" >>"$1/ghostty.conf"
  [ -z "$still" ] || echo 'custom-shader-animation = false' >>"$1/ghostty.conf"
}

# As kitty reads it: like a word of the shell.
_backdrop_path() { printf '"%s"' "$(printf '%s/noctra.pipeline' "$1" | sed 's/[\\"]/\\&/g')"; }

# Says what the user will see, and where.
_backdrop_report() {
  local scene file=$CONFIG_ROOT/kitty/kitty.conf
  scene=$(backdrop_scene)
  if [ "$scene" = off ]; then
    ok "$(t backdrop_off)"
    return 0
  fi
  ok "$(t backdrop_on "$(t "backdrop_$scene")" "$(t "backdrop_$(backdrop_light)")")"
  if [ -n "${KITTY_WINDOW_ID:-}" ] || [ "${TERM:-}" = xterm-kitty ]; then
    if ! _backdrop_kitty; then
      warn "$(t backdrop_old)"
    elif [ -n "$(_backdrop_own || true)" ] && ! _backdrop_named; then
      warn "$(t backdrop_own "$file" "$(_backdrop_path "$THEME_DIR/backdrop")")"
    fi
  elif [ "${TERM_PROGRAM:-}" = ghostty ] || [ "${TERM:-}" = xterm-ghostty ] || [ -n "${GHOSTTY_RESOURCES_DIR:-}" ]; then
    info "$(t backdrop_ghostty "$([ "$OS" = macos ] && echo Cmd || echo Ctrl)+Shift+,")"
  elif [ -n "${TMUX:-}" ]; then
    # Which terminal shows this tmux is not known here.
    info "$(t backdrop_card)"
  else
    info "$(t backdrop_elsewhere)"
  fi
}

backdrop_pick() {
  local choice scene light mark
  while :; do
    scene=$(backdrop_scene) light=$(backdrop_light)
    choice=$(for choice in off $(backdrop_names) soft normal strong; do
      mark=' '
      if [ "$choice" = "$scene" ] || { [ "$choice" = "$light" ] && [ "$scene" != off ]; }; then mark='●'; fi
      printf '%s\t%s  %s\n' "$choice" "$mark" "$(t "backdrop_$([ "$choice" = off ] && echo none || echo "$choice")")"
    done | pick "$(t menu_backdrop)" "$(t backdrop_hint)") || break
    backdrop_set "$choice"
  done
  _backdrop_report
}

backdrop_set() { # scene|brightness|off
  case $1 in
    soft | normal | strong) conf_set backdrop_light "$1" ;;
    *) conf_set backdrop "$1" ;;
  esac
  theme_alone theme_refresh
}

cmd_backdrop() { # [scene|off|list] [soft|normal|strong]
  local word scene='' light=''
  if [ $# -eq 0 ]; then
    if has fzf && [ -t 0 ] && [ -t 1 ]; then backdrop_pick; else _backdrop_report; fi
    return
  fi
  if [ "$*" = list ]; then
    for word in $(backdrop_names); do printf '  %s%-8s%s %s\n' "$C_ACCENT" "$word" "$C_RESET" "$(t "backdrop_$word")"; done
    return 0
  fi
  # First all words, then the change.
  for word in "$@"; do
    case $word in
      soft | normal | strong)
        [ -z "$light" ] || scene=' '
        light=$word
        ;;
      *)
        if [ -n "$scene" ] || ! { echo off && backdrop_names; } | in_list "$word"; then scene=' '; else scene=$word; fi
        ;;
    esac
  done
  if [ "$scene" = ' ' ]; then
    err "$(t backdrop_usage)"
    return 2
  fi
  [ -z "$light" ] || conf_set backdrop_light "$light"
  [ -z "$scene" ] || conf_set backdrop "$scene"
  theme_alone theme_refresh
  _backdrop_report
}
