# shellcheck shell=bash
# Jump to a project: one tmux session per repository with a ready layout.

project_roots() { conf_get projects "$HOME/Projects" | tr ':' '\n'; }

project_list() {
  local root
  while IFS= read -r root; do
    [ -d "$root" ] || continue
    fd --hidden --no-ignore --prune --max-depth 4 --exclude node_modules '^\.git$' "$root" | sed 's|/\.git/*$||'
  done <<EOF
$(project_roots)
EOF
}

# History of a repository that may be hostile: its configuration must not start programs,
# neither for signatures nor to fetch missing objects.
project_log() { # dir [git log options...]
  local dir=$1
  shift
  GIT_NO_LAZY_FETCH=1 GIT_ALLOW_PROTOCOL=none GIT_TERMINAL_PROMPT=0 \
    git -C "$dir" -c log.showSignature=false log "$@" 2>/dev/null || true
}

# The folder with HEAD. Worktrees and submodules have a file that points to it.
_git_folder() { # dir
  local line=
  if [ -f "$1/.git" ]; then
    read -r line <"$1/.git" || true
    line=${line#gitdir: }
    case $line in
      /*) printf '%s' "$line" ;;
      *) printf '%s' "$1/$line" ;;
    esac
  else
    printf '%s' "$1/.git"
  fi
}

# Last used repositories first: git touches this folder with nearly every action.
project_recent() {
  local dir pairs
  pairs=$(project_list | sort -u | while IFS= read -r dir; do
    # No "case" here: bash 3.2 cannot parse it inside $( ).
    [[ $dir != *[[:cntrl:]]* ]] || continue
    [ -e "$dir/.git" ] || continue
    printf '%s\t%s\n' "$(_git_folder "$dir")" "$dir"
  done)
  [ -n "$pairs" ] || return 0
  # A repository can disappear in the meantime, which is no reason to show nothing.
  {
    printf '%s\n' "$pairs"
    printf '%s\n' "$pairs" | cut -f1 | tr '\n' '\0' | { xargs -0 ls -dt 2>/dev/null || true; }
  } | awk -F '\t' 'NF > 1 { dir[$1] = $2; next } $0 in dir { print dir[$0] }'
}

project_preview() { # dir
  if [ "$1" = workspace ]; then
    _gadget workspace
    return
  fi
  printf '\n'
  project_log "$1" -n 12 --color=always --format='%C(magenta)%h%C(reset) %s %C(dim)%cr%C(reset)'
  printf '\n'
  if has eza; then
    eza --icons=always --color=always --group-directories-first -1 -- "$1"
  else
    ls -- "$1"
  fi
}

# tmux does not allow dots and colons. The checksum keeps equal names apart.
project_session() { printf '%s-%s' "$(basename "$1" | tr '.: #' '____')" "$(printf '%s' "$1" | cksum | cut -c1-4)"; }

_project_items() {
  local dir head mark sessions folder
  sessions=$(tmux list-sessions -F '#{session_name}' 2>/dev/null) || sessions=
  project_recent | while IFS= read -r dir; do
    head=
    # Reading the file is much faster than one git process per repository.
    folder=$(_git_folder "$dir")
    [ ! -f "$folder/HEAD" ] || read -r head <"$folder/HEAD" || true
    head=${head//[[:cntrl:]]/}
    mark=' '
    ! printf '%s\n' "$sessions" | in_list "$(project_session "$(cd "$dir" && pwd -P)")" || mark=$'\e[32m●\e[0m'
    case $head in
      'ref: refs/heads/'*) head=${head#ref: refs/heads/} ;;
      *) head=${head:0:8} ;;
    esac
    printf '%s\t%s \e[35m󰉋\e[0m  \e[1m%s\e[0m  \e[2m%s\e[0m\n' "$dir" "$mark" "$(basename "$dir")" "$head"
  done
}

cmd_project() {
  local dir=${1:-} name items self
  if [ -z "$dir" ]; then
    for name in fd fzf; do
      has "$name" || {
        err "$(t project_missing "$name")"
        return 1
      }
    done
    self=$(printf '%q' "$NOCTRA_HOME/bin/noctra")
    items=$(_project_items)
    # After a restart of the computer the first entry brings everything back.
    if gadgets_python && name=$(_gadget workspace offer 2>/dev/null) && [ -n "$name" ]; then items="workspace$name"$'\n'"$items"; fi
    if [ -z "$items" ]; then
      info "$(t project_none "$(project_roots | tr '\n' ' ')")"
      return 0
    fi
    dir=$(printf '%s\n' "$items" | pick "$(t menu_project)" "$(t project_hint)" --ansi --preview-window 'right,58%,border-left,<40(hidden)' \
      --preview "$self _project {1}") || return 0
    if [ "$dir" = workspace ]; then
      cmd_workspace restore
      return
    fi
  fi
  [ -d "$dir" ] || {
    err "$(t project_unknown "$dir")"
    return 2
  }
  dir=$(cd "$dir" && pwd -P)
  name=$(project_session "$dir")
  if ! tmux has-session -t "=$name" 2>/dev/null; then
    # Everything new starts in this folder. As an argument (-c) tmux would run what stands in #( ) of its name.
    cd "$dir" || return
    tmux new-session -d -s "$name" -n code
    tmux send-keys -t "=$name:code" "${VISUAL:-${EDITOR:-nvim}} ." Enter
    tmux new-window -d -t "=$name:" -n shell
    tmux new-window -d -t "=$name:" -n git
    tmux send-keys -t "=$name:git" lazygit Enter
  fi
  if [ -n "${TMUX:-}" ]; then
    tmux switch-client -t "=$name"
  else
    tmux attach-session -t "=$name"
  fi
}
