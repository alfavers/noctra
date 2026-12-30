# zsh looks for its files here first. Each one passes on to the file of the user.
if [[ -n ${NOCTRA_ZDOTDIR:-} ]]; then ZDOTDIR=$NOCTRA_ZDOTDIR; else unset ZDOTDIR; fi
unset NOCTRA_ZDOTDIR
[[ -r ${ZDOTDIR:-$HOME}/.zshenv ]] && source ${ZDOTDIR:-$HOME}/.zshenv
typeset -g _nc_zdotdir=${ZDOTDIR:-}
ZDOTDIR=$NOCTRA_LEAN
