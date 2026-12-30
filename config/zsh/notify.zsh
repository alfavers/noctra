# A long command has ended while its window was out of sight: a notification says so. See lib/notify.sh.
# Your own quiet commands: NOCTRA_QUIET=(name …) in local.zsh.
zmodload -F zsh/datetime p:EPOCHSECONDS 2>/dev/null && zmodload zsh/zselect 2>/dev/null || return 0
autoload -Uz add-zsh-hook add-zle-hook-widget
typeset -gi _noctra_began=0 _noctra_asked=0
typeset -g _noctra_typed _noctra_full
typeset -ga _noctra_news NOCTRA_QUIET

# In these somebody works for a long time, so their end is no news.
typeset -gA _noctra_talks
() { local name; for name; do _noctra_talks[$name]=1; done } vi vim nvim view hx helix nano micro emacs less more most man bat watch \
  ssh mosh telnet ftp sftp tmux screen zellij top htop btop btm nvtop k9s lazygit lazydocker tig yazi ranger nnn lf fzf atuin claude codex gemini \
  aider psql mysql mariadb redis-cli mongosh gdb lldb fg bg wait sleep su script asciinema newgrp glow cat read vared nvitop cava cmatrix mpv vlc ncspot crontab visudo vipw
# These talk only if they are called without anything else.
typeset -gA _noctra_alone
() { local name; for name; do _noctra_alone[$name]=1; done } sh bash zsh fish dash ksh nu pwsh python python3 ipython bpython node deno bun irb pry ghci \
  iex erl lua julia R sqlite3 php scala jshell

_noctra_notify_start() { _noctra_began=EPOCHSECONDS _noctra_typed=$1 _noctra_full=$3 }

# Sets reply to the words that may appear in a notification, which others can read on a locked screen: never options, files or values.
_noctra_notify_words() { # typed
  setopt local_options extended_glob
  local word
  reply=()
  # A space in front keeps a command out of the history, so it stays out of here as well.
  [[ $1 != ' '* ]] || return 0
  for word in ${(z)1}; do
    if (( ! $#reply )); then
      [[ $word != ([A-Za-z_][A-Za-z0-9_]#=*|sudo|doas|env|command|noglob|nice|time|nohup|exec|builtin) ]] || continue
      [[ ${word:t} == [A-Za-z0-9][A-Za-z0-9._+-]# ]] && reply=(${word:t}) || return 0
    else
      [[ $word == [a-z][a-z0-9:_-]# && $#word -le 24 && $reply[1] == (noctra|nr|just|make|npm|pnpm|yarn|bun|deno|cargo|go|git|docker|podman|mise|uv|pip|poetry|gradle|gradlew|mvn|mvnw|dotnet|terraform|kubectl|helm|composer|artisan|rails|rake|bundle|flutter|dart|swift|brew|dnf|apt|pacman|flatpak|gh|task|ninja|cmake|bazel|nx|turbo|vite|next) ]] && reply+=$word
      return 0
    fi
  done
}

# Does somebody work in this command the whole time?
_noctra_notify_talks() { # full command
  setopt local_options extended_glob
  local -a words=(${(z)1})
  local -i i first=1 option=0
  local word next
  for (( i = 1; i <= $#words; i++ )); do
    word=$words[i] next=$words[i+1]
    if [[ $word == ('|'|'||'|'&&'|';'|'|&'|'&'|'{'|'('|'!'|do|then|else|if|elif|while|until) ]]; then first=1; continue; fi
    # A shell in a container.
    [[ $word != (-it|-ti) ]] || return 0
    (( first )) || continue
    if (( option )); then option=0; continue; fi
    # sudo -u name command
    [[ $word != -[ugpCDhRTU] ]] || { option=1; continue }
    [[ $word != ([A-Za-z_][A-Za-z0-9_]#=*|-*|sudo|doas|env|command|noglob|nice|time|nohup|exec|builtin) ]] || continue
    first=0 word=${word:t}
    (( ${+_noctra_talks[$word]} || ${NOCTRA_QUIET[(Ie)$word]} )) && return 0
    [[ $next != ('|'|'||'|'&&'|';'|'|&'|'&'|'') ]] || (( ! ${+_noctra_alone[$word]} )) || return 0
    [[ $word != noctra || $next == (run|install|update|stack|new|sync|bench) ]] || return 0
  done
  return 1
}

_noctra_notify_end() {
  local -i code=$? seconds=$(( _noctra_began ? EPOCHSECONDS - _noctra_began : 0 )) after
  _noctra_began=0
  (( seconds >= 5 )) || return 0
  # Ctrl+C and Ctrl+Z: somebody sits in front of it.
  (( code != 130 && code != 146 && code != 148 )) && [[ -t 1 && -z $NVIM ]] || return 0
  local conf=${XDG_CONFIG_HOME:-$HOME/.config}/noctra/settings.conf
  local -a set reply
  # Read now, so a change counts in every open shell.
  [[ -r $conf ]] && set=("${(@f)$(<$conf)}")
  (( ! $set[(Ie)notify=off] )) || return 0
  after=${${${(M)set:#notify_after=<5-86400>}[-1]#*=}:-20}
  (( seconds >= after )) && ! _noctra_notify_talks $_noctra_full || return 0
  _noctra_notify_words $_noctra_typed
  _noctra_news=($code $seconds "$reply")
  if [[ -n $TMUX ]]; then
    _noctra_notify_send tmux
  elif [[ $TERM == xterm-kitty ]]; then
    _noctra_notify_send kitty
  else
    add-zle-hook-widget line-init _noctra_notify_ask
  fi
}

_noctra_notify_send() { # who knows whether the window is in sight
  $NOCTRA_HOME/bin/noctra _notify $1 "${_noctra_news[@]}" </dev/null >/dev/null 2>&1 &!
  _noctra_news=()
}

# The terminal says at once whether its window has the focus, if it knows the question. That is only possible while the prompt waits for
# keys: another program would take the answer for input.
_noctra_notify_ask() {
  # Keys typed in advance may start the next program at once, and it would get the answer. The next quiet prompt asks.
  (( ! PENDING && ! KEYS_QUEUED_COUNT )) || return 0
  add-zle-hook-widget -d line-init _noctra_notify_ask
  (( ! _noctra_asked )) || return 0
  exec {_noctra_asked}< <(zselect -t 50)
  zle -F $_noctra_asked _noctra_notify_silent
  add-zle-hook-widget line-finish _noctra_notify_stop
  print -n '\e[?1004h' >$TTY
}

_noctra_notify_stop() {
  (( _noctra_asked )) || return 0
  zle -F $_noctra_asked
  exec {_noctra_asked}<&-
  _noctra_asked=0
  add-zle-hook-widget -d line-finish _noctra_notify_stop
  print -n '\e[?1004l' >$TTY
}

_noctra_notify_silent() { _noctra_notify_stop; _noctra_notify_send unknown }
_noctra_notify_here() { _noctra_notify_stop }
_noctra_notify_away() { (( _noctra_asked )) || return 0; _noctra_notify_stop; _noctra_notify_send away }
zle -N _noctra_notify_here
zle -N _noctra_notify_away
() {
  local map
  for map in emacs viins vicmd; do bindkey -M $map '^[[I' _noctra_notify_here '^[[O' _noctra_notify_away; done
}

add-zsh-hook preexec _noctra_notify_start
add-zsh-hook precmd _noctra_notify_end
true
