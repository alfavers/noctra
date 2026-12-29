# shellcheck shell=bash
# Animations can be switched off everywhere at once. Without a choice by the user the setting of the system counts.

motion_on() {
  case $(conf_get motion) in
    on) return 0 ;;
    off) return 1 ;;
  esac
  if [ "$OS" = macos ]; then
    [ "$(defaults read com.apple.universalaccess reduceMotion 2>/dev/null)" != 1 ]
  elif _gnome_there org.gnome.desktop.interface; then
    [ "$(gsettings get org.gnome.desktop.interface enable-animations 2>/dev/null)" != false ]
  fi
}

# kitty reads this after its other settings. Neovim and the agent look at palette.lua and the file "still".
motion_render() { # folder
  if motion_on; then
    rm -f "$1/still"
    return 0
  fi
  : >"$1/still"
  cat >>"$1/kitty.conf" <<'EOF'

cursor_trail 0
cursor_blink_interval 0
visual_bell_duration 0
EOF
}

cmd_motion() { # [on|off|toggle]
  local state=off wanted=${1:-}
  ! motion_on || state=on
  case $wanted in
    '')
      t "motion_$state"
      echo
      return 0
      ;;
    toggle) if [ "$state" = on ]; then wanted=off; else wanted=on; fi ;;
    on | off) ;;
    *)
      err "$(t motion_usage)"
      return 2
      ;;
  esac
  conf_set motion "$wanted"
  theme_render "$(conf_get theme night)"
  theme_reload
  ok "$(t "motion_$wanted")"
}

# A light runs over the logo once, in the place where the menu shows it right after.
motion_logo() {
  local wide='█' lines=() colors=() line frame i row col from light width=0
  # Not over SSH, where every frame has to travel, and not where bash cannot count the letters of the logo.
  if [ -n "${SSH_CONNECTION:-}" ] || [ "${#wide}" -ne 1 ] || ! motion_on; then return 0; fi
  row=$(tput lines 2>/dev/null) && col=$(tput cols 2>/dev/null) || return 0
  if [ "$row" -lt 24 ] || [ "$col" -lt "$LOGO_COLUMNS" ]; then return 0; fi
  # shellcheck source=/dev/null
  . "$NOCTRA_HOME/themes/$(conf_get theme night).sh"
  row=$((row * 3 / 100 + 4)) col=$((col * 5 / 100 + 7))
  while IFS= read -r line; do
    lines+=("$line")
    colors+=("$(mix "$PINK" "$BLUE" $((${#colors[@]} * 20)))")
    [ "${#line}" -le "$width" ] || width=${#line}
  done <"$NOCTRA_HOME/config/logo.txt"
  light=$(mix "$FG" "$FG" 0)
  # On the second screen, like the menu, so that the output of the shell stays.
  trap 'printf "\e[0m\e[?25h\e[?1049l"; exit 130' INT
  printf '\e[?1049h\e[?25l\e[2J'
  for ((frame = -8; frame <= width + 8; frame += 6)); do
    for ((i = 0; i < ${#lines[@]}; i++)); do
      line=${lines[i]} from=$((frame - i))
      [ "$from" -ge 0 ] || from=0
      printf '\e[%s;%sH\e[38;2;%sm%s\e[38;2;%sm%s\e[38;2;%sm%s' "$((row + i))" "$col" \
        "${colors[i]}" "${line:0:from}" "$light" "${line:from:6}" "${colors[i]}" "${line:from+6}"
    done
    sleep 0.025
  done
  printf '\e[0m\e[?25h\e[?1049l'
  trap - INT
}
