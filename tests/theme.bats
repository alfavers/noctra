load helper

# WCAG contrast ratio of two #rrggbb colours, times 100.
contrast() {
  printf '%d %d %d %d %d %d\n' "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}" "0x${2:1:2}" "0x${2:3:2}" "0x${2:5:2}" |
    awk 'function c(v) { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ^ 2.4 }
      { a = 0.2126 * c($1) + 0.7152 * c($2) + 0.0722 * c($3)
        b = 0.2126 * c($4) + 0.7152 * c($5) + 0.0722 * c($6)
        if (a < b) { t = a; a = b; b = t }
        printf "%d", (a + 0.05) / (b + 0.05) * 100 }'
}

@test "every theme is readable" {
  for file in "$ROOT"/themes/*.sh; do
    # shellcheck source=/dev/null
    . "$file"
    [ "$(contrast "$FG" "$BG")" -ge 700 ]
    for color in "$FG_DIM" "$RED" "$ORANGE" "$YELLOW" "$GREEN" "$CYAN" "$BLUE" "$PURPLE" "$PINK" "$MUTED"; do
      value=$(contrast "$color" "$BG")
      [ "$value" -ge 450 ] || { echo "$file $color $value"; return 1; }
    done
  done
}

@test "the contrast themes reach WCAG AAA on every background with text" {
  for file in "$ROOT"/themes/contrast-*.sh; do
    # shellcheck source=/dev/null
    . "$file"
    # Changed lines too: a diff is where colours matter most.
    for ground in "$BG" "$BG_ALT" "$DIFF_ADD" "$DIFF_DEL"; do
      for color in "$FG" "$FG_DIM" "$RED" "$ORANGE" "$YELLOW" "$GREEN" "$CYAN" "$BLUE" "$PURPLE" "$PINK" "$MUTED"; do
        value=$(contrast "$color" "$ground")
        [ "$value" -ge 700 ] || { echo "$file $color on $ground $value"; return 1; }
      done
    done
    for ground in "$BG_SEL" "$DIFF_ADD_EMPH" "$DIFF_DEL_EMPH"; do
      for color in "$RED" "$ORANGE" "$YELLOW" "$GREEN" "$CYAN" "$BLUE" "$PURPLE" "$PINK" "$MUTED"; do
        value=$(contrast "$color" "$ground")
        [ "$value" -ge 450 ] || { echo "$file $color on $ground $value"; return 1; }
      done
      value=$(contrast "$FG" "$ground")
      [ "$value" -ge 700 ] || { echo "$file text on $ground $value"; return 1; }
    done
  done
}

@test "every theme generates complete files for all tools" {
  for file in "$ROOT"/themes/*.sh; do
    name=$(basename "$file" .sh)
    noctra theme "$name"
    for out in kitty.conf tmux.conf starship.toml git.conf lazygit.yml theme.zsh palette.lua noctra.theme glow.json; do
      [ -s "$HOME/.cache/noctra/theme/$out" ]
      ! grep -nE '= ""|(color|ground) *$|fg=[,"'\'']' "$HOME/.cache/noctra/theme/$out"
    done
    git config -f "$HOME/.cache/noctra/theme/git.conf" delta.syntax-theme
    python3 -m json.tool "$HOME/.cache/noctra/theme/glow.json" >/dev/null
    if python3 -c 'import tomllib' 2>/dev/null; then
      python3 -c 'import sys, tomllib; [tomllib.load(open(f, "rb")) for f in sys.argv[1:]]' \
        "$HOME/.cache/noctra/theme/starship.toml" "$HOME"/.config/noctra/yazi/{theme,yazi}.toml
    fi
    ! grep -vE '^theme\[[a-z_]+\]="#[0-9a-f]{6}"$' "$HOME/.cache/noctra/theme/noctra.theme"
    zsh -n "$HOME/.cache/noctra/theme/theme.zsh"
  done
}

@test "the chosen theme is remembered" {
  noctra theme ember
  noctra theme | grep -qx '\* ember'
  run noctra theme nope
  [ "$status" -eq 2 ]
}

@test "themes of the user: colours, files and the assistant" {
  python3 "$ROOT/tests/test_theme.py" 2>&1
}

@test "a theme of the user colours all tools and can be removed" {
  noctra theme new sea --background '#0a1a20' --accent '#ff9966'
  noctra theme | grep -qx '\* sea'
  grep -q '^background #0a1a20$' "$HOME/.cache/noctra/theme/kitty.conf"
  grep -q 'accent = "#ff9966"' "$HOME/.cache/noctra/theme/palette.lua"
  run noctra theme new night --background '#000000' --accent '#ffffff'
  [ "$status" -eq 2 ]
  run noctra theme remove night
  [ "$status" -eq 2 ]
  noctra theme remove sea
  noctra theme | grep -qx '\* night'
  ! noctra theme | grep -q sea
  grep -q '^background #0f111a$' "$HOME/.cache/noctra/theme/kitty.conf"
  find "$HOME/.local/state/noctra/backups" -name sea.theme | grep -q .
}

@test "a change of a theme is backed up, looking at it is not" {
  noctra theme new sea --background '#0a1a20' --accent '#ff9966'
  sed -i.bak 's/^MUTED=.*/MUTED=#333333/' "$HOME/.config/noctra/themes/sea.theme"
  run noctra theme check sea
  [ "$status" -eq 1 ]
  ! find "$HOME/.local/state/noctra/backups" -name sea.theme | grep -q .
  noctra theme check --fix sea
  grep -rq '^MUTED=#333333' "$HOME/.local/state/noctra/backups"
  noctra theme check sea
}

@test "without a backup a theme stays as it is, and errors are told" {
  noctra theme new sea --background '#0a1a20' --accent '#ff9966'
  themes=$HOME/.config/noctra/themes
  printf 'BG=#101010\nFG=#202020\n# my note\n' >"$themes/sea.theme"
  rm -rf "$HOME/.local/state/noctra/backups"
  mkdir -p "$HOME/.local/state/noctra"
  echo x >"$HOME/.local/state/noctra/backups"
  run noctra theme check sea --fix
  [ "$status" -eq 1 ]
  [[ $output != *✓\ Theme* ]]
  grep -qx '# my note' "$themes/sea.theme"
  rm "$HOME/.local/state/noctra/backups"
  ln -s /nowhere/void.theme "$themes/void.theme"
  run noctra theme new void --background '#0a1a20' --accent '#ff9966'
  [ "$status" -eq 2 ]
  [[ $output != *Traceback* ]]
}

@test "nothing in a theme file is run and what is missing is filled in" {
  mkdir -p "$HOME/.config/noctra/themes"
  printf 'THEME_KIND=light\r\nBG=#fefefe\r\nRED=$(touch %s/bad)\nBLUE=#12; touch %s/bad\ntouch %s/bad\nPATH=#111111\nFG=`touch %s/bad`' "$HOME" "$HOME" "$HOME" "$HOME" >"$HOME/.config/noctra/themes/odd.theme"
  printf 'BG=#111111\n' >"$HOME/.config/noctra/themes/Bad Name;x.theme"
  noctra theme odd
  [ ! -e "$HOME/bad" ]
  grep -q '^background #fefefe$' "$HOME/.cache/noctra/theme/kitty.conf"
  grep -q '^color1 #b8263f$' "$HOME/.cache/noctra/theme/kitty.conf"
  ! noctra theme | grep -q Bad
  # A theme that is gone does not stop anything.
  rm "$HOME/.config/noctra/themes/odd.theme"
  noctra _look
  noctra _sample odd >/dev/null
}
