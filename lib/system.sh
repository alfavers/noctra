# shellcheck shell=bash
# System packages and login shell: the only steps that need root.

# Uses sudo in a terminal and the graphical password dialog otherwise.
as_root() {
  info "$(t root_run "$*")"
  if [ "$(id -u)" = 0 ]; then
    "$@"
  elif has sudo && { [ -t 0 ] || sudo -n true 2>/dev/null; }; then
    sudo "$@"
  elif has pkexec && [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
    pkexec "$@"
  else
    err "$(t root_missing)"
    return 1
  fi
}

_system_missing() {
  local cmd
  if [ "$OS" = macos ]; then
    # Stubs in /usr/bin hide missing command line tools, and tar reads xz itself.
    xcode-select -p >/dev/null 2>&1 || echo 'Command Line Tools'
    return 0
  fi
  for cmd in zsh git curl tar xz unzip cc make; do
    has "$cmd" || printf '%s\n' "$cmd"
  done
  if [ -n "${WAYLAND_DISPLAY:-}" ] && ! has wl-copy; then
    printf 'wl-clipboard\n'
  fi
}

system_packages() {
  local missing pkgs=() item
  missing=$(_system_missing)
  if [ -z "$missing" ]; then
    ok "$(t system_complete)"
    return 0
  fi
  if [ "$OS" = macos ]; then
    warn "$(t system_macos "$(printf '%s' "$missing" | tr '\n' ' ')")"
    return 1
  fi
  for item in $missing; do
    case $item in
      cc) pkgs+=(gcc) ;;
      xz) if has apt-get; then pkgs+=(xz-utils); else pkgs+=(xz); fi ;;
      *) pkgs+=("$item") ;;
    esac
  done
  if has dnf; then
    as_root dnf install -y "${pkgs[@]}"
  elif has apt-get; then
    as_root apt-get update && as_root apt-get install -y "${pkgs[@]}"
  elif has pacman; then
    as_root pacman -S --needed --noconfirm "${pkgs[@]}"
  elif has zypper; then
    as_root zypper --non-interactive install "${pkgs[@]}"
  else
    err "$(t system_unknown "${pkgs[*]}")"
    return 1
  fi
}

login_shell() {
  if [ "$OS" = macos ]; then
    dscl . -read "/Users/$(id -un)" UserShell | cut -d' ' -f2
  else
    getent passwd "$(id -un)" | cut -d: -f7
  fi
}

set_login_shell() { # path
  if [ "$OS" = macos ]; then
    chsh -s "$1"
  else
    as_root usermod --shell "$1" "$(id -un)"
  fi
}

system_shell() {
  local zsh current
  current=$(login_shell)
  if [ "$(basename "$current")" = zsh ]; then
    ok "$(t shell_already)"
    return 0
  fi
  # Prefer the path the system lists as a valid login shell.
  zsh=$(grep -E '/zsh$' /etc/shells 2>/dev/null | head -n 1) || true
  [ -x "$zsh" ] || {
    err "$(t shell_not_listed)"
    return 1
  }
  # Never switch to a shell that does not start.
  if [ "$("$zsh" -ic 'print noctra-ok' 2>/dev/null </dev/null | tail -n 1)" != noctra-ok ]; then
    err "$(t shell_broken)"
    return 1
  fi
  confirm "$(t shell_confirm "$zsh")" || {
    info "$(t shell_skipped)"
    return 0
  }
  # Remember the old shell first, uninstall needs it.
  mkdir -p "$NOCTRA_STATE" && printf '%s\n' "$current" >"$NOCTRA_STATE/login-shell" || return 1
  set_login_shell "$zsh" || {
    rm -f "$NOCTRA_STATE/login-shell"
    return 1
  }
  ok "$(t shell_set)"
}
