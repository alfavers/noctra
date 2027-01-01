# shellcheck shell=bash
# AI agent: choice of the provider. The agent itself is agent/noctra_agent.py.

AI_PROVIDERS='claude openai mistral ollama claude-code'

_agent() { NOCTRA_LANG=$NOCTRA_LANG python3 -E "$NOCTRA_HOME/agent/noctra_agent.py" "$@"; }

ai_label() {
  local host=
  case $1 in
    claude) echo 'Claude (Anthropic API)' ;;
    openai) echo 'OpenAI' ;;
    mistral) echo 'Mistral' ;;
    ollama)
      # Another computer must never be called this one.
      [ -z "${OLLAMA_HOST:-}${NOCTRA_AI_URL:-}" ] || host=$(_agent elsewhere ollama 2>/dev/null) || host='?'
      if [ -n "$host" ]; then t ai_ollama_at "$host"; else t ai_ollama; fi
      ;;
    claude-code) t ai_claude_code ;;
  esac
}

ai_provider() { conf_get ai_provider; }
ai_model() { conf_get "ai_model_$1"; }

ai_setup() { # [provider]
  local provider=${1:-} item model
  if [ -z "$provider" ]; then
    if [ ! -t 0 ] || ! has fzf; then
      err "$(t ai_setup_usage)"
      return 2
    fi
    provider=$(for item in $AI_PROVIDERS; do printf '%s\t%s\n' "$item" "$(ai_label "$item")"; done |
      pick "$(t menu_ai)" "$(t pick_hint)") || return 0
  fi
  if ! printf '%s\n' "$AI_PROVIDERS" | tr ' ' '\n' | in_list "$provider"; then
    err "$(t ai_setup_usage)"
    return 2
  fi
  if [ "$provider" = claude-code ]; then
    has claude || {
      err "$(t ai_no_claude_code)"
      return 1
    }
  else
    [ "$provider" = ollama ] || _agent has-key "$provider" || _agent key "$provider" || return 1
    # Ollama has no key that could be checked, so the list of models shows whether it is ready.
    if [ "$provider" = ollama ] || { [ -t 0 ] && has fzf; }; then
      model=$(_agent models "$provider") || return 1
    fi
    if [ -t 0 ] && has fzf; then
      model=$(printf '%s\n' "$model" | awk '{ print $0 "\t" $0 }' | pick "$(t ai_pick_model)" "$(t pick_hint)") || return 0
      conf_set "ai_model_$provider" "$model"
    elif [ "$provider" = ollama ] && ! printf '%s\n' "$model" | in_list "$(ai_model ollama)"; then
      conf_set ai_model_ollama "${model%%$'\n'*}"
    fi
  fi
  conf_set ai_provider "$provider"
  ok "$(t ai_ready "$(ai_label "$provider")" "$(ai_model "$provider")")"
}

cmd_ai() {
  local provider words
  if [ "${1:-}" = side ]; then
    ai_side_toggle
    return
  fi
  has python3 || {
    err "$(t ai_no_python)"
    return 1
  }
  case ${1:-} in
    setup)
      ai_setup "${2:-}"
      return
      ;;
    forget)
      for provider in claude openai mistral; do _agent forget "$provider"; done
      ok "$(t ai_forgotten)"
      return 0
      ;;
    until)
      words=${2:-}
      if [ -z "${words//[[:space:]]/}" ]; then
        err "$(t ai_until_usage)"
        return 2
      fi
      ;;
  esac
  provider=$(ai_provider)
  if [ -z "$provider" ]; then
    ai_setup || return
    provider=$(ai_provider)
    [ -n "$provider" ] || return 0
  fi
  if [ "${1:-}" = until ]; then
    shift
    if [ "$provider" = claude-code ]; then
      err "$(t ai_until_claude_code)"
      return 1
    fi
    _agent until "$provider" "$(ai_model "$provider")" "$@"
    return
  fi
  if [ "$provider" = claude-code ]; then
    # No agent gets the variables of the project.
    export NOCTRA_ENV=0
    exec claude "$@"
  fi
  _agent chat "$provider" "$(ai_model "$provider")" "$@"
}

# Side panel: the agent runs in a tmux server of its own, one session per project. The panel is only
# a client, so closing it does not stop the agent.
ai_side() { # [dir]
  local root name
  root=$(cd "${1:-.}" && pwd -P) || return
  name=$root
  while [ -n "$name" ] && [ ! -e "$name/.git" ]; do name=${name%/*}; done
  root=${name:-$root}
  cd "$root" || return
  # An error stays readable until a key is pressed. If the panel is closed instead, the next one starts anew.
  # shellcheck disable=SC2016
  set -- bash -c '"$0" ai && exit
    [ -z "${TMUX:-}" ] || tmux set-hook -t "$TMUX_PANE" client-detached "kill-session -t $TMUX_PANE"
    printf "\n  %s" "$1"
    read -rsn 1' "$NOCTRA_HOME/bin/noctra" "$(t press_key)"
  if has tmux; then
    # tmux expands #( ) in names, even if they come from a folder. The theme may be newer than the server.
    name=$(project_session "$root")
    set -- env -u TMUX tmux -L noctra-ai -f "$NOCTRA_HOME/config/tmux/side.conf" \
      new-session -A -s "${name//\#/##}" "$@" \; source-file -q "$THEME_DIR/tmux.conf"
  fi
  exec "$@"
}

# The shell on the left, the panel on the right, for terminals that cannot split a tab themselves.
_side_split() {
  local file name=${PWD##*/}
  # A running tmux server has other variables than this shell. A private file hands them over, never the command line.
  file=$(mktemp "${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/noctra.XXXXXX") || return 1
  (
    unset TMUX TMUX_PANE TERM TERM_PROGRAM TERM_PROGRAM_VERSION
    export -p
  ) >"$file"
  # tmux takes the folder from here. Only the panel ends with the shell, other windows of the session stay.
  # shellcheck disable=SC2016
  tmux new-session -s "${name//[!A-Za-z0-9_-]/_}-$$" bash -c '. "$1"; rm -f "$1"
    # The shell starts when the window has its final width.
    for i in $(seq 35); do [ "$(tmux list-panes | wc -l)" -lt 2 ] || break; sleep 0.02; done
    # Whoever switched the greeting off does not get it here either.
    [ "${NOCTRA_WELCOME:-1}" = 0 ] || export NOCTRA_WELCOME=panel
    "${SHELL:-sh}"
    for pane in $(tmux list-panes -s -f "#{@noctra_side}" -F "#{pane_id}"); do tmux kill-pane -t "$pane"; done' side "$file" \; \
    set-option status off \; set-option destroy-unattached on \; set-option detach-on-destroy on \; \
    split-window -h -f -l 38% -c '#{session_path}' "$NOCTRA_HOME/bin/noctra" _side \; set-option -p @noctra_side 1 >/dev/null || {
      rm -f "$file"
      ai_side
    }
}

ai_side_toggle() {
  local pane panes size=38% columns
  if [ -z "${TMUX:-}" ]; then
    columns=$(stty size 2>/dev/null | cut -d' ' -f2) || columns=
    # In a wide window a split needs tmux. It ends with the shell or the window, the agent has a server of its own.
    if [ -t 0 ] && [ -t 1 ] && has tmux && [ "${columns:-80}" -ge 110 ]; then _side_split; else ai_side; fi
    return
  fi
  # Inside the panel itself.
  if [[ ${TMUX%%,*} == */noctra-ai ]]; then
    tmux detach-client
    return
  fi
  panes=$(tmux list-panes -t "${TMUX_PANE:-}" -f '#{@noctra_side}' -F '#{pane_id}')
  if [ -n "$panes" ]; then
    for pane in $panes; do tmux kill-pane -t "$pane"; done
    return
  fi
  [ "$(tmux display-message -p -t "${TMUX_PANE:-}" '#{window_width}')" -ge 110 ] || size=50%
  tmux split-window -h -f -l "$size" -t "${TMUX_PANE:-}" -c '#{pane_current_path}' \
    "$NOCTRA_HOME/bin/noctra" _side \; set-option -p @noctra_side 1
}

# Single answers without tools. Input comes from stdin.
ai_once() { # command|commit
  local provider
  provider=$(ai_provider)
  if [ -z "$provider" ]; then
    err "$(t ai_not_ready)"
    return 1
  fi
  _agent "$1" "$provider" "$(ai_model "$provider")"
}
