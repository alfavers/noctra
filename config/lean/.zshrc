[[ ${HISTFILE:-} == $NOCTRA_LEAN/* ]] && HISTFILE=${_nc_zdotdir:-$HOME}/.zsh_history
if [[ -n ${_nc_zdotdir:-} ]]; then ZDOTDIR=$_nc_zdotdir; else unset ZDOTDIR; fi
unset _nc_zdotdir
[[ -r ${ZDOTDIR:-$HOME}/.zshrc ]] && source ${ZDOTDIR:-$HOME}/.zshrc
# A prompt chosen on the server stays.
[[ -n ${STARSHIP_SHELL:-} || -n ${ZSH_THEME:-} ]] || (( $+functions[p10k] )) && NOCTRA_PROMPT=0
source $NOCTRA_LEAN/zshrc
