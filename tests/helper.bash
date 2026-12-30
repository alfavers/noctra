# zsh -d in the tests skips /etc/zsh/zshrc: on some systems it prints messages of its own.
# Started from a terminal with Noctra, the tests must not see its settings.
clean_env() {
  local name
  for name in $(compgen -e | grep -E '^(_*MISE|NOCTRA|STARSHIP|LG_|FZF_|ATUIN_|BAT_|YAZI_|RIPGREP_|PTYXIS_|TERM_PROGRAM|LC_TERMINAL|ITERM_|KITTY_|ALACRITTY_|GNOME_TERMINAL_|WT_|TMUX)'); do unset "$name"; done
}

# Every test runs in its own empty home directory.
setup() {
  clean_env
  ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd -P)
  HOME=$(cd "$BATS_TEST_TMPDIR" && pwd -P)/home
  mkdir -p "$HOME"
  export HOME ROOT LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 NOCTRA_YES=1
  export DBUS_SESSION_BUS_ADDRESS=disabled: # never the keyring or the settings of the real user
  export TMUX_TMPDIR=$HOME                  # nor the tmux
  unset NOCTRA_SETTINGS_TEST XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME ZDOTDIR LC_MESSAGES
  cd "$HOME" || return 1
}

# A new shell may still count commits in the background. It must be done before its home folder goes away.
background_done() {
  for _ in $(seq 50); do
    ls "$HOME"/.cache/noctra/gadgets/*.lock >/dev/null 2>&1 || break
    sleep 0.1
  done
}

teardown() { background_done; }

noctra() { "$ROOT/bin/noctra" "$@"; }

# Content checksum of all user files, without the directories Noctra owns.
snapshot() {
  find "$HOME" -type f ! -path '*/noctra/*' -exec cksum {} + | sort
}
