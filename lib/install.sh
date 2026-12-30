# shellcheck shell=bash disable=SC2034,SC2153
# Install, update and uninstall.

FAILED=0

try() { # title command...
  step "$1"
  shift
  "$@" || {
    FAILED=$((FAILED + 1))
    warn "$(t step_failed)"
  }
}

_tmux_conf() {
  if [ -f "$HOME/.tmux.conf" ]; then
    printf '%s' "$HOME/.tmux.conf"
  else
    printf '%s' "$CONFIG_ROOT/tmux/tmux.conf"
  fi
}

_git_conf() {
  if [ -f "$HOME/.gitconfig" ] || [ ! -f "$CONFIG_ROOT/git/config" ]; then
    printf '%s' "$HOME/.gitconfig"
  else
    printf '%s' "$CONFIG_ROOT/git/config"
  fi
}

_zshrc() { printf '%s' "${ZDOTDIR:-$HOME}/.zshrc"; }

managed_files() {
  _zshrc && echo
  printf '%s\n' "$CONFIG_ROOT/kitty/kitty.conf"
  _tmux_conf && echo
  _git_conf && echo
  terminal_files
}

config_blocks() {
  local c=$NOCTRA_HOME/config shell=
  # kitty must never start a shell that is not there.
  ! has zsh || shell='
shell zsh'
  block_set "$(_zshrc)" "source \"$c/zsh/init.zsh\"" &&
    block_set "$CONFIG_ROOT/kitty/kitty.conf" "include $c/kitty/kitty.conf
include $THEME_DIR/kitty.conf$shell" &&
    block_set "$(_tmux_conf)" "source-file \"$c/tmux/tmux.conf\"
source-file -q \"$THEME_DIR/tmux.conf\"" &&
    block_set "$(_git_conf)" "[include]
	path = \"$c/git/config\"
	path = \"$THEME_DIR/git.conf\"" &&
    terminal_config
}

# Files that belong to Noctra alone.
config_links() {
  mkdir -p "$NOCTRA_BIN" "$NOCTRA_CONFIG"
  ln -sf "$NOCTRA_HOME/bin/noctra" "$NOCTRA_BIN/noctra"
  if [ -L "$CONFIG_ROOT/noctra-nvim" ] || [ ! -e "$CONFIG_ROOT/noctra-nvim" ]; then
    ln -sfn "$NOCTRA_HOME/config/nvim" "$CONFIG_ROOT/noctra-nvim"
  fi
  if [ ! -e "$NOCTRA_CONFIG/local.zsh" ]; then
    printf '# %s\n' "$(t local_zsh)" >"$NOCTRA_CONFIG/local.zsh"
  fi
}

step_tools() { tools_mise && tools_config && tools_install; }
step_theme() {
  # Again after an uninstall, and after an update the service may have to look different.
  if look_on; then look_start || true; fi
  theme_alone theme_refresh && ok "$(conf_get theme night)"
}
step_config() { rm -rf "$NOCTRA_CACHE/init" && config_links && config_blocks; }

# Loads the editor plugins now instead of at the first start.
step_editor() {
  # A tool that could not be installed is not tried again here: the editor works without it.
  (cd "$HOME" && MISE_EXEC_AUTO_INSTALL=false NVIM_APPNAME=noctra-nvim mise exec -- nvim --headless +NoctraParsers +qa) && ok Neovim
}

cmd_install() {
  local lang='' found='' theme='' stacks='' name='' stack only=0 lean=0 tools desktop shell=1
  git_own
  # Remembered, so that an update does not bring back what was left out.
  tools=$(conf_get tools 1)
  desktop=$(conf_get desktop 1)
  while [ $# -gt 0 ]; do
    case $1 in
      -y | --yes) NOCTRA_YES=1 ;;
      --config-only) only=1 ;;
      --lean) lean=1 ;;
      --no-tools) tools=0 ;;
      --tools) tools=1 ;;
      --no-desktop) desktop=0 ;;
      --desktop) desktop=1 ;;
      --no-shell) shell=0 ;;
      --lang | --theme | --stacks | --name)
        [ $# -ge 2 ] || {
          err "$(t option_value "$1")"
          return 2
        }
        case $1 in
          --lang) lang=$2 ;;
          --theme) theme=$2 ;;
          --stacks) stacks=$2 ;;
          --name) name=$2 ;;
        esac
        shift
        ;;
      -h | --help)
        t install_usage
        echo
        return 0
        ;;
      *)
        err "$(t option_unknown "$1")"
        return 2
        ;;
    esac
    shift
  done

  # Check every choice before anything is changed.
  if [ -n "$theme" ] && ! theme_available | in_list "$theme"; then
    err "$(t theme_unknown "$theme" "$(theme_available | tr '\n' ' ')")"
    return 2
  fi
  # Accepts "a,b", "a b" and "a, b".
  stacks=$(printf '%s' "$stacks" | tr -s ', ' ',' | sed 's/^,//;s/,$//')
  for stack in $(printf '%s' "$stacks" | tr ',' ' '); do
    stack_check "$stack" || return 2
  done
  if [ -n "$lang" ]; then
    cmd_lang "$lang" || return 2
  else
    found=$(i18n_system)
    [ -z "$found" ] || i18n_load "$found"
  fi

  if [ "$lean" = 0 ]; then
    banner
    printf '\n  %s\n' "$(t install_intro)"
  fi
  confirm "$(t install_confirm)" || {
    info "$(t aborted)"
    return 1
  }
  [ -z "$found" ] || conf_set lang "$found"

  if [ -n "$theme" ]; then
    look_off
    conf_set theme "$theme"
  fi
  [ -z "$name" ] || conf_set name "$(printf '%s' "$name" | tr -d '[:cntrl:]')"
  if [ "$lean" = 1 ]; then
    lean_install
    return
  fi
  conf_set tools "$tools"
  conf_set desktop "$desktop"
  if [ -n "$stacks" ]; then
    conf_set stacks "$stacks"
  elif [ -z "$(conf_get stacks)" ]; then
    conf_set stacks node,python
  fi

  if [ "$only" = 0 ]; then
    try "$(t step_system)" system_packages
    [ "$tools" = 0 ] || try "$(t step_tools)" step_tools
    try "$(t step_plugins)" tools_plugins
    if [ "$desktop" = 1 ]; then
      try "$(t step_font)" tools_font
      if is_wsl; then
        try "Windows Terminal" wsl_font
      else
        try "$(t step_kitty)" tools_kitty
      fi
    fi
  fi
  try "$(t step_theme)" step_theme
  try "$(t step_config)" step_config
  if [ "$only" = 0 ] && [ "$tools" = 1 ]; then
    try "$(t step_editor)" step_editor
  fi
  if [ "$only" = 0 ] && [ "$shell" = 1 ]; then
    try "$(t step_shell)" system_shell
  fi

  echo
  if [ "$FAILED" -gt 0 ]; then
    err "$(t install_failed "$FAILED")"
    return 1
  fi
  if is_wsl && wsl_ready; then ok "$(t wsl_done "Noctra ($WSL_DISTRO_NAME)")"; else ok "$(t install_done)"; fi
}

cmd_update() {
  git_own
  if [ -n "$(git -C "$NOCTRA_HOME" status --porcelain)" ]; then
    err "$(t update_dirty "$NOCTRA_HOME")"
    return 1
  fi
  step "$(t step_update)"
  git -C "$NOCTRA_HOME" pull --ff-only || return 1
  # The new version installs itself.
  exec "$NOCTRA_HOME/bin/noctra" install --yes --no-shell "$@"
}

cmd_uninstall() {
  local file old
  [ "${1:-}" != --yes ] || NOCTRA_YES=1
  info "$(t uninstall_intro)"
  confirm "$(t uninstall_confirm)" || return 1

  # Leave the login shell usable first.
  old=$(cat "$NOCTRA_STATE/login-shell" 2>/dev/null) || true
  if [ -n "$old" ] && [ "$(login_shell)" != "$old" ]; then
    set_login_shell "$old" || return 1
    rm -f "$NOCTRA_STATE/login-shell"
  fi
  while IFS= read -r file; do
    block_remove "$file" || return 1
  done <<EOF
$({
    cat "$NOCTRA_STATE/managed" 2>/dev/null
    managed_files
  } | sort -u)
EOF
  rm -rf "$NOCTRA_STATE/blocks" "$NOCTRA_STATE/managed"
  rm -f "$NOCTRA_BIN/noctra" "$MISE_CONF"/noctra.toml "$MISE_CONF"/noctra-*.toml "$NOCTRA_STATE/created"
  rm -rf "$HOME/.cache/noctra-lean"
  look_stop
  [ ! -L "$CONFIG_ROOT/noctra-nvim" ] || rm -f "$CONFIG_ROOT/noctra-nvim"
  terminal_remove
  rm -rf "$NOCTRA_CACHE" "$NOCTRA_PLUGINS"
  ok "$(t uninstall_done "$NOCTRA_HOME" "$NOCTRA_CONFIG" "$NOCTRA_STATE")"
}
