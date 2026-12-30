# shellcheck shell=bash disable=SC2034,SC2153
# Developer tools and language stacks, all in the home directory.

MISE_VERSION=2026.12.21
FONT_VERSION=3.5.1
FONT_SHA=04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf
KITTY_VERSION=0.51.1
MISE_CONF=$CONFIG_ROOT/mise/conf.d

_mise_sha() {
  case $OS-$ARCH in
    linux-x64) echo 43f7f3f2176f0cbf5ff69345604c86d55d6dacf062a73c5a4805b952afe406c0 ;;
    linux-arm64) echo fefd730df3d53ff0049cc8d376c7e06fe982cce05db4dbbfd617494c2d805f18 ;;
    macos-x64) echo 981f156b5acbd15b3efe167e7904f8c9a19f132854886898088d72b832964510 ;;
    macos-arm64) echo 69a8f8d4fa69a53dfda560532c09bc9247bbbdcd2a866ab174ba3438bd33994b ;;
  esac
}

tools_mise() {
  local tmp
  if has mise; then
    ok "mise $(mise --version 2>/dev/null | cut -d' ' -f1)"
    return 0
  fi
  mkdir -p "$NOCTRA_BIN"
  tmp=$(mktemp "$NOCTRA_BIN/.mise.XXXXXX")
  if ! fetch "https://github.com/jdx/mise/releases/download/v$MISE_VERSION/mise-v$MISE_VERSION-$OS-$ARCH" \
    "$(_mise_sha)" "$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  chmod 755 "$tmp" && mv "$tmp" "$NOCTRA_BIN/mise" || return 1
  ok "mise $MISE_VERSION"
}

stack_available() {
  local file
  for file in "$NOCTRA_HOME"/config/mise/stacks/*.toml; do
    basename "$file" .toml
  done
}

# The tools of all environments, for a shell that was opened before they were installed.
tools_env() {
  local vars
  if has mise && vars=$(cd "$HOME" && mise env -s bash 2>/dev/null); then eval "$vars"; fi
}

# "name version" of every tool, for the menu.
stack_tools() { # name
  awk '
    function show(name, version) { gsub(/"|http:/, "", name); printf "%s%s %s", (n++ ? " · " : ""), name, version }
    /^\[/ { skip = /\.platforms\]/ }
    skip { next }
    /^\[tools\."/ { split($0, part, "\""); section = part[2]; next }
    /^\[/ { section = ""; next }
    section != "" && /^version = / { split($0, part, "\""); show(section, part[2]); next }
    / = \{ version = "/ { split($0, part, "version = \""); split(part[2], v, "\""); sub(/ = .*/, ""); show($0, v[1]); next }
    / = "/ { name = $0; sub(/ = .*/, "", name); split($0, part, "= \""); sub(/".*/, "", part[2]); show(name, part[2]) }
    END { print "" }
  ' "$NOCTRA_HOME/config/mise/stacks/$1.toml"
}

# Copies the pinned versions of the core tools and the chosen stacks.
tools_config() {
  local stack
  mkdir -p "$MISE_CONF" && cp "$NOCTRA_HOME/config/mise/core.toml" "$MISE_CONF/noctra.toml" || return 1
  for stack in $(stack_available); do
    if stack_enabled "$stack"; then
      cp "$NOCTRA_HOME/config/mise/stacks/$stack.toml" "$MISE_CONF/noctra-$stack.toml" || return 1
    else
      rm -f "$MISE_CONF/noctra-$stack.toml"
    fi
  done
}

stack_enabled() { # name
  case ",$(conf_get stacks)," in
    *,"$1",*) return 0 ;;
    *) return 1 ;;
  esac
}

# Runs in $HOME so that a project configuration is not installed by accident.
tools_install() {
  (cd "$HOME" && mise install --yes) || return 1
  [ "$OS" != macos ] || has btop || info "btop: brew install btop"
}

tools_plugins() {
  local name repo commit
  mkdir -p "$NOCTRA_PLUGINS"
  while read -r name repo commit; do
    case $name in '' | '#'*) continue ;; esac
    git_pin "https://github.com/$repo" "$commit" "$NOCTRA_PLUGINS/$name" || return 1
    ok "$name"
  done <"$NOCTRA_HOME/config/zsh/plugins.txt"
}

font_dir() {
  if [ "$OS" = macos ]; then
    printf '%s' "$HOME/Library/Fonts/noctra"
  else
    printf '%s' "$NOCTRA_DATA/fonts/noctra"
  fi
}

tools_font() {
  local dir tmp
  dir=$(font_dir)
  if [ "$(cat "$dir/.version" 2>/dev/null)" = "$FONT_VERSION" ]; then
    ok "JetBrainsMono Nerd Font $FONT_VERSION"
    return 0
  fi
  tmp=$(mktemp -d)
  if ! fetch "https://github.com/ryanoasis/nerd-fonts/releases/download/v$FONT_VERSION/JetBrainsMono.tar.xz" \
    "$FONT_SHA" "$tmp/font.tar.xz" ||
    ! mkdir "$tmp/font" ||
    ! tar -xJf "$tmp/font.tar.xz" -C "$tmp/font"; then
    rm -rf "$tmp"
    return 1
  fi
  if ! mkdir -p "$dir" || ! cp "$tmp"/font/JetBrainsMonoNerdFont-*.ttf "$dir/"; then
    rm -rf "$tmp"
    return 1
  fi
  rm -rf "$tmp"
  printf '%s\n' "$FONT_VERSION" >"$dir/.version"
  ! has fc-cache || fc-cache -f "$dir"
  ok "JetBrainsMono Nerd Font $FONT_VERSION"
}

tools_kitty() {
  local tmp sha arch app=$HOME/.local/kitty.app apps=$NOCTRA_DATA/applications name
  if [ "$OS" = macos ]; then
    if [ -d /Applications/kitty.app ]; then
      ok kitty
    elif has brew; then
      brew install --cask kitty
    else
      warn "$(t kitty_macos)"
    fi
    return
  fi
  if has kitty && [ ! -d "$app" ]; then
    ok "$(kitty --version | cut -d' ' -f1-2)"
    return 0
  fi
  if [ "$("$app/bin/kitty" --version 2>/dev/null | cut -d' ' -f2)" != "$KITTY_VERSION" ]; then
    case $ARCH in
      arm64) arch=arm64 sha=9c3e8e38a5068c511e3a94e065cbd2c5af4922d76d2d205d5084018e8572648d ;;
      *) arch=x86_64 sha=d309be978f017dbdcccae175d281092fefe7c8bc64478fa620581604ab0b53c0 ;;
    esac
    tmp=$(mktemp -d)
    if ! fetch "https://github.com/kovidgoyal/kitty/releases/download/v$KITTY_VERSION/kitty-$KITTY_VERSION-$arch.txz" \
      "$sha" "$tmp/kitty.txz" ||
      ! mkdir -p "$app.new" ||
      ! tar -xJf "$tmp/kitty.txz" -C "$app.new"; then
      rm -rf "$tmp" "$app.new"
      return 1
    fi
    rm -rf "$tmp" "$app"
    mv "$app.new" "$app" || return 1
  fi
  mkdir -p "$NOCTRA_BIN" "$apps"
  ln -sf "$app/bin/kitty" "$NOCTRA_BIN/kitty"
  ln -sf "$app/bin/kitten" "$NOCTRA_BIN/kitten"
  for name in kitty kitty-open; do
    sed -e "s|^Icon=kitty|Icon=$app/share/icons/hicolor/256x256/apps/kitty.png|" \
      -e "s|^TryExec=kitty|TryExec=$app/bin/kitty|" -e "s|^Exec=kitty|Exec=$app/bin/kitty|" \
      "$app/share/applications/$name.desktop" >"$apps/$name.desktop"
  done
  ok "kitty $KITTY_VERSION"
}

cmd_stack() {
  local stack list
  if [ $# -eq 0 ]; then
    for stack in $(stack_available); do
      stack_enabled "$stack" && printf '* %s\n' "$stack" || printf '  %s\n' "$stack"
    done
    return 0
  fi
  list=$(conf_get stacks)
  for stack in "$@"; do
    stack_check "$stack" || return 2
    stack_enabled "$stack" || list=${list:+$list,}$stack
    conf_set stacks "$list"
  done
  tools_mise && tools_config && tools_install || return 1
  # The syntax of the new languages. Without it the languages still work.
  ! has nvim || step_editor || warn "$(t step_failed)"
  ok "$(t stack_done "$list")"
}

stack_check() { # name
  stack_available | in_list "$1" || {
    err "$(t stack_unknown "$1" "$(stack_available | tr '\n' ' ')")"
    return 1
  }
}
