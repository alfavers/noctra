# shellcheck shell=bash
# More terminals of Linux desktops: Foot, Konsole, Xfce Terminal, Terminator and COSMIC Terminal.
# Tilix keeps its profiles like GNOME Terminal, see gnome.sh.

KONSOLE_DIR=$NOCTRA_DATA/konsole
XFCE_CHANNEL=xfce4-terminal
COSMIC_DIR=$CONFIG_ROOT/cosmic/com.system76.CosmicTerm/v1

_linux_has() { [ "$OS" = linux ] && has "$1"; }

# Runs awk over a file and writes the result into it, so that a link stays a link and blank lines stay.
_rewrite() { # file awk-program [awk options]
  local file=$1 program=$2 new status=0
  shift 2
  new=$(mktemp) || return 1
  if awk "$@" "$program" "$file" >"$new"; then cat "$new" >"$file" || status=1; else status=1; fi 2>/dev/null
  rm -f "$new"
  return "$status"
}

# --- Foot: a file that includes ours

_foot_conf() { printf '%s' "$CONFIG_ROOT/foot/foot.ini"; }

_foot_theme() { # colour section, cursor in that section (1) or in its own (0), 16 colours
  local section=$1 inside=$2 i=0 color cursor="${BG#\#} ${ACCENT#\#}"
  shift 2
  printf 'font=JetBrainsMono Nerd Font:size=12\npad=14x10\n\n[cursor]\nstyle=beam\nblink=yes\n'
  [ "$inside" = 1 ] || printf 'color=%s\n' "$cursor"
  printf '\n[%s]\nbackground=%s\nforeground=%s\n' "$section" "${BG#\#}" "${FG#\#}"
  [ "$inside" = 0 ] || printf 'cursor=%s\n' "$cursor"
  printf 'selection-background=%s\nselection-foreground=%s\n' "${BG_SEL#\#}" "${FG#\#}"
  for color in "$@"; do
    if [ "$i" -lt 8 ]; then printf 'regular%s=%s\n' "$i" "${color#\#}"; else printf 'bright%s=%s\n' "$((i - 8))" "${color#\#}"; fi
    i=$((i + 1))
  done
  # Foot reports an error if a key is used twice.
  ! LC_ALL=C grep -Eqi '^[^#]*(control\+shift|shift\+control)\+i([[:space:]]|$)' "$(_foot_conf)" 2>/dev/null || return 0
  printf '\n[text-bindings]\n\\x1b[5790;90~=Control+Shift+i\n'
}

# Foot does not start with a section it does not know, and the names have changed. So it is asked.
_foot_render() { # file 16 colours
  local file=$1 form
  shift
  for form in 'colors-dark 1' 'colors 1' 'colors 0'; do
    _foot_theme "${form% *}" "${form#* }" "$@" >"$file"
    if ! has foot || foot --check-config -c "$file" >/dev/null 2>&1; then return 0; fi
  done
}

# --- Konsole: a colour scheme and a profile of its own

_ini_get() { # file section key
  [ -f "$1" ] || return 0
  awk -v section="[$2]" -v key="$3" '
    /^\[/ { inside = ($0 == section) }
    inside && index($0, key "=") == 1 { print substr($0, length(key) + 2); exit }' "$1"
}

# An empty value removes the key.
_ini_set() { # file section key value
  mkdir -p "$(dirname "$1")" && { [ -e "$1" ] || touch "$1"; } || return 1
  # shellcheck disable=SC2016
  VALUE=$4 _rewrite "$1" '
    function put() { if (ENVIRON["VALUE"] != "" && !done) print key "=" ENVIRON["VALUE"]; done = 1 }
    inside && index($0, key "=") == 1 { next }
    { print }
    /^\[/ { inside = ($0 == section); if (inside) put() }
    END { if (!done && ENVIRON["VALUE"] != "") { print section; put() } }' -v section="[$2]" -v key="$3"
}

_konsole_rgb() { printf '%d,%d,%d' "$((16#${1:1:2}))" "$((16#${1:3:2}))" "$((16#${1:5:2}))"; }

_konsole_render() { # 16 colours
  local i=0 color name
  mkdir -p "$KONSOLE_DIR" || return 1
  {
    printf '[General]\nDescription=Noctra\nOpacity=1\n'
    for name in Background BackgroundIntense BackgroundFaint; do printf '\n[%s]\nColor=%s\n' "$name" "$(_konsole_rgb "$BG")"; done
    for name in Foreground ForegroundIntense; do printf '\n[%s]\nColor=%s\n' "$name" "$(_konsole_rgb "$FG")"; done
    printf '\n[ForegroundFaint]\nColor=%s\n' "$(_konsole_rgb "$FG_DIM")"
    for color in "$@"; do
      if [ "$i" -lt 8 ]; then name=Color$i; else name=Color$((i - 8))Intense; fi
      printf '\n[%s]\nColor=%s\n' "$name" "$(_konsole_rgb "$color")"
      i=$((i + 1))
    done
  } >"$KONSOLE_DIR/Noctra.colorscheme"
  # Only once, so that changes by the user stay. The colour of the cursor follows the theme.
  [ -f "$KONSOLE_DIR/Noctra.profile" ] || cat >"$KONSOLE_DIR/Noctra.profile" <<'INI'
[Appearance]
ColorScheme=Noctra
Font=JetBrainsMono Nerd Font,12,-1,5,50,0,0,0,0,0
LineSpacing=2

[Cursor Options]
CursorShape=1
UseCustomCursorColor=true

[General]
Name=Noctra
Parent=FALLBACK/
TerminalMargin=10

[Scrolling]
HistoryMode=1
HistorySize=20000
INI
  _ini_set "$KONSOLE_DIR/Noctra.profile" "Cursor Options" CustomCursorColor "$(_konsole_rgb "$ACCENT")"
}

_konsole_default() { _ini_get "$CONFIG_ROOT/konsolerc" "Desktop Entry" DefaultProfile; }

_konsole_activate() {
  local before
  [ -f "$KONSOLE_DIR/Noctra.profile" ] || return 1
  before=$(_konsole_default)
  if [ "$before" != Noctra.profile ]; then
    backup_file "$CONFIG_ROOT/konsolerc" || return 1
    mkdir -p "$NOCTRA_STATE" && printf '%s\n' "$before" >"$NOCTRA_STATE/konsole.default" || return 1
  fi
  _ini_set "$CONFIG_ROOT/konsolerc" "Desktop Entry" DefaultProfile Noctra.profile
}

_konsole_remove() {
  local before=''
  if [ "$(_konsole_default)" = Noctra.profile ]; then
    [ ! -r "$NOCTRA_STATE/konsole.default" ] || read -r before <"$NOCTRA_STATE/konsole.default" || true
    if ! _ini_set "$CONFIG_ROOT/konsolerc" "Desktop Entry" DefaultProfile "$before"; then
      warn "$(t gnome_left Konsole)"
      return 0
    fi
    # Nothing but our empty section: the file was not there before.
    [ "$(grep -v '^$' "$CONFIG_ROOT/konsolerc")" != '[Desktop Entry]' ] || rm -f "$CONFIG_ROOT/konsolerc"
  fi
  rm -f "$NOCTRA_STATE/konsole.default" "$KONSOLE_DIR/Noctra.colorscheme" "$KONSOLE_DIR/Noctra.profile"
}

# --- Xfce Terminal: no profiles, so Noctra changes the settings only after a yes and keeps the old ones

# Before version 1.1 the settings were in a file. Without a screen the program does not tell its version.
_xfce_there() {
  _linux_has xfce4-terminal && has xfconf-query && real_home || return 1
  case $(xfce4-terminal --version 2>/dev/null | head -n 1) in *' 0.'* | *' 1.0.'*) return 1 ;; esac
}

_xfce_get() { LC_ALL=C xfconf-query -c "$XFCE_CHANNEL" -p "/$1" 2>/dev/null; }

_xfce_apply() { # file with: key type value
  local key type value
  while read -r key type value; do
    if [ "$value" = - ]; then
      LC_ALL=C xfconf-query -c "$XFCE_CHANNEL" -p "/$key" -r 2>/dev/null || true
    else
      LC_ALL=C xfconf-query -c "$XFCE_CHANNEL" -p "/$key" -n -t "$type" -s "$value" 2>/dev/null || return 1
    fi
  done <"$1"
}

_xfce_look() {
  cat <<'INI'
font-use-system bool false
font-name string JetBrainsMono Nerd Font 12
cell-height-scale double 1.100000
misc-cursor-shape string TERMINAL_CURSOR_SHAPE_IBEAM
scrolling-lines uint 20000
INI
}

_xfce_active() {
  [ -f "$NOCTRA_STATE/xfce.palette" ] && [ "$(_xfce_get color-palette)" = "$(cat "$NOCTRA_STATE/xfce.palette")" ]
}

_xfce_colors() { # 16 colours
  local palette
  palette=$(printf '%s;' "$@")
  cat <<INI
color-use-theme bool false
color-background-vary bool false
color-background string $BG
color-foreground string $FG
color-cursor-use-default bool false
color-cursor string $ACCENT
color-cursor-foreground string $BG
color-selection-use-default bool false
color-selection string $FG
color-selection-background string $BG_SEL
color-palette string ${palette%;}
INI
}

# What Noctra has set. Only values that are still the same are ours.
_xfce_keep() { # file with the colours
  { cat "$1" && _xfce_look; } >"$NOCTRA_STATE/xfce.set" &&
    sed -n 's/^color-palette string //p' "$1" >"$NOCTRA_STATE/xfce.palette"
}

_xfce_ours() { # key value
  [ -f "$NOCTRA_STATE/xfce.set" ] && [ "$(sed -n "s/^$1 [^ ]* //p" "$NOCTRA_STATE/xfce.set")" = "$2" ]
}

_xfce_activate() {
  local key type _ value saved=$NOCTRA_STATE/xfce.default
  [ -f "$THEME_DIR/xfce.conf" ] && mkdir -p "$NOCTRA_STATE" || return 1
  { cat "$THEME_DIR/xfce.conf" && _xfce_look; } | while read -r key type _; do
    value=$(_xfce_get "$key") || value=-
    if _xfce_ours "$key" "$value" && [ -f "$saved" ]; then
      grep "^$key " "$saved" || true
    else
      printf '%s %s %s\n' "$key" "$type" "${value:--}"
    fi
  done >"$saved.new"
  mv "$saved.new" "$saved" && _xfce_look >"$NOCTRA_STATE/xfce.look" || return 1
  _xfce_apply "$THEME_DIR/xfce.conf" && _xfce_apply "$NOCTRA_STATE/xfce.look" && _xfce_keep "$THEME_DIR/xfce.conf"
}

# A new theme: font and the like may belong to the user by now, so what was noted about them stays.
_xfce_recolor() { # file with the colours
  local look
  look=$(grep -v '^color-' "$NOCTRA_STATE/xfce.set") || true
  _xfce_keep "$1" && { cat "$1" && printf '%s\n' "$look"; } >"$NOCTRA_STATE/xfce.set"
}

_xfce_remove() {
  local key rest
  # Without a session nothing can be read or written. The old values stay for the next try.
  if ! xfconf-query -l >/dev/null 2>&1; then
    warn "$(t gnome_left "Xfce Terminal")"
    return 0
  fi
  # Whatever the user has changed in the meantime stays.
  while read -r key rest; do
    if _xfce_ours "$key" "$(_xfce_get "$key")"; then printf '%s %s\n' "$key" "$rest"; fi
  done <"$NOCTRA_STATE/xfce.default" >"$NOCTRA_STATE/xfce.back"
  _xfce_apply "$NOCTRA_STATE/xfce.back" || true
  rm -f "$NOCTRA_STATE"/xfce.*
}

# --- Terminator: one file, which it writes anew itself, so a block with comments would get lost

_terminator_conf() { printf '%s' "$CONFIG_ROOT/terminator/config"; }

_terminator_new() {
  cat <<'INI'
[global_config]
  always_split_with_profile = True
[keybindings]
[profiles]
  [[default]]
[layouts]
  [[default]]
    [[[window0]]]
      type = Window
      parent = ""
    [[[child1]]]
      type = Terminal
      parent = window0
      profile = Noctra
[plugins]
INI
}

_terminator_colors() { # 16 colours
  local palette
  palette=$(printf '%s:' "$@")
  cat <<INI
    background_color = "$BG"
    foreground_color = "$FG"
    cursor_color_default = False
    cursor_fg_color = "$BG"
    cursor_bg_color = "$ACCENT"
    palette = "${palette%:}"
    title_transmit_fg_color = "$BG"
    title_transmit_bg_color = "$ACCENT"
    title_inactive_fg_color = "$FG_DIM"
    title_inactive_bg_color = "$BG_ALT"
INI
}

# The headers can be indented, have spaces inside and quotes. After a call, mine tells if this is our profile.
# shellcheck disable=SC2016
_TERMINATOR_AWK='
  function head(s) {
    sub(/^[ \t]+/, "", s)
    for (depth = 0; substr(s, 1, 1) == "["; depth++) { s = substr(s, 2); sub(/^[ \t]+/, "", s) }
    sub(/[ \t]*\].*$/, "", s)
    if (s ~ /^".*"$/ || s ~ /^\047.*\047$/) s = substr(s, 2, length(s) - 2)
    if (depth == 1) { top = s; second = "" } else if (depth == 2) second = s
    mine = (top == "profiles" && second == "Noctra")
  }
  { header = 0 }
  /^[ \t]*\[/ { head($0); header = 1 }'

_terminator_has() {
  [ -f "$(_terminator_conf)" ] && awk "$_TERMINATOR_AWK mine { found = 1 } END { exit !found }" "$(_terminator_conf)"
}

_terminator_render() { # 16 colours
  local file hint=0
  file=$(_terminator_conf)
  if [ ! -e "$file" ]; then
    mkdir -p "$(dirname "$file")" && _terminator_new >"$file" || return 1
  elif ! _terminator_has; then
    backup_file "$file" || return 1
    hint=1
  fi
  # What is no colour is set only once, so that changes by the user stay.
  COLORS=$(_terminator_colors "$@") LOOK='    use_system_font = False
    font = JetBrainsMono Nerd Font 12
    cursor_shape = ibeam
    cell_height = 1.1
    scrollback_lines = 20000' HAS=$(_terminator_has && echo 1) _rewrite "$file" "$_TERMINATOR_AWK"'
    function add() { print "  [[Noctra]]"; print ENVIRON["COLORS"]; print ENVIRON["LOOK"]; done = 1 }
    mine && header { print; print ENVIRON["COLORS"]; done = 1; next }
    mine && /^[ \t]*(background_color|foreground_color|cursor_color_default|cursor_fg_color|cursor_bg_color|palette|title_(transmit|inactive)_[fb]g_color)[ \t]*=/ { next }
    { print }
    header && depth == 1 && top == "profiles" && !done && ENVIRON["HAS"] == "" { add() }
    END { if (!done) { print "[profiles]"; add() } }' || return 1
  [ "$hint" = 0 ] || info "$(t terminal_choose Terminator)"
}

_terminator_remove() {
  local file
  file=$(_terminator_conf)
  _terminator_has || return 0
  if ! _rewrite "$file" "$_TERMINATOR_AWK"'
    mine { next }
    top == "layouts" && /^[ \t]*profile[ \t]*=[ \t]*"?Noctra"?[ \t\r]*$/ { sub(/"?Noctra"?/, "default") }
    { print }'; then
    warn "$(t gnome_left Terminator)"
  elif [ "$(cat "$file")" = "$(_terminator_new | sed 's/profile = Noctra/profile = default/')" ]; then
    rm -f "$file"
    rmdir "$(dirname "$file")" 2>/dev/null || true
  fi
}

# --- COSMIC Terminal: one file for each setting

_cosmic_scheme() { # 16 colours
  cat <<RON
(
    name: "Noctra",
    foreground: "$FG",
    background: "$BG",
    cursor: "$ACCENT",
    bright_foreground: "$FG",
    dim_foreground: "$FG_DIM",
    normal: (black: "$1", red: "$2", green: "$3", yellow: "$4", blue: "$5", magenta: "$6", cyan: "$7", white: "$8"),
    bright: (black: "$9", red: "${10}", green: "${11}", yellow: "${12}", blue: "${13}", magenta: "${14}", cyan: "${15}", white: "${16}"),
    dim: (black: "$1", red: "$2", green: "$3", yellow: "$4", blue: "$5", magenta: "$6", cyan: "$7", white: "$8"),
)
RON
}

# The file belongs to Noctra if there is no scheme of the user in it.
_cosmic_ours() { # file
  local names
  [ -e "$1" ] || return 0
  names=$(grep 'name:' "$1") || return 0
  case $names in *'name:'*'name:'*) return 1 ;; *'name: "Noctra"'*) return 0 ;; *) return 1 ;; esac
}

_cosmic_ready() { grep 'name: "Noctra"' "$COSMIC_DIR/color_schemes_dark" >/dev/null 2>&1; }

_cosmic_render() { # folder 16 colours
  local out=$1 kind file
  shift
  _cosmic_scheme "$@" >"$out/cosmic.ron"
  mkdir -p "$COSMIC_DIR" || return 1
  # The same colours for both, so that the light or dark mode of COSMIC does not change the theme.
  for kind in dark light; do
    file=$COSMIC_DIR/color_schemes_$kind
    if _cosmic_ours "$file"; then
      printf '{\n    1: %s,\n}\n' "$(cat "$out/cosmic.ron")" >"$file"
    elif [ "$kind" = dark ] && ! grep 'name: "Noctra"' "$file" >/dev/null; then
      info "$(t terminal_cosmic "$THEME_DIR/cosmic.ron")"
    fi
  done
}

_cosmic_active() { [ "$(cat "$COSMIC_DIR/syntax_theme_dark" 2>/dev/null)" = '"Noctra"' ]; }

_COSMIC_KEYS='syntax_theme_dark syntax_theme_light font_name'

_cosmic_value() { # key
  if [ "$1" = font_name ]; then printf '"JetBrainsMono Nerd Font"'; else printf '"Noctra"'; fi
}

_cosmic_activate() {
  local key file old=$NOCTRA_STATE/cosmic
  _cosmic_ready && mkdir -p "$old" || return 1
  for key in $_COSMIC_KEYS; do
    file=$COSMIC_DIR/$key
    [ "$key" != syntax_theme_light ] || grep 'name: "Noctra"' "$COSMIC_DIR/color_schemes_light" >/dev/null 2>&1 || continue
    # Our own value from an earlier time is no choice of the user.
    if [ "$(cat "$file" 2>/dev/null)" != "$(_cosmic_value "$key")" ]; then
      rm -f "$old/$key"
      [ ! -f "$file" ] || cp "$file" "$old/$key" || return 1
    fi
    _cosmic_value "$key" >"$file" || return 1
  done
}

_cosmic_remove() {
  local key kind file
  for key in $_COSMIC_KEYS; do
    file=$COSMIC_DIR/$key
    # Whatever the user has changed in the meantime stays.
    if [ -d "$NOCTRA_STATE/cosmic" ] && [ "$(cat "$file" 2>/dev/null)" = "$(_cosmic_value "$key")" ]; then
      if [ -f "$NOCTRA_STATE/cosmic/$key" ]; then cp "$NOCTRA_STATE/cosmic/$key" "$file"; else rm -f "$file"; fi
    fi
  done
  for kind in dark light; do
    file=$COSMIC_DIR/color_schemes_$kind
    if _cosmic_ours "$file" && grep 'name:' "$file" >/dev/null 2>&1; then rm -f "$file"; fi
  done
  rm -rf "$NOCTRA_STATE/cosmic"
  rmdir "$COSMIC_DIR" "$(dirname "$COSMIC_DIR")" 2>/dev/null || true
}

# --- All of them

# The colours are variables of the loaded theme.
linux_render() { # folder 16 colours
  local out=$1
  shift
  _foot_render "$out/foot.ini" "$@"
  if _linux_has konsole; then _konsole_render "$@" || warn "$(t gnome_failed Konsole)"; fi
  if _linux_has terminator; then _terminator_render "$@" || warn "$(t gnome_failed Terminator)"; fi
  if _linux_has cosmic-term; then _cosmic_render "$out" "$@" || warn "$(t gnome_failed "COSMIC Terminal")"; fi
  if _xfce_there; then
    _xfce_colors "$@" >"$out/xfce.conf"
    if _xfce_active; then { _xfce_apply "$out/xfce.conf" && _xfce_recolor "$out/xfce.conf"; } || warn "$(t gnome_failed "Xfce Terminal")"; fi
  fi
}

linux_remove() {
  [ "$OS" = linux ] || return 0
  _konsole_remove
  _terminator_remove
  _cosmic_remove
  if [ -f "$NOCTRA_STATE/xfce.default" ] && has xfconf-query && real_home; then _xfce_remove; fi
}

# Some tell their shells nothing about themselves, and what others tell is inherited by terminals started from them.
# So the programs around this one are asked.
linux_terminal() {
  local pid=$$ name
  [ "$OS" = linux ] || return 0
  while [ "${pid:-0}" -gt 1 ]; do
    # shellcheck disable=SC2046
    set -- $(ps -o ppid=,comm= -p "$pid" 2>/dev/null)
    pid=${1:-0} name=${2:-}
    case $name in
      xfce4-terminal) echo "Xfce Terminal" && return ;;
      cosmic-term) echo "COSMIC Terminal" && return ;;
      foot | footclient) echo Foot && return ;;
      konsole) echo Konsole && return ;;
      tilix) echo Tilix && return ;;
      terminator) echo Terminator && return ;;
    esac
  done
}
