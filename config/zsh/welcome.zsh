# Welcome view for the first shell of a window. No subprocesses, so it costs almost nothing.
# Switch off with NOCTRA_WELCOME=0 in the environment.
() {
  [[ ${NOCTRA_WELCOME:-1} == 1 && -t 1 && -z $TMUX && -z $NVIM && $SHLVL -le 2 ]] || return 0
  (( $#_noctra_colors && $#_noctra_t && COLUMNS >= 64 && LINES >= 18 )) || return 0
  export NOCTRA_WELCOME=0 # not again in nested shells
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
  print -r -- "  ${_noctra_colors[fg]}$greeting, $_noctra_t[name]$reset  ${_noctra_colors[muted]}$day · $clock · $HOST$reset"
  line='  '
  for key in 'Tab' '^R' p v lg y noctra; do
    line+="${_noctra_colors[key]} ${key} $reset ${_noctra_colors[muted]}$_noctra_t[k_$key]$reset  "
  done
  print -r -- "$line"
}
