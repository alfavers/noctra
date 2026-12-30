# shellcheck shell=bash
# Terminal.app of macOS. Its profiles are imported by opening a file. Every theme is a profile of its own.
#
# It shows the colours correctly from macOS 26 (Darwin 25) on, older versions only know 256 of them.

_apple_name() { printf 'Noctra %s' "$(theme_title "$1")"; }

# The colours are variables of the loaded theme.
apple_render() { # theme 16 colours
  local name theme=$1
  # Without the developer tools, python3 of macOS is only a placeholder.
  [ "$OS" = macos ] && python3 -c '' 2>/dev/null || return 0
  name=$(_apple_name "$1")
  shift
  if python3 "$NOCTRA_HOME/config/terminal-app/profile.py" "$name" "$BG" "$FG" "$ACCENT" "$BG_SEL" "$@" >"$THEME_DIR/profile.tmp"; then
    cmp -s "$THEME_DIR/profile.tmp" "$THEME_DIR/$name.terminal" || apple_forget "$theme"
    mv "$THEME_DIR/profile.tmp" "$THEME_DIR/$name.terminal"
  else
    rm -f "$THEME_DIR/profile.tmp"
    warn "$(t terminal_apple_failed)"
  fi
}

apple_file() { printf '%s' "$THEME_DIR/$(_apple_name "$(conf_get theme night)").terminal"; }

_apple_default() { defaults read com.apple.Terminal "$1 Window Settings" 2>/dev/null; }

apple_active() { case $(_apple_default Default) in 'Noctra '*) return 0 ;; *) return 1 ;; esac; }

apple_activate() {
  local before startup file
  file=$(apple_file)
  [ -f "$file" ] || return 1
  before=$(_apple_default Default) || before=
  startup=$(_apple_default Startup) || startup=
  if ! apple_active; then
    mkdir -p "$NOCTRA_STATE" && printf '%s\n' "$before" "$startup" >"$NOCTRA_STATE/apple.default" || return 1
  fi
  # Opening the file is the only way to load a profile. It opens a window with it.
  osascript - "$(_apple_name "$(conf_get theme night)")" "$file" >/dev/null 2>&1 <<'EOF'
on run {wanted, profileFile}
  tell application "Terminal" to set known to exists settings set wanted
  if not known then do shell script "open -a Terminal " & quoted form of profileFile
  tell application "Terminal"
    repeat 50 times
      if exists settings set wanted then exit repeat
      delay 0.1
    end repeat
    set default settings to settings set wanted
    set startup settings to settings set wanted
  end tell
end run
EOF
}

_apple_back() {
  local before='' startup='' file=$NOCTRA_STATE/apple.default
  [ -r "$file" ] && real_home && apple_active || return 0
  { read -r before && read -r startup; } <"$file" || true
  [ -n "$before" ] || return 0
  # From another program macOS would ask for a permission first.
  if [ "$(terminal_name)" = Terminal.app ] && osascript - "$before" "${startup:-$before}" >/dev/null 2>&1 <<'EOF'
on run {oldDefault, oldStartup}
  tell application "Terminal"
    set default settings to settings set oldDefault
    set startup settings to settings set oldStartup
  end tell
end run
EOF
  then
    rm -f "$file"
  else
    warn "$(t terminal_apple_default "$before")"
  fi
}

apple_remove() {
  [ "$OS" = macos ] || return 0
  _apple_back
  info "$(t terminal_apple_left)"
}

# Inside of Terminal.app the installer offers to do it.
apple_hint() {
  if [ "$(terminal_name)" = Terminal.app ] && apple_ready && real_home; then return 0; fi
  [ "$OS" = macos ] && [ -f "$THEME_DIR/$(_apple_name "$1").terminal" ] || return 0
  info "$(t terminal_apple "open \"$THEME_DIR/$(_apple_name "$1").terminal\"")"
}

apple_ready() {
  local version
  version=$(uname -r)
  [ "${version%%.*}" -ge 25 ]
}

# The profile of a theme of the user is out of date now, if there was one.
apple_forget() { # theme
  local name
  name=$THEME_DIR/$(_apple_name "$1")
  if theme_is_own "$1" && [ -f "$name.terminal" ]; then : >"$name.changed"; fi
}

# Takes a profile out and loads it again. Windows that used it fall back to the default one, so they get it back afterwards.
_apple_reload() { # profile file
  osascript - "$1" "$2" >/dev/null 2>&1 <<'EOF'
on run {wanted, profileFile}
  tell application "Terminal"
    set wasDefault to (name of default settings) is wanted
    set wasStartup to (name of startup settings) is wanted
    set used to {}
    repeat with w in windows
      try
        repeat with i from 1 to count of tabs of w
          if (name of current settings of tab i of w) is wanted then set end of used to {id of w, i}
        end repeat
      end try
    end repeat
    delete settings set wanted
  end tell
  do shell script "open -a Terminal " & quoted form of profileFile
  tell application "Terminal"
    repeat 50 times
      if exists settings set wanted then exit repeat
      delay 0.1
    end repeat
    repeat with one in used
      try
        set current settings of tab (item 2 of one) of window id (item 1 of one) to settings set wanted
      end try
    end repeat
    if wasDefault then set default settings to settings set wanted
    if wasStartup then set startup settings to settings set wanted
  end tell
end run
EOF
}

# A profile that Terminal has read once keeps its colours until it is loaded again.
apple_stale() { # theme, in Terminal.app
  local name
  name=$(_apple_name "$1")
  [ -f "$THEME_DIR/$name.changed" ] || return 0
  # In the background nobody could answer or read anything.
  [ "$NOCTRA_YES" = 1 ] || { [ -t 0 ] && [ -t 1 ]; } || return 0
  rm -f "$THEME_DIR/$name.changed"
  if defaults read com.apple.Terminal 'Window Settings' 2>/dev/null | grep -F "\"$name\"" >/dev/null; then
    if confirm "$(t theme_apple_ask "$name")" && _apple_reload "$name" "$THEME_DIR/$name.terminal"; then return 0; fi
    info "$(t theme_apple "$name" "open \"$THEME_DIR/$name.terminal\"")"
  fi
}

# Windows that already use a profile of Noctra follow the theme, all others stay as they are.
apple_switch() { # theme
  local name file
  [ "$OS" = macos ] && [ "$(terminal_name)" = Terminal.app ] && has osascript && real_home || return 0
  name=$(_apple_name "$1")
  file="$THEME_DIR/$name.terminal"
  [ -f "$file" ] || return 0
  apple_stale "$1"
  # Values are arguments and never part of the script.
  osascript - "$name" >/dev/null 2>&1 <<'EOF' || warn "$(t terminal_apple "open \"$file\"")"
on run {wanted}
  tell application "Terminal"
    set matching to {}
    repeat with w in windows
      try
        repeat with oneTab in tabs of w
          if (name of current settings of oneTab) starts with "Noctra " then set end of matching to contents of oneTab
        end repeat
      end try
    end repeat
    set isDefault to ((name of default settings) starts with "Noctra ")
    if (count of matching) is 0 and not isDefault then return
    -- Loading it here would open another window, so the user is told how.
    if not (exists settings set wanted) then error "missing"
    repeat with oneTab in matching
      set current settings of oneTab to settings set wanted
    end repeat
    if isDefault then
      set default settings to settings set wanted
      set startup settings to settings set wanted
    end if
  end tell
end run
EOF
}
