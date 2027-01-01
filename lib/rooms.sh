# shellcheck shell=bash
# A floating terminal that stays, notes for each project, and the workspaces after a restart of the computer.

# tmux starts it with its bar. Places only, see gadgets/rooms.py.
rooms_render() { # folder
  local program
  gadgets_python && [ "$(conf_get workspaces)" != off ] || return 0
  program=$(printf '%s' "$NOCTRA_HOME/gadgets/rooms-save.sh" | sed 's/[\\"$]/\\&/g')
  # The path goes through a variable, as in gadgets_render.
  cat >>"$1/tmux.conf" <<EOF
set-environment -g NOCTRA_ROOMS "$program"
set -ga status-right "#(sh \"\\\$NOCTRA_ROOMS\")"
EOF
}

cmd_workspace() { # [restore [number]|on|off|forget]
  _gadgets_need || return
  case $#:${1:-} in
    1:on | 1:off)
      conf_set workspaces "$1"
      theme_alone theme_refresh
      ok "$(t "rooms_$1")"
      ;;
    *)
      if [ "${1:-}" = restore ]; then
        has tmux || {
          err "$(t remote_missing tmux)"
          return 1
        }
      fi
      _gadget workspace "$@"
      ;;
  esac
}

# One for each session. It goes on while it is hidden, and the same keys show and hide it.
cmd_float() {
  local session name
  has tmux || {
    err "$(t remote_missing tmux)"
    return 1
  }
  session=main
  if [ -n "${TMUX:-}" ]; then
    # In a popup there is no pane that could be asked, but the variable names the session.
    session=$(tmux display-message -p -t "\$${TMUX##*,}:" '#{session_name}' 2>/dev/null) || session=main
  fi
  case $session in
    float-*)
      tmux detach-client
      return 0
      ;;
  esac
  name=float-$(printf '%s' "$session" | tr '#' _)
  if ! tmux has-session -t "=$name" 2>/dev/null; then
    # It starts in this folder anyway. As an argument tmux would run what stands in #( ) of its name.
    tmux new-session -d -s "$name" || return 1
    tmux set-option -t "=$name:" @noctra_passing 1
    tmux set-option -t "=$name:" status off
    # Without this the end of its shell would show the next session in the small window.
    tmux set-option -t "=$name:" detach-on-destroy on
  fi
  # A tmux inside of tmux, on purpose. Without the variable it has to be told which server is meant.
  if [ -n "${TMUX:-}" ]; then
    session=${TMUX%,*,*}
    TMUX='' tmux -S "$session" attach-session -t "=$name"
  else
    tmux attach-session -t "=$name"
  fi
}

_note_file() {
  local root name=general
  if root=$(git rev-parse --show-toplevel 2>/dev/null) && [ "$root" != "$HOME" ]; then
    name=$(project_session "$(cd "$root" && pwd -P)")
  fi
  printf '%s/noctra/notes/%s.md' "${XDG_DATA_HOME:-$HOME/.local/share}" "$name"
}

cmd_note() { # [words...|show]
  local file title
  file=$(_note_file)
  if [ "$#" -eq 1 ] && [ "$1" = show ]; then
    if [ ! -s "$file" ]; then
      t note_none
      echo
    elif [ -t 1 ] && has bat; then
      bat --style=plain --paging=never --language=md -- "$file"
    else
      cat -- "$file"
    fi
    return
  fi
  (
    umask 077
    mkdir -p "${file%/*}"
    if [ ! -e "$file" ]; then
      title=$(basename "$file" .md)
      [ "$title" = general ] || title=${title%-*}
      printf '# %s\n\n' "$title" >"$file"
    fi
  ) || return 1
  if [ "$#" -gt 0 ]; then
    # On a line of its own, also if somebody removed the end of the last one.
    [ -z "$(tail -c 1 -- "$file")" ] || echo >>"$file"
    printf -- '- %s\n' "$(printf '%s' "$*" | tr -d '[:cntrl:]')" >>"$file"
    ok "$(t note_added)"
    return
  fi
  # The variable may hold options.
  # shellcheck disable=SC2086
  ${VISUAL:-${EDITOR:-nvim}} "$file"
}
