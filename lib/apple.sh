# shellcheck shell=bash
# Terminal.app of macOS. Its profiles are imported by opening a file. Every theme is a profile of its own.
#
# It shows the colours correctly from macOS 26 (Darwin 25) on, older versions only know 256 of them.

_apple_name() { printf 'Noctra %s' "$(theme_title "$1")"; }

# The colours are variables of the loaded theme.
apple_render() { # theme 16 colours
  local name
  # Without the developer tools, python3 of macOS is only a placeholder.
  [ "$OS" = macos ] && python3 -c '' 2>/dev/null || return 0
  name=$(_apple_name "$1")
  shift
  if python3 "$NOCTRA_HOME/config/terminal-app/profile.py" "$name" "$BG" "$FG" "$ACCENT" "$BG_SEL" "$@" >"$THEME_DIR/profile.tmp"; then
    mv "$THEME_DIR/profile.tmp" "$THEME_DIR/$name.terminal"
  else
    rm -f "$THEME_DIR/profile.tmp"
    warn "$(t terminal_apple_failed)"
  fi
}

apple_remove() {
  [ "$OS" != macos ] || info "$(t terminal_apple_left)"
}

apple_hint() {
  [ "$OS" = macos ] && [ -f "$THEME_DIR/$(_apple_name "$1").terminal" ] || return 0
  info "$(t terminal_apple "open \"$THEME_DIR/$(_apple_name "$1").terminal\"")"
}

apple_ready() {
  local version
  version=$(uname -r)
  [ "${version%%.*}" -ge 25 ]
}

# Windows that already use a profile of Noctra follow the theme, all others stay as they are.
apple_switch() { # theme
  local name file
  [ "$OS" = macos ] && [ "$(terminal_name)" = Terminal.app ] && has osascript || return 0
  name=$(_apple_name "$1")
  file="$THEME_DIR/$name.terminal"
  [ -f "$file" ] || return 0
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
