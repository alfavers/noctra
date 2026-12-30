# Welcome view for the first shell of a window. No subprocesses, so it costs almost nothing.
# Switch off with NOCTRA_WELCOME=0 in the environment.
# It comes with the first prompt, after everything that the own configuration prints.
_noctra_welcome() {
  add-zsh-hook -d precmd _noctra_welcome
  # The shell beside the AI panel runs in tmux, but takes the place of the one that was there.
  local panel=
  [[ $NOCTRA_WELCOME == panel ]] && {
    panel=1
    export NOCTRA_WELCOME=shown
    # The panel opens and closes. A line longer than this would be wrapped then and push the greeting out of the window.
    typeset -gi _noctra_width=COLUMNS
    PROMPT=${PROMPT//\$COLUMNS/\$(( COLUMNS < _noctra_width ? COLUMNS : _noctra_width ))}
  }
  [[ -t 1 && -z $NVIM && ( -n $panel || ( ${NOCTRA_WELCOME:-1} == 1 && -z $TMUX && $SHLVL -le 2 ) ) ]] || return 0
  (( $#_noctra_colors && $#_noctra_t && COLUMNS >= 64 && LINES >= 18 )) || return 0
  export NOCTRA_WELCOME=shown # not again in nested shells
  zmodload -F zsh/datetime b:strftime p:EPOCHSECONDS
  zmodload -F zsh/parameter p:commands
  local reset=$'\e[0m' hour day clock greeting line key
  local -a logo
  strftime -s hour %H $EPOCHSECONDS
  strftime -s day '%A, %x' $EPOCHSECONDS
  strftime -s clock %H:%M $EPOCHSECONDS
  if (( 10#$hour < 5 || 10#$hour >= 22 )); then greeting=$_noctra_t[night]
  elif (( 10#$hour < 11 )); then greeting=$_noctra_t[morning]
  elif (( 10#$hour < 18 )); then greeting=$_noctra_t[day]
  else greeting=$_noctra_t[evening]; fi

  logo=("${(@f)$(<$NOCTRA_HOME/config/logo.txt)}")
  print
  local i
  for (( i = 1; i <= $#logo; i++ )); do
    print -r -- "  ${_noctra_colors[grad$i]}${logo[i]}$reset"
  done
  print
  # Neither this line nor the next one may be wrapped: what does not fit is left out.
  local hello="$greeting, $_noctra_t[name]" facts="$day · $clock · $HOST"
  while (( ${(m)#hello} + ${(m)#facts} + 4 >= COLUMNS )) && [[ -n $facts ]]; do
    [[ $facts == *' · '* ]] && facts=${facts% · *} || facts=
  done
  print -r -- "  ${_noctra_colors[fg]}$hello$reset  ${_noctra_colors[muted]}$facts$reset"
  line='  '
  local -i width=2
  for key in 'Tab' '^R' p v lg y noctra; do
    (( (width += $#key + ${(m)#_noctra_t[k_$key]} + 5) <= COLUMNS )) || break
    line+="${_noctra_colors[key]} ${key} $reset ${_noctra_colors[muted]}$_noctra_t[k_$key]$reset  "
  done
  print -r -- "$line"
  _noctra_gadgets_line

  # The lines must not be wrapped, or the logo is not where the light looks for it.
  setopt local_options extended_glob
  local plain=${line//$'\e['[0-9;]#m/}
  [[ ! -e $_noctra_cache/theme/still && -z $SSH_CONNECTION ]] && (( ${(m)#plain} <= COLUMNS && ${(m)#hello} + 4 < COLUMNS && LINES >= 20 )) || return 0
  typeset -ga _noctra_logo=("${logo[@]}")
  typeset -gi _noctra_light=-9 _noctra_up=0 _noctra_columns=COLUMNS _noctra_ticks
  autoload -Uz add-zle-hook-widget
  add-zle-hook-widget line-init _noctra_light_start
  add-zle-hook-widget line-pre-redraw _noctra_light_key
  add-zle-hook-widget line-finish _noctra_light_stop
}

# One more line stays free for the gadgets. A program in the background says what belongs there, nobody waits for it.
_noctra_gadgets_line() {
  typeset -gi _noctra_gadgets_row=0 _noctra_gadgets_from=0 _noctra_gadgets_ready=0 _noctra_gadgets_columns=COLUMNS
  local conf=${XDG_CONFIG_HOME:-$HOME/.config}/noctra/settings.conf
  local -a set
  [[ -r $conf ]] && set=("${(@f)$(<$conf)}")
  (( $set[(Ie)gadgets=off] || $set[(Ie)gadgets_welcome=off] )) && return
  (( $+commands[python3] && LINES >= 19 )) || return 0
  # On a new Mac this is only a window that offers to install the developer tools.
  [[ $OSTYPE == darwin* && $commands[python3] == /usr/bin/python3 && ! -e /Library/Developer/CommandLineTools/usr/bin/python3 &&
    ! -d /Applications/Xcode.app ]] && return
  print
  _noctra_gadgets_row=1
  exec {_noctra_gadgets_from}< <(python3 $NOCTRA_HOME/gadgets/noctra_gadgets.py welcome $COLUMNS 2>/dev/null </dev/null)
  autoload -Uz add-zle-hook-widget
  add-zle-hook-widget line-init _noctra_gadgets_start
}

_noctra_gadgets_start() {
  # A second prompt, for example after Ctrl+C: the free line is somewhere else now.
  (( _noctra_gadgets_ready++ )) && { _noctra_gadgets_end; return 0 }
  zle -F $_noctra_gadgets_from _noctra_gadgets_show
  add-zle-hook-widget line-pre-redraw _noctra_gadgets_key
  add-zle-hook-widget line-finish _noctra_gadgets_end
}

# Typing is fine as long as it stays in one line. After anything else nobody knows where the free line is.
_noctra_gadgets_key() {
  [[ $LASTWIDGET == (|_noctra_gadgets*|_noctra_light*|*line-init*|*self-insert*|*delete-char*) && $BUFFER != *$'\n'* ]] || _noctra_gadgets_end
}

_noctra_gadgets_show() {
  setopt local_options extended_glob
  local text prompt=$PROMPT line
  local -i up
  read -r -u $1 text 2>/dev/null
  _noctra_gadgets_end
  [[ -n $text ]] && (( COLUMNS == _noctra_gadgets_columns )) || return 0
  [[ -o prompt_subst ]] && prompt=${(e)PROMPT}
  prompt=${${(%)prompt}//$'\e['[0-9;]#m/}
  up=$(( 1 + ${#${prompt//[^$'\n']/}} ))
  for line in "${(@f)prompt}"; do (( ${(m)#line} <= COLUMNS )) || return 0; done
  # The last one also carries what is typed.
  (( ${(m)#line} + ${(m)#BUFFER} < COLUMNS && LINES > up + 1 )) || return 0
  print -rn -- $'\e7\r\e['$up$'A\e[2C'"$text"$'\e8' >$TTY
}

_noctra_gadgets_end() {
  (( _noctra_gadgets_from )) || return 0
  zle -F $_noctra_gadgets_from
  exec {_noctra_gadgets_from}<&-
  _noctra_gadgets_from=0
  add-zle-hook-widget -d line-init _noctra_gadgets_start
  add-zle-hook-widget -d line-pre-redraw _noctra_gadgets_key
  add-zle-hook-widget -d line-finish _noctra_gadgets_end
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _noctra_welcome

# A light runs over the logo while the prompt is already waiting for input. It works in every terminal.
_noctra_light_draw() { # position
  local out=$'\e7' reset=$'\e[0m' line
  local -i i from
  for (( i = 1; i <= $#_noctra_logo; i++ )); do
    line=$_noctra_logo[i]
    from=$(( $1 - i ))
    (( from >= 0 )) || from=0
    out+=$'\e8\r\e['$(( _noctra_up + $#_noctra_logo - i ))$'A\e[2C'
    out+="${_noctra_colors[grad$i]}${line[1,from]}${_noctra_colors[fg]}${line[from+1,from+6]}$reset${_noctra_colors[grad$i]}${line[from+7,-1]}$reset"
  done
  print -rn -- "$out"$'\e8' >$TTY
}

_noctra_light_start() {
  # A second prompt, for example after Ctrl+C: nobody knows where the logo is now.
  (( _noctra_ticks )) && { _noctra_light_end; return 0 }
  # From the last line of the logo to the cursor: an empty line, two of text and the prompt.
  setopt local_options extended_glob
  local prompt=$PROMPT line
  [[ -o prompt_subst ]] && prompt=${(e)PROMPT}
  prompt=${${(%)prompt}//$'\e['[0-9;]#m/}
  _noctra_up=$(( 4 + _noctra_gadgets_row + ${#${prompt//[^$'\n']/}} ))
  # A prompt that is wrapped or higher than the window leaves the logo as it is.
  for line in "${(@f)prompt}"; do (( ${(m)#line} <= COLUMNS )) || _noctra_up=LINES; done
  (( LINES > _noctra_up + $#_noctra_logo + 1 )) || { _noctra_light_end; return 0 }
  zmodload zsh/zselect
  exec {_noctra_ticks}< <(repeat 26; do zselect -t 3; print; done 2>/dev/null)
  zle -F $_noctra_ticks _noctra_light_tick
}

_noctra_light_tick() {
  local tick
  if read -r -u $1 tick 2>/dev/null && (( COLUMNS == _noctra_columns )); then
    _noctra_light_draw $(( _noctra_light += 3 ))
  else
    _noctra_light_stop
  fi
}

# The first key ends it. The screen does not show the key yet, so the cursor still is where the prompt ends.
_noctra_light_key() {
  if [[ $LASTWIDGET == *clear* ]]; then
    _noctra_light_end
  elif [[ -n $BUFFER || $LASTWIDGET != (|_noctra*|*line-init*) ]]; then
    _noctra_light_stop
  fi
}

_noctra_light_stop() {
  (( _noctra_ticks )) || return 0
  (( _noctra_light < 0 || COLUMNS < _noctra_columns )) || _noctra_light_draw 999
  _noctra_light_end
}

_noctra_light_end() {
  if (( _noctra_ticks )); then
    zle -F $_noctra_ticks
    exec {_noctra_ticks}<&-
    _noctra_ticks=0
  fi
  add-zle-hook-widget -d line-init _noctra_light_start
  add-zle-hook-widget -d line-pre-redraw _noctra_light_key
  add-zle-hook-widget -d line-finish _noctra_light_stop
}
