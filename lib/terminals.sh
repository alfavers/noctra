# shellcheck shell=bash
# Other terminals than kitty: iTerm2, Ghostty, WezTerm and Alacritty get the same colours, font and keys.
# See linux.sh, wsl.sh, gnome.sh and apple.sh for the others.
#
# Ctrl+Shift+I sends a private sequence in all of them. tmux and zsh know it and open the AI side panel,
# see config/tmux/tmux.conf and config/zsh/init.zsh.

ITERM_DIR="$HOME/Library/Application Support/iTerm2"
ITERM_FILE="$ITERM_DIR/DynamicProfiles/noctra.json"
ITERM_ID=noctra-7d1f6c0e-52b8-4a53-9c0e-1f0a6a3b9d27
ITERM_PREFS=com.googlecode.iterm2

# There is something to set up if the program or its configuration exists.
_terminal_there() { # program folder app
  has "$1" || [ -d "$CONFIG_ROOT/$2" ] || { [ "$OS" = macos ] && [ -d "/Applications/$3.app" ]; }
}

_iterm_there() { [ -d "$ITERM_DIR" ] || { [ "$OS" = macos ] && [ -d /Applications/iTerm.app ]; }; }

_ghostty_conf() {
  local dir=$CONFIG_ROOT/ghostty
  # Versions before 1.2.3 do not know the longer name.
  if [ -f "$dir/config.ghostty" ]; then
    printf '%s' "$dir/config.ghostty"
  else
    printf '%s' "$dir/config"
  fi
}

_alacritty_conf() {
  local file
  for file in "$CONFIG_ROOT/alacritty.toml" "$HOME/.alacritty.toml"; do
    if [ ! -f "$CONFIG_ROOT/alacritty/alacritty.toml" ] && [ -f "$file" ]; then
      printf '%s' "$file"
      return
    fi
  done
  printf '%s' "$CONFIG_ROOT/alacritty/alacritty.toml"
}

_wezterm_conf() {
  if [ ! -f "$CONFIG_ROOT/wezterm/wezterm.lua" ] && [ -f "$HOME/.wezterm.lua" ]; then
    printf '%s' "$HOME/.wezterm.lua"
  else
    printf '%s' "$CONFIG_ROOT/wezterm/wezterm.lua"
  fi
}
# As text between double quotes, the same for TOML and Lua.
_theme_path() { printf '%s/%s' "$THEME_DIR" "$1" | sed 's/[\\"]/\\&/g'; }
_wezterm_line() { printf 'dofile("%s")' "$(_theme_path wezterm.lua)"; }

# TOML allows a table only once, so own [general] settings or imports and the import of Noctra exclude each other.
_alacritty_taken() { # file
  # Without -q: grep would stop at the first match, and the broken pipe would count as "not found".
  [ -f "$1" ] && _block_strip "$1" 2>/dev/null |
    grep -E "^[[:space:]]*(\\[[[:space:]]*[\"']?general[\"']?[[:space:]]*\\]|[\"']?general[\"']?[[:space:]]*[.=]|[\"']?import[\"']?[[:space:]]*=)" >/dev/null
}

# Alacritty ignores the older alacritty.yml as soon as there is a TOML file.
_alacritty_old() {
  local file
  [ ! -f "$(_alacritty_conf)" ] || return 1
  for file in "$CONFIG_ROOT/alacritty/alacritty.yml" "$CONFIG_ROOT/alacritty.yml" "$HOME/.alacritty.yml"; do
    [ ! -f "$file" ] || return 0
  done
  return 1
}

# Files with a block of Noctra, one per line.
terminal_files() {
  local file
  if _terminal_there ghostty ghostty Ghostty; then _ghostty_conf && echo; fi
  if _terminal_there foot foot Foot; then _foot_conf && echo; fi
  if _terminal_there alacritty alacritty Alacritty; then
    file=$(_alacritty_conf)
    _alacritty_old || _alacritty_taken "$file" || printf '%s\n' "$file"
  fi
}

terminal_config() {
  local file
  if _terminal_there ghostty ghostty Ghostty; then
    # As a theme and not as an included file: that one would win over the lines of the user.
    block_set "$(_ghostty_conf)" "theme = $THEME_DIR/ghostty.conf" || return 1
  fi
  if _terminal_there foot foot Foot; then
    block_set "$(_foot_conf)" "include=$THEME_DIR/foot.ini" || return 1
  fi
  if _terminal_there alacritty alacritty Alacritty; then
    file=$(_alacritty_conf)
    if _alacritty_old; then
      info "$(t terminal_migrate)"
    elif _alacritty_taken "$file"; then
      # A block from before would make the file invalid now.
      block_remove "$file" || return 1
      info "$(t terminal_import "$file" "\"$(_theme_path alacritty.toml)\"")"
    else
      block_set "$file" "general.import = [\"$(_theme_path alacritty.toml)\"]" || return 1
    fi
  fi
  if _terminal_there wezterm wezterm WezTerm; then
    file=$(_wezterm_conf)
    if [ ! -e "$file" ] && [ ! -L "$file" ]; then
      mkdir -p "$(dirname "$file")" && printf 'return %s\n' "$(_wezterm_line)" >"$file" || return 1
      ok "$file"
    elif ! grep -qF "$(_theme_path wezterm.lua)" "$file" 2>/dev/null; then
      # It must survive an uninstall and an empty cache.
      info "$(t terminal_manual "$file" "local ok, config = pcall(dofile, \"$(_theme_path wezterm.lua)\"); config = ok and config or {}")"
    fi
  fi
  terminal_offer
  apple_hint "$(conf_get theme night)"
}

terminal_remove() {
  local file
  file=$(_wezterm_conf)
  if [ -f "$file" ] && [ "$(cat "$file")" = "return $(_wezterm_line)" ]; then
    rm -f "$file"
    rmdir "$(dirname "$file")" 2>/dev/null || true
  elif grep -qF "$(_theme_path wezterm.lua)" "$file" 2>/dev/null; then
    info "$(t terminal_leftover "$file" "$(_theme_path wezterm.lua)")"
  fi
  iterm_remove
  rm -f "$ITERM_FILE"
  # Left empty, the folder would count as an installed iTerm2.
  rmdir "${ITERM_FILE%/*}" "$ITERM_DIR" 2>/dev/null || true
  wsl_remove
  gnome_remove
  linux_remove
  apple_remove
}

# The colours are variables of the loaded theme.
terminal_render() { # folder black white
  local out=$1 i=0 color colors
  colors="$2 $RED $GREEN $YELLOW $BLUE $PURPLE $CYAN $3 $MUTED $RED $GREEN $ORANGE $BLUE $PINK $CYAN $FG"
  {
    cat <<EOF
background = $BG
foreground = $FG
cursor-color = $ACCENT
cursor-text = $BG
selection-background = $BG_SEL
selection-foreground = $FG
unfocused-split-fill = $BG
split-divider-color = $BG_SEL
font-size = $([ "$OS" = macos ] && echo 14 || echo 12)
adjust-cell-height = 12%
window-padding-x = 14
window-padding-y = 10
window-theme = ghostty
cursor-style = bar
macos-option-as-alt = left
mouse-hide-while-typing = true
keybind = ctrl+shift+i=csi:5790;90~
EOF
    # Ghostty adds up fonts, so the first one wins even if it comes from a theme.
    if ! grep -Eq '^[[:space:]]*font-family[[:space:]]*=' "$(_ghostty_conf)" 2>/dev/null; then
      echo 'font-family = JetBrainsMono Nerd Font'
    fi
    for color in $colors; do
      printf 'palette = %s=%s\n' "$i" "$color"
      i=$((i + 1))
    done
  } >"$out/ghostty.conf"
  # shellcheck disable=SC2086
  _colour_sequence $colors >"$out/ghostty.osc"

  # shellcheck disable=SC2086
  set -- $colors
  cat >"$out/alacritty.toml" <<EOF
[window]
padding = { x = 14, y = 10 }
dynamic_padding = true
option_as_alt = "OnlyLeft"

[font]
normal = { family = "JetBrainsMono Nerd Font" }
size = $([ "$OS" = macos ] && echo 14 || echo 12)
offset = { x = 0, y = 2 }

[cursor]
style = { shape = "Beam", blinking = "On" }

[colors]
primary = { background = "$BG", foreground = "$FG" }
cursor = { text = "$BG", cursor = "$ACCENT" }
selection = { text = "$FG", background = "$BG_SEL" }
normal = { black = "$1", red = "$2", green = "$3", yellow = "$4", blue = "$5", magenta = "$6", cyan = "$7", white = "$8" }
bright = { black = "$9", red = "${10}", green = "${11}", yellow = "${12}", blue = "${13}", magenta = "${14}", cyan = "${15}", white = "${16}" }

[[keyboard.bindings]]
key = "I"
mods = "Control|Shift"
chars = "\\u001b[5790;90~"
EOF

  cat >"$out/wezterm.lua" <<EOF
local wezterm = require "wezterm"
wezterm.add_to_config_reload_watch_list("$(_theme_path wezterm.lua)")
local config = wezterm.config_builder()
config.colors = {
  background = "$BG", foreground = "$FG",
  cursor_bg = "$ACCENT", cursor_fg = "$BG", cursor_border = "$ACCENT",
  selection_bg = "$BG_SEL", selection_fg = "$FG", split = "$BG_SEL",
  ansi = { "$1", "$2", "$3", "$4", "$5", "$6", "$7", "$8" },
  brights = { "$9", "${10}", "${11}", "${12}", "${13}", "${14}", "${15}", "${16}" },
  tab_bar = {
    background = "$BG_ALT",
    active_tab = { bg_color = "$ACCENT", fg_color = "$BG", intensity = "Bold" },
    inactive_tab = { bg_color = "$BG_ALT", fg_color = "$FG_DIM" },
    inactive_tab_hover = { bg_color = "$BG_SEL", fg_color = "$FG" },
    new_tab = { bg_color = "$BG_ALT", fg_color = "$FG_DIM" },
  },
}
config.font = wezterm.font_with_fallback { "JetBrainsMono Nerd Font" }
config.font_size = $([ "$OS" = macos ] && echo 14 || echo 12)
config.line_height = 1.1
config.window_padding = { left = 14, right = 14, top = 10, bottom = 10 }
config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = true
config.default_cursor_style = "BlinkingBar"
config.scrollback_lines = 20000
config.keys = {
  { key = "I", mods = "CTRL|SHIFT", action = wezterm.action.SendString "\\x1b[5790;90~" },
}
return config
EOF

  if is_wsl; then wsl_render "$@"; fi
  if _iterm_there; then
    mkdir -p "$ITERM_DIR/DynamicProfiles"
    # iTerm2 reads the folder at once, so the file appears in one step. It ignores hidden files.
    _iterm_profile "$@" >"$ITERM_DIR/DynamicProfiles/.noctra.json" &&
      mv "$ITERM_DIR/DynamicProfiles/.noctra.json" "$ITERM_FILE"
  fi
}

_colour_sequence() { # 16 colours
  local color i=0
  for color in "$@"; do
    # shellcheck disable=SC1003
    printf '\033]4;%s;%s\033\\' "$i" "$color"
    i=$((i + 1))
  done
  # shellcheck disable=SC1003
  printf '\033]10;%s\033\\\033]11;%s\033\\\033]12;%s\033\\' "$FG" "$BG" "$ACCENT"
}

# Colours of the user win in Ghostty, so they must not be painted over. Other files it includes may hold some as well.
# The same check is in config/zsh/init.zsh.
_ghostty_own() {
  local dir
  for dir in "$CONFIG_ROOT/ghostty" "$HOME/Library/Application Support/com.mitchellh.ghostty"; do
    cat "$dir/config" "$dir/config.ghostty" 2>/dev/null || true
  done | grep -E '^[[:space:]]*(theme|background|foreground|cursor-color|palette|config-file)[[:space:]]*=' |
    grep -vF "$THEME_DIR/ghostty.conf" >/dev/null
}

# Windows Terminal and Ghostty do not notice a new theme: recolours the running tab. The other tabs follow in zsh.
terminal_recolor() {
  local file=
  [ -t 1 ] && [ -z "${TMUX:-}" ] || return 0
  [ -z "${WT_SESSION:-}" ] || file=$THEME_DIR/colours
  # Programs started from Ghostty inherit TERM_PROGRAM, for example another terminal or the one in Neovim.
  if [ "${TERM_PROGRAM:-}.${TERM:-}" = ghostty.xterm-ghostty ] && [ -z "${ZELLIJ:-}" ] && ! _ghostty_own; then
    file=$THEME_DIR/ghostty.osc
  fi
  [ -z "$file" ] || [ ! -f "$file" ] || cat "$file"
}

_iterm_color() { # name colour
  local r=$((16#${2:1:2})) g=$((16#${2:3:2})) b=$((16#${2:5:2}))
  LC_ALL=C awk -v name="$1" -v r="$r" -v g="$g" -v b="$b" 'BEGIN {
    printf "    \"%s\": { \"Color Space\": \"sRGB\", \"Red Component\": %.4f, \"Green Component\": %.4f, \"Blue Component\": %.4f, \"Alpha Component\": 1 },\n", name, r / 255, g / 255, b / 255 }'
}

# What is missing here comes from the default profile of the user, also a shell that knows nothing of Noctra and a text
# typed at the start. That one often opens tmux and hides the greeting.
_iterm_profile() { # 16 colours
  local i=0 color
  cat <<EOF
{
  "Profiles": [{
    "Name": "Noctra",
    "Guid": "$ITERM_ID",
    "Custom Command": "Custom Shell",
    "Command": "/bin/zsh",
    "Initial Text": "",
EOF
  for color in "$@"; do
    _iterm_color "Ansi $i Color" "$color"
    i=$((i + 1))
  done
  _iterm_color "Background Color" "$BG"
  _iterm_color "Foreground Color" "$FG"
  _iterm_color "Bold Color" "$FG"
  _iterm_color "Cursor Color" "$ACCENT"
  _iterm_color "Cursor Text Color" "$BG"
  _iterm_color "Selection Color" "$BG_SEL"
  _iterm_color "Selected Text Color" "$FG"
  _iterm_color "Link Color" "$CYAN"
  # Shift makes a capital letter, but the older way of iTerm2 to name a key allows both.
  cat <<'EOF'
    "Use Separate Colors for Light and Dark Mode": false,
    "Normal Font": "JetBrainsMonoNF-Regular 14",
    "Use Non-ASCII Font": false,
    "ASCII Ligatures": true,
    "Vertical Spacing": 1.1,
    "Cursor Type": 1,
    "Scrollback Lines": 20000,
    "Option Key Sends": 2,
    "Keyboard Map": {
      "0x49-0x60000": { "Action": 10, "Text": "[5790;90~" },
      "0x69-0x60000": { "Action": 10, "Text": "[5790;90~" }
    }
  }]
}
EOF
}

# Name of the terminal around this shell, empty if unknown.
terminal_name() {
  local name=${TERM_PROGRAM:-} around
  if [ "$name" = tmux ]; then
    name=$(tmux show-environment -g TERM_PROGRAM 2>/dev/null) || true
    name=${name#TERM_PROGRAM=}
  fi
  case $name in
    iTerm.app) echo iTerm2 ;;
    ghostty) echo Ghostty ;;
    WezTerm) echo WezTerm ;;
    Apple_Terminal) echo Terminal.app ;;
    vscode) echo "VS Code" ;;
    *)
      if [ -n "${KITTY_WINDOW_ID:-}" ]; then
        echo kitty
      elif [ -n "${ALACRITTY_WINDOW_ID:-}" ]; then
        echo Alacritty
      elif [ -n "${WT_SESSION:-}" ]; then
        echo "Windows Terminal"
      elif [ -n "${PTYXIS_VERSION:-}" ]; then
        echo Ptyxis
      elif [ -n "${GNOME_TERMINAL_SCREEN:-}" ]; then
        echo "GNOME Terminal"
      elif around=$(linux_terminal) && [ -n "$around" ]; then
        echo "$around"
      elif [ -n "${KONSOLE_VERSION:-}" ]; then
        echo Konsole
      elif [ -n "${TILIX_ID:-}" ]; then
        echo Tilix
      elif [ -n "${TERMINATOR_UUID:-}" ]; then
        echo Terminator
      fi
      ;;
  esac
}

# True if the terminal around this shell has the colours of Noctra.
terminal_ready() { # name
  case $1 in
    kitty) block_has "$CONFIG_ROOT/kitty/kitty.conf" ;;
    # Profiles from before 1.20.1 took the shell and the start text of the user.
    iTerm2) grep -qF '"Command": "/bin/zsh"' "$ITERM_FILE" 2>/dev/null && grep -qF '"Initial Text": ""' "$ITERM_FILE" ;;
    Terminal.app) [ -f "$(apple_file)" ] ;;
    Ghostty) block_has "$(_ghostty_conf)" ;;
    WezTerm) grep -qF "$(_theme_path wezterm.lua)" "$(_wezterm_conf)" ;;
    "Windows Terminal") wsl_ready ;;
    Ptyxis) _gnome_has "$PTYXIS_LIST" profile-uuids "$PTYXIS_ID" ;;
    "GNOME Terminal") _gnome_has "$GNOME_LIST" list "$GNOME_ID" ;;
    Tilix) _gnome_has "$TILIX_LIST" list "$GNOME_ID" ;;
    Foot) block_has "$(_foot_conf)" ;;
    Konsole) [ -f "$KONSOLE_DIR/Noctra.profile" ] ;;
    Terminator) _terminator_has ;;
    "Xfce Terminal") [ -f "$THEME_DIR/xfce.conf" ] ;;
    "COSMIC Terminal") _cosmic_ready ;;
    Alacritty) grep -qF "$(_theme_path alacritty.toml)" "$(_alacritty_conf)" ;;
  esac
}

# The settings services of GNOME and macOS belong to the session and not to $HOME. With another home folder, as in
# tests, they would change the settings of the real user, so nothing happens then.
real_home() {
  local home
  [ -z "${NOCTRA_SETTINGS_TEST:-}" ] || return 0
  if [ "$OS" = macos ]; then
    home=$(dscl . -read "/Users/$(id -un)" NFSHomeDirectory 2>/dev/null | sed 's/^NFSHomeDirectory: *//') || return 1
  else
    home=$(getent passwd "$(id -u)" | cut -d: -f6) || return 1
  fi
  [ -n "$home" ] && [ "$HOME" -ef "$home" ]
}

# iTerm2 reads its default profile when it starts and writes it only when the user chooses another one.
_iterm_default() { defaults read "$ITERM_PREFS" 'Default Bookmark Guid' 2>/dev/null; }

_iterm_activate() {
  local before
  [ -f "$ITERM_FILE" ] || return 1
  # Settings kept in a folder of the user replace these at every start.
  [ "$(defaults read "$ITERM_PREFS" LoadPrefsFromCustomFolder 2>/dev/null)" != 1 ] || return 1
  before=$(_iterm_default) || before=
  if [ "$before" != "$ITERM_ID" ]; then
    mkdir -p "$NOCTRA_STATE" && printf '%s\n' "$before" >"$NOCTRA_STATE/iterm.default" || return 1
  fi
  defaults write "$ITERM_PREFS" 'Default Bookmark Guid' -string "$ITERM_ID" || return 1
  # The open tab changes at once.
  if [ "${TERM_PROGRAM:-}" = iTerm.app ] && [ -t 1 ]; then printf '\033]1337;SetProfile=Noctra\007'; fi
}

iterm_remove() {
  local before='' file=$NOCTRA_STATE/iterm.default
  [ "$OS" = macos ] && real_home && [ "$(_iterm_default)" = "$ITERM_ID" ] || return 0
  [ ! -r "$file" ] || read -r before <"$file" || true
  if [ -n "$before" ]; then
    defaults write "$ITERM_PREFS" 'Default Bookmark Guid' -string "$before"
  else
    defaults delete "$ITERM_PREFS" 'Default Bookmark Guid'
  fi || true
  rm -f "$file"
}

# The terminals whose default profile Noctra can change, one per line.
_terminal_switchable() {
  if _gnome_there "$PTYXIS_LIST"; then echo Ptyxis; fi
  if _gnome_there "$GNOME_LIST"; then echo "GNOME Terminal"; fi
  if _gnome_there "$TILIX_LIST"; then echo Tilix; fi
  if _linux_has konsole; then echo Konsole; fi
  if _xfce_there; then echo "Xfce Terminal"; fi
  # With schemes of the user, Noctra has to be imported first.
  if _linux_has cosmic-term && _cosmic_ready; then echo "COSMIC Terminal"; fi
  if [ "$OS" = macos ] && has defaults && real_home; then
    if _iterm_there; then echo iTerm2; fi
    # Only from inside: controlling another program needs a permission of macOS.
    if [ "$(terminal_name)" = Terminal.app ] && has osascript && apple_ready; then echo Terminal.app; fi
  fi
}

# A desktop can bring many of these, so they are only switched from inside.
_terminal_inside() { case $1 in Tilix | Konsole | "Xfce Terminal" | "COSMIC Terminal") return 0 ;; *) return 1 ;; esac; }

# True if new tabs of this terminal look like Noctra.
terminal_active() { # name
  case $1 in
    iTerm2) [ "$(_iterm_default)" = "$ITERM_ID" ] ;;
    Terminal.app) apple_active ;;
    Konsole) [ "$(_konsole_default)" = Noctra.profile ] ;;
    "Xfce Terminal") _xfce_active ;;
    "COSMIC Terminal") _cosmic_active ;;
    *) gnome_active "$1" ;;
  esac
}

# Makes Noctra the default. What was set before is kept for the uninstall.
terminal_activate() { # name
  local failed=0
  case $1 in
    iTerm2) _iterm_activate || failed=1 ;;
    Terminal.app) apple_activate || failed=1 ;;
    Konsole) _konsole_activate || failed=1 ;;
    "Xfce Terminal") _xfce_activate || failed=1 ;;
    "COSMIC Terminal") _cosmic_activate || failed=1 ;;
    *) gnome_activate "$1" || failed=1 ;;
  esac
  if [ "$1" = Ptyxis ] && ! _ptyxis_font_ready; then
    warn "$(t terminal_font "$1")"
    return 1
  fi
  if [ "$failed" = 1 ] || ! terminal_active "$1"; then
    warn "$(t terminal_failed "$1")"
    return 1
  fi
  conf_set "$(_terminal_key "$1")" on
  if [ "$1" = iTerm2 ]; then ok "$(t terminal_restart "$1")"; else ok "$(t terminal_active "$1")"; fi
  ! gnome_old_fonts "$1" || warn "$(t terminal_old_fonts "$1" "$1")"
}

_terminal_key() {
  case $1 in
    Ptyxis) echo default_ptyxis ;;
    "GNOME Terminal") echo default_gnome ;;
    Tilix) echo default_tilix ;;
    Konsole) echo default_konsole ;;
    "Xfce Terminal") echo default_xfce ;;
    "COSMIC Terminal") echo default_cosmic ;;
    iTerm2) echo default_iterm ;;
    Terminal.app) echo default_apple ;;
  esac
}

# The installer asks once. An update never changes the choice, it only says how to do it.
terminal_offer() {
  local name key names here
  names=$(_terminal_switchable)
  here=$(terminal_name)
  for key in Ptyxis GNOME iTerm2 Terminal.app Tilix Konsole Xfce COSMIC; do
    name=$(printf '%s\n' "$names" | grep "^$key") || continue
    ! _terminal_inside "$name" || [ "$name" = "$here" ] || continue
    if ! terminal_ready "$name" || terminal_active "$name" || [ -n "$(conf_get "$(_terminal_key "$name")")" ]; then continue; fi
    if [ "$NOCTRA_YES" = 1 ] || [ ! -t 0 ]; then
      info "$(t terminal_profile "$name")"
    elif confirm "$(t terminal_ask "$name")"; then
      terminal_activate "$name" || true
    else
      conf_set "$(_terminal_key "$name")" off
      info "$(t terminal_profile "$name")"
    fi
  done
}
