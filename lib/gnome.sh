# shellcheck shell=bash
# GNOME Terminal, Tilix and Ptyxis, the terminal of Fedora and other current GNOME systems.
#
# They keep their profiles in the settings service of GNOME and not in files. Noctra adds a profile of its own there,
# the profiles of the user and the choice of the default one stay as they are.

GNOME_LIST=org.gnome.Terminal.ProfilesList
GNOME_ID=6e6f6374-7261-4a00-8000-7465726d696e
GNOME_PROFILE=org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$GNOME_ID/
# Tilix has the same settings under another name.
TILIX_LIST=com.gexperts.Tilix.ProfilesList
TILIX_PROFILE=com.gexperts.Tilix.Profile:/com/gexperts/Tilix/profiles/$GNOME_ID/
PTYXIS_LIST=org.gnome.Ptyxis
PTYXIS_ID=6e6f637472614a0080007465726d696e
PTYXIS_PROFILE_PATH=org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$PTYXIS_ID/
PTYXIS_PALETTES=$NOCTRA_DATA/org.gnome.Ptyxis/palettes

_gnome_there() { # schema
  [ "$OS" = linux ] && has gsettings && real_home || return 1
  gsettings list-keys "$1" >/dev/null 2>&1
}

_gnome_has() { # schema key id
  case $(gsettings get "$1" "$2" 2>/dev/null) in *"'$3'"*) return 0 ;; *) return 1 ;; esac
}

_gnome_add() { # schema key id
  local list
  list=$(gsettings get "$1" "$2") || return 1
  case $list in
    *"'$3'"*) return 0 ;;
    *"'"*) list="${list%]}, '$3']" ;;
    *) list="['$3']" ;;
  esac
  # Without a session, for example over SSH, writing fails without an error code.
  gsettings set "$1" "$2" "$list" 2>/dev/null
  _gnome_has "$1" "$2" "$3"
}

# The default of the user, to return to it when Noctra is removed.
_gnome_remember() { # schema default-key id
  local default
  default=$(gsettings get "$1" "$2" | tr -d "'")
  if [ -n "$default" ] && [ "$default" != "$3" ]; then
    mkdir -p "$NOCTRA_STATE" && printf '%s\n' "$default" >"$NOCTRA_STATE/$1.default"
  fi
}

_gnome_drop() { # schema key default-key id profile
  local list next=
  _gnome_has "$1" "$2" "$4" || return 0
  list=$(gsettings get "$1" "$2" | sed "s/, '$4'//; s/'$4', //; s/'$4'//")
  if [ "$(gsettings get "$1" "$3")" = "'$4'" ]; then
    [ ! -r "$NOCTRA_STATE/$1.default" ] || read -r next <"$NOCTRA_STATE/$1.default" || true
    case $list in
      *"'${next:-none}'"*) ;;
      *) next=$(printf '%s' "$list" | sed -n "s/^[^']*'\([^']*\)'.*/\1/p") ;;
    esac
    if [ -n "$next" ]; then gsettings set "$1" "$3" "$next"; else gsettings reset "$1" "$3"; fi
  fi 2>/dev/null
  case $list in
    *"'"*) gsettings set "$1" "$2" "$list" ;;
    *) gsettings reset "$1" "$2" ;;
  esac 2>/dev/null
  # Without a session nothing was written, although gsettings reports success.
  ! _gnome_has "$1" "$2" "$4" || return 1
  gsettings reset-recursively "$5"
  rm -f "$NOCTRA_STATE/$1.default"
}

_ptyxis_palette() { # title 16 colours
  local i color section
  printf '[Palette]\nName=%s\n' "$1"
  shift
  # The same colours for both, so that the light or dark mode of GNOME does not change the theme.
  for section in Light Dark; do
    printf '\n[%s]\nBackground=%s\nForeground=%s\nCursor=%s\n' "$section" "$BG" "$FG" "$ACCENT"
    i=0
    for color in "$@"; do
      printf 'Color%s=%s\n' "$i" "$color"
      i=$((i + 1))
    done
  done
}

# All themes at once: a running Ptyxis falls back to its own colours if it is told to use a file it has not read yet.
_ptyxis_palettes() {
  local name file
  mkdir -p "$PTYXIS_PALETTES" || return 1
  for name in $(theme_available); do
    file=$PTYXIS_PALETTES/noctra-$name
    (
      # shellcheck source=/dev/null
      . "$NOCTRA_HOME/themes/$name.sh"
      theme_ansi
      # shellcheck disable=SC2086
      _ptyxis_palette "Noctra $(theme_title "$name")" $ANSI
    ) >"$file.tmp" || return 1
    if [ "$(cat "$file.tmp")" = "$(cat "$file.palette" 2>/dev/null)" ]; then rm -f "$file.tmp"; else mv "$file.tmp" "$file.palette" || return 1; fi
  done
}

# Before its first start Ptyxis has no profile and would take ours as the default. It gets a plain one first.
_ptyxis_first() {
  local id
  case $(gsettings get "$PTYXIS_LIST" profile-uuids) in *"'"*) return 0 ;; esac
  id=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
  gsettings set "$PTYXIS_LIST" profile-uuids "['$id']" 2>/dev/null
  gsettings set "$PTYXIS_LIST" default-profile-uuid "$id" 2>/dev/null
}

_gnome_profile() { # title list profile 16 colours
  local title=$1 list=$2 profile=$3 palette='' color new key value
  shift 3
  _gnome_remember "$list" default "$GNOME_ID"
  for color in "$@"; do palette="$palette, '$color'"; done
  new=1
  ! _gnome_has "$list" list "$GNOME_ID" || new=0
  # What is no colour is set only once, so that changes by the user stay.
  [ "$new" = 0 ] || while read -r key value; do
    gsettings set "$profile" "$key" "$value" 2>/dev/null
  done <<EOF
visible-name Noctra
use-system-font false
font JetBrainsMono Nerd Font 12
cell-height-scale 1.1
cursor-shape ibeam
scrollback-lines 20000
EOF
  while read -r key value; do
    gsettings set "$profile" "$key" "$value" 2>/dev/null
  done <<EOF
use-theme-colors false
background-color $BG
foreground-color $FG
palette [${palette#, }]
cursor-colors-set true
cursor-background-color $ACCENT
cursor-foreground-color $BG
highlight-colors-set true
highlight-background-color $BG_SEL
highlight-foreground-color $FG
EOF
  _gnome_add "$list" list "$GNOME_ID" || warn "$(t gnome_failed "$title")"
}

# The colours are variables of the loaded theme.
gnome_render() { # theme 16 colours
  local name=$1 new
  shift
  if _gnome_there "$PTYXIS_LIST"; then
    _ptyxis_palettes || warn "$(t gnome_failed Ptyxis)"
    _ptyxis_first
    _gnome_remember "$PTYXIS_LIST" default-profile-uuid "$PTYXIS_ID"
    new=1
    ! _gnome_has "$PTYXIS_LIST" profile-uuids "$PTYXIS_ID" || new=0
    if [ "$new" = 1 ]; then
      gsettings set "$PTYXIS_PROFILE_PATH" label Noctra 2>/dev/null
      gsettings set "$PTYXIS_PROFILE_PATH" cell-height-scale 1.1 2>/dev/null
    fi
    gsettings set "$PTYXIS_PROFILE_PATH" palette "noctra-$name" 2>/dev/null
    _gnome_add "$PTYXIS_LIST" profile-uuids "$PTYXIS_ID" || warn "$(t gnome_failed Ptyxis)"
  fi
  if _gnome_there "$GNOME_LIST"; then _gnome_profile "GNOME Terminal" "$GNOME_LIST" "$GNOME_PROFILE" "$@"; fi
  if _gnome_there "$TILIX_LIST"; then _gnome_profile Tilix "$TILIX_LIST" "$TILIX_PROFILE" "$@"; fi
  return 0
}

PTYXIS_FONT='JetBrainsMono Nerd Font 12'

# Without a font with symbols the prompt shows boxes or tiny signs.
_ptyxis_font_ready() {
  local font
  if [ "$(gsettings get "$PTYXIS_LIST" use-system-font)" = true ]; then
    font=$(gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null) || font=
  else
    font=$(gsettings get "$PTYXIS_LIST" font-name)
  fi
  case $font in *'Nerd Font'* | *' NF'*) return 0 ;; *) return 1 ;; esac
}

# A running terminal does not find a font that was installed after its start and shows other signs instead.
gnome_old_fonts() { # name
  local process font now
  case $1 in
    Ptyxis)
      # Only with the font that Noctra installs.
      case $(gsettings get "$PTYXIS_LIST" use-system-font 2>/dev/null)$(gsettings get "$PTYXIS_LIST" font-name 2>/dev/null) in
        false*JetBrainsMono*) process=ptyxis ;;
        *) return 1 ;;
      esac
      ;;
    "GNOME Terminal") process=gnome-terminal- ;;
    *) return 1 ;;
  esac
  [ "$OS" = linux ] && real_home || return 1
  font=$(stat -c %Y "$(font_dir)/.version" 2>/dev/null) && now=$(date +%s) || return 1
  ps -u "$(id -u)" -o etimes=,comm= 2>/dev/null |
    awk -v name="$process" -v age=$((now - font)) '$2 == name && $1 > age { old = 1 } END { exit !old }'
}

# True if new tabs of this terminal look like Noctra.
gnome_active() { # name
  case $1 in
    Ptyxis) [ "$(gsettings get "$PTYXIS_LIST" default-profile-uuid)" = "'$PTYXIS_ID'" ] && _ptyxis_font_ready ;;
    "GNOME Terminal") [ "$(gsettings get "$GNOME_LIST" default)" = "'$GNOME_ID'" ] ;;
    Tilix) [ "$(gsettings get "$TILIX_LIST" default)" = "'$GNOME_ID'" ] ;;
  esac
}

# Makes the profile the default. What was set before is kept for the uninstall.
gnome_activate() { # name
  local list
  case $1 in
    Ptyxis)
      _gnome_has "$PTYXIS_LIST" profile-uuids "$PTYXIS_ID" || return 1
      _gnome_remember "$PTYXIS_LIST" default-profile-uuid "$PTYXIS_ID"
      gsettings set "$PTYXIS_LIST" default-profile-uuid "$PTYXIS_ID" 2>/dev/null
      if ! _ptyxis_font_ready && [ -f "$(font_dir)/.version" ]; then
        # Our own font is no choice of the user, so a second run keeps what is remembered.
        if [ ! -e "$NOCTRA_STATE/$PTYXIS_LIST.font" ] || [ "$(gsettings get "$PTYXIS_LIST" font-name)" != "'$PTYXIS_FONT'" ]; then
          mkdir -p "$NOCTRA_STATE" && {
            gsettings get "$PTYXIS_LIST" use-system-font
            gsettings get "$PTYXIS_LIST" font-name | sed "s/^'//;s/'\$//"
          } >"$NOCTRA_STATE/$PTYXIS_LIST.font"
        fi
        gsettings set "$PTYXIS_LIST" font-name "$PTYXIS_FONT" 2>/dev/null
        gsettings set "$PTYXIS_LIST" use-system-font false 2>/dev/null
      fi
      ;;
    "GNOME Terminal" | Tilix)
      list=$GNOME_LIST
      [ "$1" != Tilix ] || list=$TILIX_LIST
      _gnome_has "$list" list "$GNOME_ID" || return 1
      _gnome_remember "$list" default "$GNOME_ID"
      gsettings set "$list" default "$GNOME_ID" 2>/dev/null
      ;;
  esac
  gnome_active "$1"
}

_ptyxis_font_back() {
  local file=$NOCTRA_STATE/$PTYXIS_LIST.font system font
  [ -r "$file" ] || return 0
  # Another font chosen in the meantime stays.
  if [ "$(gsettings get "$PTYXIS_LIST" font-name)" = "'$PTYXIS_FONT'" ]; then
    { read -r system && read -r font; } <"$file" || return 0
    gsettings set "$PTYXIS_LIST" font-name "$font" 2>/dev/null
    case $system in true | false) gsettings set "$PTYXIS_LIST" use-system-font "$system" 2>/dev/null ;; esac
  fi
  rm -f "$file"
}

gnome_remove() {
  if _gnome_there "$PTYXIS_LIST"; then
    _ptyxis_font_back
    if _gnome_drop "$PTYXIS_LIST" profile-uuids default-profile-uuid "$PTYXIS_ID" "$PTYXIS_PROFILE_PATH"; then
      rm -f "$PTYXIS_PALETTES"/noctra-*.palette
    else
      warn "$(t gnome_left Ptyxis)"
    fi
  fi
  if _gnome_there "$GNOME_LIST"; then
    _gnome_drop "$GNOME_LIST" list default "$GNOME_ID" "$GNOME_PROFILE" || warn "$(t gnome_left "GNOME Terminal")"
  fi
  if _gnome_there "$TILIX_LIST"; then
    _gnome_drop "$TILIX_LIST" list default "$GNOME_ID" "$TILIX_PROFILE" || warn "$(t gnome_left Tilix)"
  fi
}
