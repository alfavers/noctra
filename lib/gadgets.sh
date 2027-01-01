# shellcheck shell=bash
# Gadgets: dashboard, values in the bar of tmux and in the greeting, focus timer, tasks. The work is done in gadgets/*.py.

# On a new Mac /usr/bin/python3 is only a window that offers to install the developer tools.
gadgets_python() {
  has python3 || return 1
  [ "$OS" != macos ] || [ "$(command -v python3)" != /usr/bin/python3 ] || xcode-select -p >/dev/null 2>&1
}

_gadget() { NOCTRA_LANG=$NOCTRA_LANG python3 "$NOCTRA_HOME/gadgets/noctra_gadgets.py" "$@"; }

_gadgets_need() {
  gadgets_python || {
    err "$(t gadgets_python)"
    return 1
  }
}

gadgets_in_bar() { [ "$(conf_get gadgets)" != off ] && [ "$(conf_get gadgets_bar)" != off ] && gadgets_python; }

# The bar asks every few seconds. The program answers within a few hundredths of a second and does slow things in the background.
gadgets_render() { # folder
  _saver_render "$1"
  if gadgets_in_bar; then _bar_render "$1"; fi
  rooms_render "$1"
}

_bar_render() { # folder
  local program
  # tmux would read a bracket or a percent sign of the folder as its own, so the path takes the way through a variable.
  # The shell of the bar replaces it. tmux must not: while it reads this file, it does not know the variable yet.
  program=$(printf '%s' "$NOCTRA_HOME/gadgets/noctra_gadgets.py" | sed 's/[\\"$]/\\&/g')
  cat >>"$1/tmux.conf" <<EOF
set-environment -g NOCTRA_GADGETS "$program"
set -g status-interval 5
set -g status-right-length 140
set -g status-right "#{?client_prefix,#[fg=$BG]#[bg=$ORANGE] PREFIX #[default] ,}#(python3 \"\\\$NOCTRA_GADGETS\" bar #{client_width})#[fg=$FG_DIM]%H:%M "
EOF
}

_gadgets_city() { # name
  local found choice
  if [ "$1" = off ]; then
    _gadget place ''
    ok "$(t wx_place_off)"
    return 0
  fi
  found=$(_gadget places "$1") || {
    err "$(t wx_offline)"
    return 1
  }
  if [ -z "$found" ]; then
    err "$(t wx_place_none "$(printf '%s' "$1" | tr -d '[:cntrl:]')")"
    return 1
  fi
  choice=${found%%$'\t'*}
  if [ "$found" != "${found%%$'\n'*}" ] && has fzf && [ -t 0 ] && [ -t 1 ]; then
    choice=$(printf '%s\n' "$found" | pick "$(t g_weather)" "$(t pick_hint)" --ansi) || return 0
  fi
  _gadget place "$choice"
  if [ -z "$(conf_get weather_unit)" ]; then
    case ${LC_ALL:-${LC_MEASUREMENT:-${LANG:-}}} in en_US*) conf_set weather_unit f ;; esac
  fi
  ok "$(t wx_place "${choice#*;*;}")"
  printf '    %s%s%s\n' "$C_DIM" "$(t wx_privacy)" "$C_RESET"
}

gadgets_pick() {
  local self before
  self=$(printf '%q' "$NOCTRA_HOME/bin/noctra")
  before=$(gadgets_in_bar && echo on) || true
  _gadget items | pick "$(t menu_gadgets)" "$(t gadgets_hint)" --ansi --no-input --preview "$self _gadget preview {1}" \
    --preview-window 'right,62%,border-left,<50(down,60%,border-top)' \
    --bind "enter:execute-silent($self _gadget toggle {1})+reload-sync($self _gadget items)" \
    --bind "space:execute-silent($self _gadget toggle {1})+reload-sync($self _gadget items)" >/dev/null || true
  [ "$before" = "$(gadgets_in_bar && echo on)" ] || theme_alone theme_refresh
}

cmd_gadgets() {
  _gadgets_need || return
  local what=${1:-}
  [ $# -eq 0 ] || shift
  case $what:$# in
    :0)
      if has fzf && [ -t 0 ] && [ -t 1 ]; then gadgets_pick; else _gadget list; fi
      return
      ;;
    list:0) ;;
    on:0 | off:0) conf_set gadgets "$what" ;;
    on:* | off:*)
      _gadget switch "$what" "$@" || return
      [ "$what" = off ] || conf_set gadgets on
      ;;
    bar:1 | welcome:1)
      case $1 in
        on | off) conf_set "gadgets_$what" "$1" ;;
        *)
          err "$(t gadgets_usage)"
          return 2
          ;;
      esac
      ;;
    city:0)
      err "$(t gadgets_usage)"
      return 2
      ;;
    city:*)
      _gadgets_city "$*"
      return
      ;;
    quality:1)
      case $1 in
        auto | high | eco) conf_set gadgets_quality "$1" ;;
        *)
          err "$(t gadgets_usage)"
          return 2
          ;;
      esac
      ok "$(t "quality_$1")"
      return
      ;;
    unit:1)
      case $1 in
        c | f) conf_set weather_unit "$1" ;;
        *)
          err "$(t gadgets_usage)"
          return 2
          ;;
      esac
      return
      ;;
    world:*)
      _gadget world "$@"
      return
      ;;
    new:1 | test:1)
      _gadget "$what" "$1"
      return
      ;;
    *)
      err "$(t gadgets_usage)"
      return 2
      ;;
  esac
  [ "$what" = list ] || theme_alone theme_refresh
  _gadget list
}

# ── Scenes and the screensaver ───────────────────────────────────────
# tmux starts it when nobody typed for a while, and so does a shell outside of tmux that waits for a command.
_saver_render() { # folder
  local minutes program mine free usual=''
  minutes=$(conf_get saver)
  case $minutes in
    '') return 0 ;;
    *[!0-9]* | 0*) minutes=0 ;;
  esac
  [ "${#minutes}" -le 3 ] || minutes=999
  gadgets_python || minutes=0
  printf '%s\n' "$((minutes * 60))" >"$1/saver"
  # A lock of the user stays as it is, and the server of the AI panel never gets a screensaver.
  # shellcheck disable=SC2016
  mine='#{m:*/bin/noctra* scene --saver,#{lock-command}}'
  if [ "$minutes" -eq 0 ]; then
    cat >>"$1/tmux.conf" <<EOF
%if "$mine"
set -g lock-after-time 0
set -gu lock-command
%endif
EOF
    return
  fi
  # The preset differs between systems. An empty server of its own knows it, and ends at once.
  ! has tmux || usual=$(tmux -L "noctra-preset" -f /dev/null start-server \; show-options -gv lock-command 2>/dev/null) || usual=''
  case $usual in '' | *[!A-Za-z0-9\ ./_-]*) usual='lock -np' ;; esac
  free="#{&&:#{==:#{lock-after-time},0},#{==:#{lock-command},$usual}}"
  # Once for the shell that runs it, once for the quotes of tmux.
  program=$(printf '%s' "$NOCTRA_HOME/bin/noctra" | sed "s/'/'\\\\''/g; s/^/'/; s/\$/'/" | sed 's/[\\"$]/\\&/g')
  cat >>"$1/tmux.conf" <<EOF
%if "#{?#{m:*/noctra-ai,#{socket_path}},0,#{||:$mine,$free}}"
set -g lock-after-time $((minutes * 60))
set -g lock-command "$program scene --saver"
%endif
EOF
}

# The running tmux has a lock that is not from Noctra.
_saver_foreign() {
  local lock
  real_home && has tmux && tmux info >/dev/null 2>&1 || return 1
  lock=$(tmux show -gv lock-command 2>/dev/null) || return 1
  case $lock in *'/bin/noctra'*' scene --saver') return 1 ;; esac
}

cmd_scene() { # [name|random|list|saver [minutes|off]]
  _gadgets_need || return
  if [ "${1:-}" != saver ]; then
    _gadget scene "$@"
    return
  fi
  case $#:${2:-} in
    1:) ;;
    2:off) conf_set saver off ;;
    2:0* | 2:*[!0-9]* | 2:???? | 2:?????*)
      err "$(t scene_usage)"
      return 2
      ;;
    2:?*) conf_set saver "$2" ;;
    *)
      err "$(t scene_usage)"
      return 2
      ;;
  esac
  [ $# -eq 1 ] || theme_alone theme_refresh
  case $(conf_get saver off) in
    off) t saver_off ;;
    *)
      t saver_on "$(conf_get saver)"
      if _saver_foreign; then
        echo
        warn "$(t saver_foreign)"
        return 0
      fi
      ;;
  esac
  echo
}
