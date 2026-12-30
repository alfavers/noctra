# shellcheck shell=bash disable=SC1003
# Notification at the end of a long command. The shell decides when, see config/zsh/notify.zsh. This part looks whether the user sees the
# window anyway and delivers it: on this computer through the desktop, over SSH through the terminal, which shows it where the user sits.

NOTIFY_AFTER=20

_notify_remote() {
  # A tmux session outlives its connection, so it is asked for the current one.
  if [ -n "${TMUX:-}" ]; then
    case $(tmux show-environment SSH_CONNECTION 2>/dev/null) in SSH_CONNECTION=*) return 0 ;; *) return 1 ;; esac
  fi
  [ -n "${SSH_CONNECTION:-}" ]
}

_notify_seen() { # who
  local front
  case $1 in
    tmux)
      # The pane is in front, and one of the windows that show it has the focus.
      [ "$(tmux display-message -p -t "${TMUX_PANE:-}" '#{pane_active}#{window_active}' 2>/dev/null)" = 11 ] &&
        tmux list-clients -t "${TMUX_PANE:-}" -F ',#{client_flags},' 2>/dev/null | grep ',focused,' >/dev/null
      ;;
    unknown)
      # Not every terminal answers. macOS knows at least which program is in front.
      [ "$OS" = macos ] && [ -n "${__CFBundleIdentifier:-}" ] && ! _notify_remote || return 1
      front=$(lsappinfo info -only bundleid "$(lsappinfo front 2>/dev/null)" 2>/dev/null) || return 1
      case $front in *"\"$__CFBundleIdentifier\""*) return 0 ;; *) return 1 ;; esac
      ;;
    *) return 1 ;;
  esac
}

# Terminals know different requests for this. One that knows none of them ignores it.
_notify_request() { # terminal title text when
  case $1 in
    xterm-kitty) printf '\e]99;i=noctra:d=0:o=%s;%s\e\\\e]99;i=noctra:d=1:p=body:o=%s;%s\e\\' "$4" "$2" "$4" "$3" ;;
    foot*) printf '\e]777;notify;%s;%s\e\\' "$2" "$3" ;;
    *) printf '\e]9;%s – %s\a' "$2" "$3" ;;
  esac
  # The bell marks the tab in terminals without notifications.
  [ -z "${WT_SESSION:-}" ] || printf '\a'
}

_notify_terminal() { # title text [always]
  local clients tty term sent=1
  if [ -z "${TMUX:-}" ]; then
    { _notify_request "${TERM:-}" "$1" "$2" "${3:-unfocused}" >"${NOCTRA_TTY:-/dev/tty}"; } 2>/dev/null
    return
  fi
  # tmux passes such requests on only from the window in front, so they go directly to the terminals that show this session.
  clients=$(tmux list-clients -t "${TMUX_PANE:-}" -F '#{client_tty} #{client_termname}' 2>/dev/null) || return 1
  while read -r tty term; do
    case $tty in /dev/*) ;; *) continue ;; esac
    # The terminal may be in front with another window of tmux. That nobody sees this one is known already.
    { _notify_request "$term" "$1" "$2" always >"$tty"; } 2>/dev/null && sent=0
  done <<EOF
$clients
EOF
  return $sent
}

_notify_deliver() { # who title text icon [always]
  if [ "$1" != kitty ] && ! _notify_remote; then
    if [ "$OS" = macos ]; then
      # The text is an argument and never part of the script.
      osascript -e 'on run {a, b}' -e 'display notification b with title a' -e 'end run' "$2" "$3" >/dev/null 2>&1 && return 0
    elif has notify-send; then
      notify-send --app-name=Noctra --icon="$4" -- "$2" "$3" >/dev/null 2>&1 && return 0
    fi
  fi
  _notify_terminal "$2" "$3" "${5:-}"
}

_notify_time() { # seconds
  if [ "$1" -ge 3600 ]; then
    printf '%d:%02d h' $(($1 / 3600)) $(($1 % 3600 / 60))
  elif [ "$1" -ge 60 ]; then
    printf '%d:%02d min' $(($1 / 60)) $(($1 % 60))
  else
    printf '%d s' "$1"
  fi
}

notify_command() { # who exit-code seconds words
  local name=$4 time
  ! _notify_seen "$1" || return 0
  [ -n "$name" ] || name=$(t notify_command)
  time=$(_notify_time "$3")
  if [ "$2" -eq 0 ]; then
    _notify_deliver "$1" "✓ $name" "$(t notify_done "$time")" utilities-terminal
  else
    _notify_deliver "$1" "✗ $name" "$(t notify_failed "$time" "$2")" dialog-error
  fi
}

cmd_notify() { # [on|off|toggle|seconds|test]
  local state after wanted=${1:-}
  state=$(conf_get notify on) after=$(conf_get notify_after "$NOTIFY_AFTER")
  [ $# -le 1 ] || wanted=wrong
  if matches "$wanted" '^[0-9]{1,5}$'; then
    wanted=$((10#$wanted))
    if [ "$wanted" -lt 5 ] || [ "$wanted" -gt 86400 ]; then wanted=wrong; fi
  else
    case $wanted in [0-9]*) wanted=wrong ;; esac
  fi
  case $wanted in
    '')
      if [ "$state" = off ]; then t notify_off; else t notify_on "$after"; fi
      echo
      return 0
      ;;
    toggle) if [ "$state" = off ]; then wanted=on; else wanted=off; fi ;;
    on | off) ;;
    test)
      _notify_deliver '' "✓ Noctra" "$(t notify_test)" utilities-terminal always || {
        err "$(t notify_none)"
        return 1
      }
      ok "$(t notify_sent)"
      return 0
      ;;
    [0-9]*)
      conf_set notify_after "$wanted"
      after=$wanted wanted=on
      ;;
    *)
      err "$(t notify_usage)"
      return 2
      ;;
  esac
  conf_set notify "$wanted"
  if [ "$wanted" = off ]; then ok "$(t notify_off)"; else ok "$(t notify_on "$after")"; fi
}
