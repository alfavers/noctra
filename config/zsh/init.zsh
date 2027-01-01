# Noctra: interactive Zsh. Your own settings belong into ~/.config/noctra/local.zsh.
[[ -o interactive && $TERM != dumb && -z $NOCTRA_LOADED ]] || return 0
typeset -g NOCTRA_LOADED=1

export NOCTRA_HOME=${${(%):-%x}:A:h:h:h}
typeset -g _noctra_cache=${XDG_CACHE_HOME:-$HOME/.cache}/noctra

# After a change of the login shell the desktop names the old one until the next login. tmux and others would start it.
[[ -o interactive && ${SHELL:t} != zsh && -x ${commands[zsh]} ]] && export SHELL=${commands[zsh]}
typeset -g _noctra_plugins=${XDG_DATA_HOME:-$HOME/.local/share}/noctra-plugins
typeset -U path fpath
# Terminal.app shows all colours from macOS 26 on, but does not say so.
[[ $TERM_PROGRAM == Apple_Terminal && $OSTYPE == darwin* && ${${OSTYPE#darwin}%%.*} -ge 25 ]] && export COLORTERM=truecolor
# Windows Terminal reads new colours only when it starts, Ghostty only on request.
_noctra_colours() {
  local file own
  [[ -t 1 && -z $TMUX ]] || return 0
  [[ -z $WT_SESSION ]] || file=$_noctra_cache/theme/colours
  # Not in programs that inherit TERM_PROGRAM, and not over colours of the user. The same check is in lib/terminals.sh.
  if [[ $TERM_PROGRAM.$TERM == ghostty.xterm-ghostty && -z $ZELLIJ ]]; then
    file=$_noctra_cache/theme/ghostty.osc
    for own in {${XDG_CONFIG_HOME:-$HOME/.config}/ghostty,$HOME/Library/Application\ Support/com.mitchellh.ghostty}/config{,.ghostty}; do
      [[ -r $own ]] || continue
      # The last line may have no end.
      while read -r own || [[ -n $own ]]; do
        [[ $own != *$_noctra_cache/theme/ghostty.conf* && $own =~ '^(theme|background|foreground|cursor-color|palette|config-file)[[:space:]]*=' ]] && return 0
      done <$own
    done
  fi
  [[ -z $file || ! -r $file ]] || print -rn -- "$(<$file)"
}
_noctra_colours
path=($HOME/.local/bin $path)
[[ -d $_noctra_cache/init ]] || mkdir -p $_noctra_cache/init

# Runs "<tool> <args>" once and sources the stored result until the tool changes.
_noctra_init() {
  local bin=${commands[$1]:A} file=$_noctra_cache/init/$1.zsh first
  [[ -n $bin ]] || return 0
  [[ -r $file ]] && read -r first <$file
  if [[ $first != "# $bin" || $bin -nt $file ]]; then
    { print -r -- "# $bin"; "$@" } >$file.$$ && mv -f $file.$$ $file || { rm -f $file.$$; return 0 }
    # In one step as well: another new shell may read the file at this moment.
    zcompile $file.$$.zwc $file 2>/dev/null && mv -f $file.$$.zwc $file.zwc || rm -f $file.$$.zwc $file.zwc
  fi
  source $file
}

# ── Tools and languages ──────────────────────────────────────────────
# Not cached: the output of mise contains the current PATH.
(( $+commands[mise] )) && eval "$(mise activate zsh)"
[[ -r $_noctra_cache/theme/theme.zsh ]] && source $_noctra_cache/theme/theme.zsh
(( ${_noctra_look:-0} )) && { noctra _look >/dev/null 2>&1 </dev/null &! }
[[ -r $_noctra_cache/strings.zsh ]] && source $_noctra_cache/strings.zsh

# ── Environment ──────────────────────────────────────────────────────
if (( $+commands[nvim] )); then
  # A personal Neovim configuration always has priority.
  [[ -e ${XDG_CONFIG_HOME:-$HOME/.config}/nvim ]] || export NVIM_APPNAME=${NVIM_APPNAME:-noctra-nvim}
  # Fedora presets nano for everyone, which is not a personal choice.
  [[ -z $EDITOR || $EDITOR == /usr/bin/nano ]] && export EDITOR=nvim
  export VISUAL=${VISUAL:-$EDITOR}
  export MANPAGER=${MANPAGER:-nvim +Man!}
fi
# The .NET tools report usage to Microsoft unless told otherwise.
export DOTNET_CLI_TELEMETRY_OPTOUT=${DOTNET_CLI_TELEMETRY_OPTOUT:-1}
export LESS=${LESS:--FRX}
export RIPGREP_CONFIG_PATH=${RIPGREP_CONFIG_PATH:-$NOCTRA_HOME/config/ripgrep/config}
# Environment variables beat the configuration file, so they are only set without one.
if [[ ! -e ${ATUIN_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/atuin}/config.toml ]]; then
  export ATUIN_AUTO_SYNC=${ATUIN_AUTO_SYNC:-false} ATUIN_UPDATE_CHECK=${ATUIN_UPDATE_CHECK:-false}
  export ATUIN_STYLE=${ATUIN_STYLE:-compact} ATUIN_INLINE_HEIGHT=${ATUIN_INLINE_HEIGHT:-24} ATUIN_ENTER_ACCEPT=${ATUIN_ENTER_ACCEPT:-false}
fi
# Values inherited from an outer Noctra shell are computed again, so new personal files are noticed.
[[ $LG_CONFIG_FILE == $_noctra_cache/* ]] && unset LG_CONFIG_FILE
[[ $YAZI_CONFIG_HOME == */noctra/yazi ]] && unset YAZI_CONFIG_HOME
if [[ -z $LG_CONFIG_FILE && -r $_noctra_cache/theme/lazygit.yml ]]; then
  LG_CONFIG_FILE=$_noctra_cache/theme/lazygit.yml
  () {
    local own
    for own in ${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml "$HOME/Library/Application Support/lazygit/config.yml"; do
      [[ -r $own ]] && LG_CONFIG_FILE+=,$own
    done
  }
  export LG_CONFIG_FILE
fi
if [[ -z $YAZI_CONFIG_HOME && ! -e ${XDG_CONFIG_HOME:-$HOME/.config}/yazi && -d ${XDG_CONFIG_HOME:-$HOME/.config}/noctra/yazi ]]; then
  export YAZI_CONFIG_HOME=${XDG_CONFIG_HOME:-$HOME/.config}/noctra/yazi
fi
export STARSHIP_CONFIG=${STARSHIP_CONFIG:-$_noctra_cache/theme/starship.toml}
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_DEFAULT_OPTS="--height=70% --layout=reverse --border=rounded --prompt='❯ ' --pointer='▌' --marker='✓ ' --info=inline-right --preview-window=border-left --bind=ctrl-/:toggle-preview --color=$_noctra_fzf_colors"
export FZF_CTRL_T_OPTS="--preview='bat --color=always --style=numbers --line-range=:200 {}'"
export FZF_ALT_C_OPTS="--preview='eza --tree --level=2 --icons=always --color=always {}'"

# ── Shell behaviour ──────────────────────────────────────────────────
HISTFILE=${HISTFILE:-$HOME/.zsh_history} HISTSIZE=100000 SAVEHIST=100000
setopt extended_history share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks hist_verify
setopt auto_cd auto_pushd pushd_ignore_dups pushd_silent
setopt interactive_comments no_beep no_flow_control complete_in_word
WORDCHARS=${WORDCHARS//[\/.=-]/}

# ── Completion ───────────────────────────────────────────────────────
[[ -d $_noctra_plugins/zsh-completions/src ]] && fpath=($_noctra_plugins/zsh-completions/src $fpath)
autoload -Uz compinit
() {
  local dump=$_noctra_cache/zcompdump
  # The full check runs once a day.
  local -a fresh=($dump(Nmh-20))
  if (( $#fresh )); then
    compinit -C -d $dump
  else
    compinit -i -d $dump && touch $dump
    zcompile $dump 2>/dev/null
  fi
}
# Completion offers hidden files, but * never touches them.
_comp_options+=(globdots)
zstyle ':completion:*' matcher-list 'm:{a-zäöü}={A-ZÄÖÜ}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' menu no
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path $_noctra_cache/zcompcache
zstyle ':completion:*:git-checkout:*' sort false
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:complete:(cd|z|eza|ls):*' fzf-preview 'eza -1 --icons=always --color=always $realpath'
zstyle ':fzf-tab:complete:(nvim|v|bat|cat|less):*' fzf-preview '[[ -d $realpath ]] && eza -1 --icons=always --color=always $realpath || bat --color=always --style=numbers --line-range=:200 $realpath'
zstyle ':fzf-tab:complete:kill:argument-rest' fzf-preview 'ps -p $word -o pid,user,etime,args'

_noctra_complete() {
  local -a items
  local name
  if (( CURRENT == 2 )); then
    for name in ${(ok)_noctra_t[(I)help_*]}; do items+=("${name#help_}:${_noctra_t[$name]}"); done
    _describe -V 'noctra' items
    return
  fi
  case $words[2] in
    theme)
      local own=${XDG_CONFIG_HOME:-$HOME/.config}/noctra/themes
      case $words[3] in
        import) (( CURRENT == 4 )) && { _files; return } ;;
        remove) items=($own/*.theme(N:t:r)) ;;
        new) (( CURRENT > 4 )) && items=(--background --accent --light --dark --soft --strong --contrast --from) ;;
        *) items=($NOCTRA_HOME/themes/*.sh(N:t:r) $own/*.theme(N:t:r)) ;;
      esac
      (( CURRENT == 3 )) && items+=(auto new edit check import remove)
      ;;
    motion) items=(on off) ;;
    backdrop) items=(aurora space pond snow embers soft normal strong off list) ;;
    notify) items=(on off 20 60 test) ;;
    agenda)
      [[ $words[3] != add ]] || { _files; return }
      (( CURRENT == 3 )) && items=(add list remove)
      ;;
    gadgets)
      items=(clock weather agenda cpu memory network gpu battery disk focus todo media git calendar top containers world github status cat sky ${XDG_CONFIG_HOME:-$HOME/.config}/noctra/gadgets/[a-z]*(N*:t:r))
      case $words[3] in
        on | off) ;;
        bar | welcome) items=(on off) ;;
        quality) items=(auto high eco) ;;
        *) (( CURRENT == 3 )) && items=(on off bar welcome city world unit quality list new test) || items=() ;;
      esac
      ;;
    status) (( CURRENT == 3 )) && items=(add list remove) ;;
    scene) (( CURRENT == 3 )) && items=(pond space fire fireworks aurora code random saver); [[ $words[3] == saver ]] && items=(5 10 30 off) ;;
    workspace) (( CURRENT == 3 )) && items=(restore on off forget) ;;
    note) (( CURRENT == 3 )) && items=(show) ;;
    speed) (( CURRENT == 3 )) && items=(history --json) ;;
    focus) items=(25 50 stop status) ;;
    todo) (( CURRENT == 3 )) && items=(done) ;;
    doctor) items=(--fix) ;;
    run) (( CURRENT == 3 )) && items=(${(f)"$(noctra _tasks 2>/dev/null)"}) ;;
    env)
      case $words[3] in
        import | export | file) items=(.env*(N.)); [[ $words[3] != file ]] || items+=(off) ;;
        copy | clear) _directories; return ;;
        run) (( CURRENT > 3 )) && { shift 3 words; (( CURRENT -= 3 )); _normal; return } ;;
      esac
      (( CURRENT == 3 )) && items=(set show remove import export file copy list run clear)
      ;;
    db)
      [[ $words[CURRENT-1] == --on || CURRENT -eq 3 ]] && items=(*.(db|sqlite|sqlite3)(N.))
      (( CURRENT == 3 )) && items+=(list tables show query)
      (( CURRENT > 3 )) && [[ $words[CURRENT-1] != --on ]] && items=(--on --csv --json --limit)
      ;;
    new) (( CURRENT == 3 )) && items=(${(f)"$(noctra _templates)"}) ;;
    sync)
      case $words[3] in
        add) (( CURRENT > 3 )) && { _files; return } ;;
        remove) items=(${(f)"$(<${XDG_CONFIG_HOME:-$HOME/.config}/noctra/sync.list)"}) ;;
      esac
      (( CURRENT == 3 )) && items=(setup add remove list key off)
      ;;
    ssh) items=(${(f)"$(noctra _hosts)"}) ;;
    container) (( CURRENT == 3 )) && items=(${(f)"$(noctra _containers)"}) ;;
    lang) items=($NOCTRA_HOME/locales/*.sh(N:t:r)) ;;
    stack) items=($NOCTRA_HOME/config/mise/stacks/*.toml(N:t:r)) ;;
    restore) items=(${XDG_STATE_HOME:-$HOME/.local/state}/noctra/backups/*(N/:t)) ;;
    install) items=(--yes --lang --theme --stacks --name --config-only --tools --no-tools --desktop --no-desktop --no-shell --lean) ;;
    ai) (( CURRENT == 3 )) && items=(side setup forget until) || items=(claude openai mistral ollama claude-code) ;;
    project) _directories; return ;;
  esac
  (( $#items )) && compadd -a items
}
compdef _noctra_complete noctra

bindkey -e
# Without a terminal there is no line editor to extend.
if [[ -t 0 ]]; then
  (( $+commands[fzf] )) && _noctra_init fzf --zsh
  [[ -r $_noctra_plugins/fzf-tab/fzf-tab.plugin.zsh ]] && (( $+commands[fzf] )) &&
    source $_noctra_plugins/fzf-tab/fzf-tab.plugin.zsh
  _noctra_init atuin init zsh --disable-up-arrow
fi
_noctra_init zoxide init zsh

# ── Keys ─────────────────────────────────────────────────────────────
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word '^[[1;5D' backward-word
bindkey '^[[H' beginning-of-line '^[[F' end-of-line '^[[3~' delete-char
bindkey '^X^E' edit-command-line

# Alt+A turns the text in the command line into a command. It is never run automatically.
_noctra_ai_command() {
  [[ -n $BUFFER ]] || return 0
  local answer told
  told=$(mktemp) || return 1
  zle -R "󱙺 …"
  {
    # Hints go below the line, never into it.
    if answer=$(print -r -- "$BUFFER" | NO_COLOR=1 noctra _command 2>|$told); then
      # The request stays in the undo history: Ctrl+_ brings it back.
      BUFFER=$answer CURSOR=$#answer
    fi
    [[ ! -s $told ]] || zle -M -- "$(<$told)"
  } always {
    command rm -f -- $told
  }
}
zle -N _noctra_ai_command
bindkey '^[a' _noctra_ai_command

# Ctrl+Shift+I from terminals without a panel of their own, and Alt+I from all others. Inside tmux the keys never arrive here.
# zsh gives the command no input. tmux also draws through it and cannot use /dev/tty, so it gets the terminal of the output.
_noctra_ai_side() { zle -I; noctra ai side <&1; zle reset-prompt }
zle -N _noctra_ai_side
bindkey '^[[5790;90~' _noctra_ai_side '^[i' _noctra_ai_side

# ── Shortcuts ────────────────────────────────────────────────────────
if (( $+commands[eza] )); then
  alias ls='eza --icons=auto --group-directories-first'
  alias ll='ls -l --git --time-style=relative'
  alias la='ll -a'
  alias lt='ls --tree --level=2 --git-ignore'
fi
alias ..='cd ..' ...='cd ../..'
alias g=git gs='git st' ga='git add' gc='git commit' gd='git diff' gds='git diff --staged'
alias gl='git lg' gp='git push' gpl='git pull' gsw='git switch' gcm='noctra commit'
alias lg=lazygit v=nvim j=just p='noctra project' nr='noctra run' ai='noctra ai' b='bat --paging=never'

# An alias of the same name would break the definition of a function.
unalias mkcd btop md y 2>/dev/null
mkcd() { mkdir -p -- "$1" && cd -- "$1" }

# Without an own configuration btop uses the Noctra colours. Changes made inside btop are kept.
btop() {
  local own=${XDG_CONFIG_HOME:-$HOME/.config}/btop/btop.conf mine=${XDG_CONFIG_HOME:-$HOME/.config}/noctra/btop.conf
  if [[ -e $own || ! -r $_noctra_cache/theme/noctra.theme ]]; then
    command btop "$@"
  else
    [[ -e $mine ]] || print -l 'color_theme = "noctra"' 'theme_background = false' 'rounded_corners = true' >$mine
    command btop --config $mine --themes-dir $_noctra_cache/theme "$@"
  fi
}

# Markdown in the Noctra colours.
md() { glow ${GLAMOUR_STYLE:+-s} $GLAMOUR_STYLE "$@"; }

# File manager. The shell follows to the last folder.
y() {
  local tmp dir
  tmp=$(mktemp) || return
  yazi "$@" --cwd-file=$tmp
  dir=$(<$tmp)
  rm -f $tmp
  [[ -n $dir && $dir != $PWD ]] && cd -- $dir
}

# ── Appearance ───────────────────────────────────────────────────────
_noctra_init starship init zsh --print-full-init
source $NOCTRA_HOME/config/zsh/welcome.zsh
source $NOCTRA_HOME/config/zsh/look.zsh
source $NOCTRA_HOME/config/zsh/notify.zsh
[[ -r ${XDG_CONFIG_HOME:-$HOME/.config}/noctra/local.zsh ]] && source ${XDG_CONFIG_HOME:-$HOME/.config}/noctra/local.zsh

# ── Screensaver ──────────────────────────────────────────────────────
# In tmux it belongs to tmux. Here it starts when this shell waits for a command. Without the function zsh would end the shell.
# After local.zsh: a time limit or an alarm of the user stays.
if [[ -z $TMUX && -z $TMOUT && -z $functions[TRAPALRM] && $(cat $_noctra_cache/theme/saver 2>/dev/null) == [1-9]<-> ]]; then
  TRAPALRM() {
    # It may have been switched off or changed in another window.
    if [[ $(cat $_noctra_cache/theme/saver 2>/dev/null) != [1-9]<-> ]]; then
      unset TMOUT
      return
    fi
    TMOUT=$(<$_noctra_cache/theme/saver)
    $NOCTRA_HOME/bin/noctra scene --saver </dev/tty >/dev/tty 2>/dev/null
    zle && zle reset-prompt
  }
  # Never exported: it would end shells and scripts that start from here.
  typeset -g +x TMOUT
  TMOUT=$(<$_noctra_cache/theme/saver)
fi

# These two wrap the line editor and therefore come last.
[[ -r $_noctra_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source $_noctra_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r $_noctra_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
  source $_noctra_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
true
