# Open shells follow a change of the theme at their next prompt. What the user has set in local.zsh stays.
zmodload -F zsh/stat b:zstat 2>/dev/null || return 0
typeset -gA _noctra_was
typeset -g _noctra_stamp

_noctra_look_keep() {
  local key
  _noctra_was=(fzf "$_noctra_fzf_colors")
  for key in BAT_THEME GLAMOUR_STYLE ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE; do _noctra_was[$key]=${(P)key}; done
  for key in ${(k)ZSH_HIGHLIGHT_STYLES}; do _noctra_was[style:$key]=$ZSH_HIGHLIGHT_STYLES[$key]; done
}

# Time and number of the file: two changes within a second have the same time.
_noctra_look_stamp() {
  local -a time number
  zstat -A time +mtime $_noctra_cache/theme/theme.zsh 2>/dev/null && zstat -A number +inode $_noctra_cache/theme/theme.zsh 2>/dev/null || return 1
  REPLY=$time.$number
}

_noctra_look_follow() {
  local key REPLY
  local -A mine styles
  local -a gone
  _noctra_look_stamp || return 0
  [[ $REPLY != $_noctra_stamp ]] || return 0
  _noctra_stamp=$REPLY
  for key in BAT_THEME GLAMOUR_STYLE ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE; do
    if [[ ${(P)key} != $_noctra_was[$key] ]]; then
      if (( ${(P)+key} )); then mine[$key]=${(P)key}; else gone+=$key; fi
    fi
  done
  for key in ${(k)ZSH_HIGHLIGHT_STYLES}; do
    [[ $ZSH_HIGHLIGHT_STYLES[$key] == $_noctra_was[style:$key] ]] || styles[$key]=$ZSH_HIGHLIGHT_STYLES[$key]
  done
  for key in ${${(Mk)_noctra_was:#style:*}#style:}; do
    (( ${+ZSH_HIGHLIGHT_STYLES[$key]} )) || gone+=style:$key
  done
  source $_noctra_cache/theme/theme.zsh
  [[ -r $_noctra_cache/strings.zsh ]] && source $_noctra_cache/strings.zsh
  # Without a theme at the start there is nothing to replace.
  [[ -z $_noctra_was[fzf] ]] || FZF_DEFAULT_OPTS=${FZF_DEFAULT_OPTS//"$_noctra_was[fzf]"/$_noctra_fzf_colors}
  _noctra_look_keep
  for key in ${(k)mine}; do typeset -g $key=$mine[$key]; done
  for key in ${(k)styles}; do ZSH_HIGHLIGHT_STYLES[$key]=$styles[$key]; done
  for key in $gone; do
    if [[ $key == style:* ]]; then unset "ZSH_HIGHLIGHT_STYLES[${key#style:}]"; else unset $key; fi
  done
  _noctra_colours
}

_noctra_look_keep
() { local REPLY; _noctra_look_stamp && _noctra_stamp=$REPLY }
add-zsh-hook precmd _noctra_look_follow
true
