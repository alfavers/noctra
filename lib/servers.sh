# shellcheck shell=bash
# Several servers at once: side by side in tmux, one command for all, and what runs on a server.

# True if every name can only be a server. "-o…" would be an option of ssh.
_ssh_names() { # names...
  local name
  for name in "$@"; do
    case $name in
      '' | -* | *[[:space:][:cntrl:]]*)
        err "$(t ssh_bad_name "$(printf '%s' "$name" | tr -d '[:cntrl:]')")"
        return 2
        ;;
    esac
  done
}

# One line per chosen server.
ssh_pick() { # [fzf options...]
  ssh_hosts | awk '{ printf "%s\t\033[35m󰒋\033[0m  %s\n", $1, $1 }' | pick "$(t menu_ssh)" "$(t ssh_hint)" --ansi --marker '✓' "$@"
}

# Side by side in a window of tmux. Ctrl+A, then b types into all of them, and that is off at the beginning.
ssh_tiles() { # servers...
  local window name pane session='' failed='' colour words run
  has tmux || {
    err "$(t remote_missing tmux)"
    return 1
  }
  if [ -z "${TMUX:-}" ] && { [ ! -t 0 ] || [ ! -t 1 ]; }; then
    err "$(t ssh_usage)"
    return 2
  fi
  # 255 is ssh itself: the message has to stay readable. Everything else is the end of a normal shell.
  # shellcheck disable=SC2016
  run='"$1" ssh -- "$2"; [ $? -ne 255 ] || { printf "\n  %s" "$3"; read -r _; }'
  words=$(t ssh_closed)
  if [ -n "${TMUX:-}" ]; then
    window=$(tmux new-window -P -F '#{window_id} #{pane_id}' -n "󰒋 $#" sh -c "$run" noctra "$NOCTRA_HOME/bin/noctra" "$1" "$words") || return 1
  else
    session=servers-$$
    window=$(tmux new-session -d -P -F '#{window_id} #{pane_id}' -s "$session" -x "$(tput cols 2>/dev/null || echo 120)" -y "$(tput lines 2>/dev/null || echo 40)" \
      -n "󰒋 $#" sh -c "$run" noctra "$NOCTRA_HOME/bin/noctra" "$1" "$words") || return 1
  fi
  pane=${window#* } window=${window%% *}
  # No workspace to bring back later.
  [ -z "$session" ] || tmux set-option -t "=$session:" @noctra_passing 1
  theme_load "$(conf_get theme night)"
  colour="#{?pane_synchronized,$RED,$ACCENT}"
  # Also if somebody has it on for every window.
  tmux set-option -wq -t "$window" synchronize-panes off
  tmux set-option -wq -t "$window" pane-border-status top
  tmux set-option -wq -t "$window" pane-border-format " #{?pane_active,#[bold],}#[fg=$colour]#{?pane_synchronized,⇶ ,}#{@noctra_server}#[default] "
  tmux set-option -pq -t "$pane" @noctra_server "$1"
  shift
  for name in "$@"; do
    # Evenly laid out after each one, otherwise the next finds no room.
    if pane=$(tmux split-window -P -F '#{pane_id}' -t "$window" sh -c "$run" noctra "$NOCTRA_HOME/bin/noctra" "$name" "$words" 2>/dev/null); then
      tmux set-option -pq -t "$pane" @noctra_server "$name"
      tmux select-layout -t "$window" tiled >/dev/null
    else
      failed="$failed $name"
    fi
  done
  tmux select-pane -t "$window.{top-left}" 2>/dev/null || true
  if [ -n "$failed" ]; then
    warn "$(t ssh_no_room "${failed# }")"
    [ -z "$session" ] || sleep 2
  fi
  if [ -n "$session" ]; then
    tmux attach-session -t "=$session" && return 0
    tmux kill-session -t "=$session" 2>/dev/null || true
    return 1
  fi
  tmux display-message "$(t ssh_tiles_hint)"
}

# A command of ours takes the place of one from the configuration. IgnoreUnknown does not belong here: it would replace
# the one of the user, and then ssh refuses their configuration.
SSH_PLAIN=(-o RemoteCommand=none)

# Moves the output to the right. In a terminal no server can write over the lines of another one.
_ssh_indent() {
  if [ -t 1 ]; then
    LC_ALL=C awk '{
      gsub(/\033\[[0-9;:?<=>]*[ -\/]*[@-~]/, ""); gsub(/\302[\200-\237]/, ""); gsub(/[\001-\010\013-\037\177]/, "")
      print "  " $0
    }' "$1"
  else
    awk '{ print "  " $0 }' "$1"
  fi
}

# The same command on all servers at the same time. Nobody can answer a question there, so ssh asks none.
ssh_each() { # command servers...
  local command=$1 work name i=0 code bad=0 pids
  shift
  work=$(mktemp -d) || return 1
  pids=()
  # shellcheck disable=SC2064
  trap "rm -rf '$work'" EXIT
  trap 'kill "${pids[@]}" 2>/dev/null; exit 130' INT TERM HUP
  for name in "$@"; do
    i=$((i + 1))
    ssh "${SSH_PLAIN[@]}" -o BatchMode=yes -o ConnectTimeout=10 -- "$name" "$command" </dev/null >"$work/$i" 2>&1 &
    pids+=($!)
  done
  i=0
  for name in "$@"; do
    # In the order in which they were given, each one as soon as it is ready.
    code=0
    wait "${pids[$i]}" || code=$?
    i=$((i + 1))
    if [ "$code" -eq 0 ]; then
      printf '%s● %s%s\n' "$C_OK" "$name" "$C_RESET"
    else
      bad=$((bad + 1))
      printf '%s● %s%s %s%s%s\n' "$C_ERR" "$name" "$C_RESET" "$C_DIM" "$(t ssh_code "$code")" "$C_RESET"
    fi
    _ssh_indent "$work/$i"
  done
  rm -rf "$work"
  trap - EXIT INT TERM HUP
  [ "$bad" -eq 0 ]
}

# What a server tells about itself. Goes to the "sh" there through its input, so no login shell can misread it.
_ssh_look_script() {
  cat <<'EOF'
PATH=$PATH:/usr/local/bin:/opt/homebrew/bin:$HOME/.local/bin
load=$(cut -d ' ' -f 1 /proc/loadavg 2>/dev/null) || load=$(LC_ALL=C uptime | sed 's/.*averages*: *//; s/[ ,].*//')
echo "load ${load:-?} $(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null)"
awk '/^MemTotal/ { a = $2 } /^MemAvailable/ { b = $2 } END { if (a) printf "memory %d %d\n", (a - b) / 1024, a / 1024 }' /proc/meminfo 2>/dev/null
df -Pk / 2>/dev/null | awk 'NR == 2 { sub(/%/, "", $5); print "disk " $5 }'
cut -d . -f 1 /proc/uptime 2>/dev/null | sed 's/^/up /'
tmux list-sessions -F '#{session_windows} #{session_name}' 2>/dev/null | sed 's/^/tmux /'
screen -ls 2>/dev/null | awk '/^[ \t]+[0-9]+\./ { print "screen - " $1 }'
for engine in podman docker; do
  command -v "$engine" >/dev/null 2>&1 || continue
  [ "$engine" = podman ] || ! command -v podman >/dev/null 2>&1 || ! docker --version 2>/dev/null | grep -qi podman || continue
  "$engine" ps --format '{{.Image}} {{.Names}}' 2>/dev/null | sed "s/^/$engine /"
done
echo end
EOF
}

# The answer as a headline and a list. It comes from the server, so numbers have to be numbers and names harmless.
_ssh_look_head() { # answer
  printf '%s\n' "$1" | LC_ALL=C awk -v t_load="$(t ssh_load)" -v t_memory="$(t ssh_memory)" -v t_disk="$(t ssh_disk)" -v t_up="$(t ssh_up)" '
    function add(text) { line = line (line ? "  ·  " : "") text }
    $1 == "load" && $2 ~ /^[0-9]+([.][0-9]+)?$/ { add(t_load " " $2 ($3 ~ /^[0-9]+$/ ? " / " $3 : "")) }
    length($2) > 12 || length($3) > 12 { next }
    $1 == "memory" && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ { add(sprintf("%s %.1f / %.1f GB", t_memory, $2 / 1024, $3 / 1024)) }
    $1 == "disk" && $2 ~ /^[0-9]+$/ { add(t_disk " " $2 " %") }
    $1 == "up" && $2 ~ /^[0-9]+$/ { add(t_up " " int($2 / 86400) " d " int($2 % 86400 / 3600) " h") }
    END { print line }'
}

_ssh_look_list() { # answer
  printf '%s\n' "$1" | LC_ALL=C awk -v t_shell="$(t ssh_shell)" -v t_windows="$(t ssh_windows)" '
    BEGIN { good = "^[A-Za-z0-9_@%+.:/ -]+$"; printf "shell\t\033[35m󰆍\033[0m  \033[1m%s\033[0m\n", t_shell }
    { kind = $1; about = $2; name = $0; sub(/^[^ ]+ [^ ]+ /, "", name) }
    NF < 3 || name !~ good || name ~ /^-/ { next }
    kind == "tmux" && about ~ /^[0-9]+$/ { printf "tmux %s\t\033[36m\033[0m  \033[1m%s\033[0m  \033[2mtmux · %s\033[0m\n", name, name, t_windows " " about }
    kind == "screen" { printf "screen %s\t\033[36m\033[0m  \033[1m%s\033[0m  \033[2mscreen\033[0m\n", name, name }
    (kind == "podman" || kind == "docker") && NF == 3 {
      gsub(/[^A-Za-z0-9_.:\/@-]/, "", about)
      printf "%s %s\t\033[34m󰡨\033[0m  \033[1m%s\033[0m  \033[2m%s · %s\033[0m\n", kind, name, name, kind, about
    }'
}

_ssh_look_end() {
  ssh -O exit "${SSH_LOOK[@]}" 2>/dev/null || true
  rm -rf "$SSH_LOOK_DIR"
}

# Shows load, memory, sessions and containers of a server, and goes into what was chosen.
ssh_look() { # ssh arguments with one server
  local answer head choice kind name path code=0
  _ssh_is_login "$@" || {
    t ssh_usage
    echo
    return 2
  }
  # One login for the question and for the choice. The path has to be short, macOS allows 104 characters.
  SSH_LOOK_DIR=$(mktemp -d /tmp/noctra.XXXXXX) || return 1
  set -- "${SSH_PLAIN[@]}" -o ControlMaster=auto -o "ControlPath=$SSH_LOOK_DIR/%C" -o ControlPersist=30 "$@"
  SSH_LOOK=("$@")
  trap _ssh_look_end EXIT
  # The window was closed.
  trap 'exit 129' HUP TERM
  [ ! -t 1 ] || info "$(t ssh_looking)"
  answer=$(_ssh_look_script | ssh -T "$@" sh) || true
  case $answer in
    *$'\nend') ;;
    *)
      err "$(t ssh_no_answer)"
      return 1
      ;;
  esac
  head=$(_ssh_look_head "$answer")
  if ! has fzf || [ ! -t 0 ] || [ ! -t 1 ]; then
    printf '%s\n' "$head"
    _ssh_look_list "$answer" | sed 1d | cut -f 1
  elif choice=$(_ssh_look_list "$answer" | pick "$(t menu_ssh)" "$head" --ansi); then
    kind=${choice%% *} name=${choice#* }
    # The same places as in the question. In single quotes every login shell leaves it to sh, csh and fish too.
    # shellcheck disable=SC2016
    path='exec sh -c '\''PATH=$PATH:/usr/local/bin:/opt/homebrew/bin:$HOME/.local/bin; export PATH; exec "$@"'\'' sh'
    case $kind in
      shell) ssh -t "$@" "exec sh -c '$(lean_loader 󰒋 gzip)'" || code=$? ;;
      tmux) ssh -t "$@" "$path tmux attach-session -t '=$name'" || code=$? ;;
      screen) ssh -t "$@" "$path screen -x '$name'" || code=$? ;;
      *) ssh -t "$@" "$path $kind exec -it -e TERM=xterm-256color -e 'NOCTRA_NAME=$name' '$name' sh -c '$(lean_loader 󰡨)'" || code=$? ;;
    esac
  fi
  trap - EXIT HUP TERM
  _ssh_look_end
  return "$code"
}

ssh_several() { # --tiles | --run <command> | --look, servers...
  local mode=$1 command='' chosen
  shift
  has ssh || {
    err "$(t remote_missing ssh)"
    return 1
  }
  if [ "$mode" = --run ]; then
    [ -n "${1:-}" ] || {
      err "$(t option_value --run)"
      return 2
    }
    command=$1
    shift
  fi
  if [ $# -eq 0 ]; then
    if [ ! -t 0 ] || ! has fzf || [ -z "$(ssh_hosts)" ]; then
      err "$(t option_value "$mode")"
      return 2
    fi
    if [ "$mode" = --look ]; then chosen=$(ssh_pick) || return 0; else chosen=$(ssh_pick --multi) || return 0; fi
    # The names of the configuration have no spaces.
    # shellcheck disable=SC2086
    set -- $chosen
  fi
  case $mode in
    --look) ssh_look "$@" ;;
    --run) _ssh_names "$@" && ssh_each "$command" "$@" ;;
    --tiles) _ssh_names "$@" && ssh_tiles "$@" ;;
  esac
}
