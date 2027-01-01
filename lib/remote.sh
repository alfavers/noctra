# shellcheck shell=bash
# Servers over SSH and containers: a small set of settings travels with the connection.
# Nothing is installed there and no file of the user is changed. local.zsh stays here, it can contain secrets.

LEAN_FILES='start common bash_login bashrc .zshenv .zprofile .zshrc zshrc shrc vimrc'

_lean_colour() { mix "$1" "$1" 0; }

# The palette for terminals with all colours and, for the others, the nearest of the 16.
lean_colours() { # icon
  theme_load "$(conf_get theme night)"
  # shellcheck disable=SC2016
  printf 'nc_icon=%s\ncase ${COLORTERM:-} in\n  truecolor | 24bit)\n' "$1"
  printf "    nc_%s='38;2;%s'\n" accent "$(_lean_colour "$ACCENT")" fg "$(_lean_colour "$FG")" bg "$(_lean_colour "$BG")" \
    muted "$(_lean_colour "$MUTED")" red "$(_lean_colour "$RED")" orange "$(_lean_colour "$ORANGE")" purple "$(_lean_colour "$PURPLE")"
  printf "    nc_%s_b='48;2;%s'\n" accent "$(_lean_colour "$ACCENT")" red "$(_lean_colour "$RED")" \
    sel "$(_lean_colour "$BG_SEL")" alt "$(_lean_colour "$BG_ALT")"
  printf '    ;;\n  *)\n    nc_accent=35 nc_fg=39 nc_bg=30 nc_muted=90 nc_red=31 nc_orange=33 nc_purple=35\n'
  printf '    nc_accent_b=45 nc_red_b=41 nc_sel_b=49 nc_alt_b=49\n    ;;\nesac\n'
}

lean_tmux() {
  theme_load "$(conf_get theme night)"
  cat <<EOF
set -g default-terminal "screen-256color"
set -gq default-command "sh \"\$NOCTRA_LEAN/start\" \"\$NOCTRA_LEAN\""
set -gqa terminal-overrides ",xterm-256color:RGB,xterm-kitty:RGB"
set -gq mouse on
set -g history-limit 50000
set -g base-index 1
set -s escape-time 10
set -g prefix C-a
unbind C-b
bind C-a send-prefix
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
bind h select-pane -L
bind j select-pane -D
bind k select-pane -U
bind l select-pane -R
set -g status-position top
set -gq status-style "bg=$BG_ALT,fg=$FG_DIM"
set -gq status-left-length 40
set -gq status-left "#[fg=$BG,bg=$ORANGE,bold] #h #[fg=$BG,bg=$ACCENT] #S #[default] "
set -gq status-right "#[fg=$FG_DIM]%H:%M "
set -gq window-status-format "#[fg=$MUTED] #I #W "
set -gq window-status-current-format "#[fg=$FG,bg=$BG_SEL,bold] #I #W "
set -gq pane-border-style "fg=$BG_SEL"
set -gq pane-active-border-style "fg=$ACCENT"
set -gq message-style "bg=$BG_SEL,fg=$FG"
EOF
}

_lean_file() { # name icon
  case $1 in
    colours) lean_colours "$2" ;;
    tmux.conf) lean_tmux ;;
    *) cat "$NOCTRA_HOME/config/lean/$1" ;;
  esac
}

# A script that writes the files over there and starts the shell. Needs only sh, base64, cat and mv.
lean_script() { # icon
  local name
  # Only these files are private, the shell keeps the umask of the server.
  # shellcheck disable=SC2016
  printf 'nc_write() (\n  umask 077\n  mkdir -p "$1" 2>/dev/null && cd "$1" 2>/dev/null || exit 1\n'
  for name in $LEAN_FILES colours tmux.conf; do
    # Moved into place: another connection can read the files at this moment.
    printf "  { cat >'%s.new' && mv -f '%s.new' '%s'; } 2>/dev/null <<'NOCTRA_END' || exit 1\n" "$name" "$name" "$name"
    _lean_file "$name" "$1"
    printf 'NOCTRA_END\n'
  done
  printf ')\n'
  case ${COLORTERM:-} in truecolor | 24bit) printf 'COLORTERM=truecolor\nexport COLORTERM\n' ;; esac
  cat <<'EOF'
nc_dir=$HOME/.cache/noctra-lean
if nc_write "$nc_dir"; then exec sh "$nc_dir/start" "$nc_dir"; fi
# No place in the home folder: a private folder that goes away again.
if nc_dir=$(mktemp -d 2>/dev/null) && nc_write "$nc_dir"; then
  trap 'rm -rf "$nc_dir"' EXIT
  trap 'exit 129' HUP TERM
  sh "$nc_dir/start" "$nc_dir"
  exit
fi
exec "${SHELL:-sh}" -l
EOF
}

# The same as one line without quotes or line breaks inside, so that any login shell passes it on unchanged.
# Dropbear, common on small devices, takes at most 9000 characters. Containers can lack gzip, but have no such limit.
lean_loader() { # icon [gzip]
  local code unpack=''
  if [ "${2:-}" = gzip ]; then
    unpack=' | gzip -dc 2>/dev/null'
    code=$(lean_script "$1" | sed -e '/^ *#/d' -e 's/^ *//' | gzip -9 | base64 | tr -d '\n') || return 1
  else
    code=$(lean_script "$1" | base64 | tr -d '\n') || return 1
  fi
  # shellcheck disable=SC2016
  printf 'b=%s; s=$(printf %%s "$b" | base64 -d 2>/dev/null%s) && [ -n "$s" ] || s=$(printf %%s "$b" | base64 -D 2>/dev/null%s); unset b; if [ -n "$s" ]; then eval "$s"; fi; exec "${SHELL:-sh}" -l' "$code" "$unpack" "$unpack"
}

# True for a plain login. With a command, a tunnel only or a query, ssh itself does everything.
_ssh_is_login() { # ssh arguments
  local host='' rest letter ended=0
  while [ $# -gt 0 ]; do
    # After "--" and the server only a command can follow.
    [ -z "$host" ] || [ "$ended" = 0 ] || return 1
    case $1 in
      --) ended=1 ;;
      -?*)
        [ "$ended" = 0 ] || return 1
        rest=${1#-}
        while [ -n "$rest" ]; do
          letter=${rest%"${rest#?}"}
          rest=${rest#?}
          case $letter in
            [NfnsTVGOQW]) return 1 ;;
            [BbcDEeFIiJLlmopPRSw])
              if [ -z "$rest" ]; then
                [ $# -gt 1 ] || return 1
                shift
              fi
              rest=
              ;;
          esac
        done
        ;;
      *)
        [ -z "$host" ] || return 1
        host=$1
        ;;
    esac
    shift
  done
  [ -n "$host" ]
}

# False if the configuration of the server asks for something else than a shell in a terminal.
_ssh_wants_shell() { # ssh arguments
  ssh -G "$@" 2>/dev/null </dev/null | LC_ALL=C awk '{ value = tolower($2) }
    tolower($1) == "remotecommand" && value != "none" { other = 1 }
    tolower($1) == "sessiontype" && value != "default" { other = 1 }
    tolower($1) == "requesttty" && value ~ /^(no|false)$/ { other = 1 }
    tolower($1) ~ /^(forkafterauthentication|stdinnull)$/ && value ~ /^(yes|true)$/ { other = 1 }
    END { exit other }'
}

# Names from the configuration of ssh, without patterns.
ssh_hosts() {
  local dir=$HOME/.ssh file
  [ -r "$dir/config" ] || return 0
  {
    cat "$dir/config"
    sed -n 's/^[[:space:]]*[Ii]nclude[[:space:]=]*//p' "$dir/config" | tr -s '[:blank:]' '\n' | while IFS= read -r file; do
      # shellcheck disable=SC2088
      case $file in
        '') continue ;;
        '~/'*) file=$HOME/${file#??} ;;
        /*) ;;
        *) file=$dir/$file ;;
      esac
      # The pattern may name several files.
      { compgen -G "$file" || true; } | while IFS= read -r file; do [ ! -f "$file" ] || cat "$file"; done
    done
  } | tr -d '"\r' | LC_ALL=C awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) if ($i !~ /[*?!=]/ && $i !~ /^-/ && !seen[$i]++) print $i }'
}

cmd_ssh() {
  local host key loader
  case ${1:-} in
    -h | --help)
      t ssh_usage
      echo
      return 0
      ;;
    --clean)
      shift
      [ $# -gt 0 ] || {
        err "$(t option_value --clean)"
        return 2
      }
      # shellcheck disable=SC2088
      ssh "$@" 'rm -rf ~/.cache/noctra-lean' && ok "$(t ssh_cleaned)"
      return
      ;;
    --tiles | --run | --look)
      ssh_several "$@"
      return
      ;;
    '')
      if [ -z "$(ssh_hosts)" ] || ! has fzf || [ ! -t 0 ]; then
        t ssh_usage
        echo
        return 0
      fi
      # The first line is the key, empty for Enter. Then one server per line.
      host=$(ssh_pick --multi --expect=ctrl-o) || return 0
      key=${host%%$'\n'*} host=${host#*$'\n'}
      if [ "$key" = ctrl-o ]; then
        ssh_several --look "${host%%$'\n'*}"
        return
      fi
      # shellcheck disable=SC2086
      set -- $host
      if [ $# -gt 1 ]; then
        ssh_several --tiles "$@"
        return
      fi
      ;;
  esac
  has ssh || {
    err "$(t remote_missing ssh)"
    return 1
  }
  if [ ! -t 0 ] || [ ! -t 1 ] || ! _ssh_is_login "$@" || ! _ssh_wants_shell "$@"; then
    exec ssh "$@"
  fi
  loader=$(lean_loader 󰒋 gzip) || return 1
  exec ssh -t "$@" "exec sh -c '$loader'"
}

# "engine<TAB>name<TAB>image" of every running container.
container_list() {
  local engine
  for engine in podman docker; do
    has "$engine" || continue
    # The package podman-docker calls podman a second time.
    [ "$engine" = podman ] || ! has podman || ! docker --version 2>/dev/null | LC_ALL=C grep -qi podman || continue
    "$engine" ps --format "$engine	{{.Names}}	{{.Image}}" 2>/dev/null || true
  done
}

cmd_container() { # [name]
  local list line engine name=${1:-} user folder
  case $name in
    -h | --help)
      t container_usage
      echo
      return 0
      ;;
  esac
  has podman || has docker || {
    err "$(t remote_missing 'podman / docker')"
    return 1
  }
  list=$(container_list)
  if [ -z "$name" ]; then
    if [ -z "$list" ]; then
      info "$(t container_none)"
      return 0
    fi
    if ! has fzf || [ ! -t 0 ]; then
      printf '%s\n' "$list" | cut -f2,3
      return 0
    fi
    name=$(printf '%s\n' "$list" | awk -F '\t' '{ printf "%s\t\033[35m󰡨\033[0m  \033[1m%s\033[0m  \033[2m%s\033[0m\n", $2, $2, $3 }' |
      pick "$(t menu_container)" "$(t remote_hint)" --ansi) || return 0
  fi
  line=$(printf '%s\n' "$list" | awk -F '\t' -v name="$name" '$2 == name { print; exit }')
  if [ -z "$line" ]; then
    err "$(t container_unknown "$name")"
    return 2
  fi
  engine=${line%%	*}
  # Dev containers name their user and folder in a label.
  user=$("$engine" inspect --format '{{index .Config.Labels "devcontainer.metadata"}}' "$name" 2>/dev/null |
    LC_ALL=C grep -oE '"remoteUser" *: *"[A-Za-z0-9_.-]+"' | tail -n 1 | sed 's/.*"\([^"]*\)"$/\1/') || user=
  folder=$("$engine" inspect --format '{{index .Config.Labels "devcontainer.local_folder"}}' "$name" 2>/dev/null) || folder=
  case $folder in /*) folder=/workspaces/$(basename "$folder") ;; *) folder= ;; esac
  set -- exec -i
  [ ! -t 0 ] || set -- "$@" -t
  [ -z "$user" ] || set -- "$@" -u "$user"
  exec "$engine" "$@" -e "TERM=${TERM:-xterm-256color}" -e "NOCTRA_NAME=$name" -e "NOCTRA_DIR=$folder" \
    "$name" sh -c "$(lean_loader 󰡨)"
}

# For dev containers: the same small set, loaded by the shells of the container.
lean_install() {
  local dir=$HOME/.cache/noctra-lean name
  mkdir -p "$dir" || return 1
  for name in $LEAN_FILES colours tmux.conf; do _lean_file "$name" 󰡨 >"$dir/$name" || return 1; done
  block_set "$HOME/.bashrc" "export NOCTRA_LEAN=\"$dir\"
[ ! -r \"\$NOCTRA_LEAN/bashrc\" ] || . \"\$NOCTRA_LEAN/bashrc\"" &&
    block_set "$(_zshrc)" "export NOCTRA_LEAN=\"$dir\"
[[ ! -r \$NOCTRA_LEAN/zshrc ]] || source \$NOCTRA_LEAN/zshrc" &&
    ok "$(t lean_done)"
}
