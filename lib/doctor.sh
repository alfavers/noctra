# shellcheck shell=bash
# Diagnosis, start-up time and key overview.

DOCTOR_BAD=0
# What "noctra doctor --fix" can do about it: all, config or nothing, the terminals to switch over and the login shell.
DOCTOR_INSTALL=
DOCTOR_TERMINAL=
DOCTOR_LOGIN=0

check() { # label hint command...
  local label=$1 hint=$2
  shift 2
  if "$@" >/dev/null 2>&1; then
    ok "$label"
  else
    err "$label"
    info "→ $hint"
    DOCTOR_BAD=$((DOCTOR_BAD + 1))
    case $hint in
      'noctra install --config-only'* | 'noctra theme'*) DOCTOR_INSTALL=${DOCTOR_INSTALL:-config} ;;
      'noctra install'*) DOCTOR_INSTALL=all ;;
    esac
  fi
}

_login_is_zsh() { [ "$(basename "$(login_shell)")" = zsh ]; }
_utf8() { [ "$(locale charmap 2>/dev/null)" = UTF-8 ]; }
# With a terminal of its own: without one, zsh complains about options like zle that are fine in every window. Questions
# get Ctrl+D as their answer, what goes to the terminal itself is no message, and nobody wants a new tmux from this.
_zsh_starts() {
  local file status=1
  file=$(mktemp) || return 1
  # shellcheck disable=SC2016
  TMUX=${TMUX:-none} zsh -fc 'zmodload zsh/zpty || exit 1
    zpty -b Z "zsh -ic exit >${(q)1} 2>&1"
    repeat 300; do
      zpty -n -w Z "${(#):-4}" 2>/dev/null
      while zpty -r Z line; do :; done 2>/dev/null
      zpty -t Z 2>/dev/null || exit 0
      sleep 0.05
    done
    zpty -d Z; exit 1' - "$file" && [ ! -s "$file" ] && status=0
  rm -f "$file"
  return "$status"
}
# An identity per folder (includeIf) or for the whole computer counts as well.
_git_identity() {
  { git config --includes user.name && git config --includes user.email; } ||
    git config --get-regexp '^includeif\.'
}
_font_there() { [ -f "$(font_dir)/.version" ]; }

# Repairs what Noctra can repair and checks again. Changing the login shell always needs a yes of its own.
doctor_fix() {
  local failed=0 name
  step "$(t doctor_fixing)"
  case $DOCTOR_INSTALL in
    all) "$NOCTRA_HOME/bin/noctra" install --yes --no-shell || failed=1 ;;
    config) "$NOCTRA_HOME/bin/noctra" install --yes --config-only || failed=1 ;;
  esac
  if [ "$DOCTOR_LOGIN" = 1 ] && [ -t 0 ]; then system_shell || failed=1; fi
  while IFS= read -r name; do
    [ -z "$name" ] || terminal_activate "$name" || failed=1
  done <<EOF
$DOCTOR_TERMINAL
EOF
  return "$failed"
}

cmd_doctor() { # [--fix]
  local tool file path choice i=0 missing='' fix=${1:-}
  case $fix in
    '' | --fix | --again) ;;
    *)
      err "$(t option_unknown "$fix")"
      return 2
      ;;
  esac
  DOCTOR_BAD=0 DOCTOR_INSTALL='' DOCTOR_TERMINAL='' DOCTOR_LOGIN=0
  path=$PATH
  if has mise; then
    path=$(cd "$HOME" && mise bin-paths 2>/dev/null | tr '\n' ':' || true)$PATH
  fi
  PATH=$path
  step "$(t doctor_tools)"
  for tool in zsh git tmux mise starship atuin zoxide fzf eza bat fd rg delta lazygit nvim yazi btop jq yq; do
    if has "$tool"; then
      # Five to a line: what works needs little room.
      if [ $((i % 5)) -eq 0 ]; then
        [ "$i" -eq 0 ] || echo
        printf '  '
      fi
      printf '%s✓%s %-11s' "$C_OK" "$C_RESET" "$tool"
      i=$((i + 1))
    else
      missing="$missing$tool "
    fi
  done
  echo
  for tool in $missing; do
    # Noctra cannot install it there, and everything else works without it.
    if [ "$OS-$tool" = macos-btop ]; then info "btop: brew install btop"; else check "$tool" "noctra install" has "$tool"; fi
  done
  check "mise config" "mise ls" mise ls
  step "$(t doctor_config)"
  while IFS= read -r file; do
    path=$file
    case $file in "$HOME"/*) path="~${file#"$HOME"}" ;; esac
    check "$path" "noctra install --config-only" block_has "$file"
  done <<EOF
$(managed_files)
EOF
  check "$(t doctor_git)" 'git config --global user.name "…" && git config --global user.email "…"' _git_identity
  check "$(t doctor_theme)" "noctra theme night" test -s "$THEME_DIR/starship.toml"
  if look_on && [ -f "$LOOK_UNIT" ]; then check "$(t look_item)" "noctra theme auto" systemctl --user is-active -q noctra-look.service; fi
  check "$(t doctor_font)" "noctra install" _font_there
  tool=$(terminal_name)
  case $tool in
    kitty | iTerm2 | Ghostty | WezTerm | Alacritty | "Windows Terminal" | Ptyxis | "GNOME Terminal" | Tilix | Foot | Konsole | Terminator | "Xfce Terminal" | "COSMIC Terminal") check "$(t doctor_terminal "$tool")" "$(t doctor_terminal_hint)" terminal_ready "$tool" ;;
    Terminal.app) if apple_ready; then check "$(t doctor_terminal "$tool")" "$(t doctor_terminal_hint)" terminal_ready "$tool"; else warn "$(t terminal_apple_old)"; fi ;;
    ?*) info "Terminal: $tool" ;;
  esac
  while IFS= read -r file; do
    if [ -z "$file" ] || { [ "$file" != "$tool" ] && terminal_active "$file"; }; then continue; fi
    ! _terminal_inside "$file" || [ "$file" = "$tool" ] || continue
    choice=$(conf_get "$(_terminal_key "$file")")
    if [ "$file" = "$tool" ] && { [ -z "$choice" ] || terminal_active "$file"; }; then
      check "$(t doctor_default "$file")" "noctra doctor --fix" terminal_active "$file"
    elif [ "$file" = "$tool" ] || [ -z "$choice" ]; then
      # Another default that the user has chosen is no error.
      info "$(t terminal_profile "$file")"
    else
      continue
    fi
    terminal_active "$file" || DOCTOR_TERMINAL="$DOCTOR_TERMINAL$file
"
  done <<EOF
$(_terminal_switchable)
EOF
  ! { gnome_old_fonts "$tool" && terminal_active "$tool"; } || warn "$(t terminal_old_fonts "$tool" "$tool")"
  step "$(t doctor_shell)"
  check "$(t doctor_zsh)" "zsh -ic exit" _zsh_starts
  _login_is_zsh || DOCTOR_LOGIN=1
  check "$(t doctor_login)" "noctra doctor --fix" _login_is_zsh
  check "$(t doctor_utf8)" "locale" _utf8
  # The choice of the user, so it is only named.
  tool=$(tmux show-options -gv default-shell 2>/dev/null) || tool=
  # With a command of its own, tmux does not use this shell.
  [ -z "$(tmux show-options -gv default-command 2>/dev/null)" ] || tool=
  case $tool in
    '' | */zsh) ;;
    *) info "$(t doctor_tmux "${tool##*/}" "$(_tmux_conf)" "set -g default-shell $(command -v zsh)")" ;;
  esac
  echo
  [ "$DOCTOR_BAD" -eq 0 ] || err "$(t doctor_bad "$DOCTOR_BAD")"
  if [ "$fix" != --again ] && [ "$DOCTOR_INSTALL$DOCTOR_TERMINAL$DOCTOR_LOGIN" != 0 ]; then
    if [ "$fix" = --fix ]; then
      doctor_fix || true
      cmd_doctor --again
      return
    elif [ "$DOCTOR_BAD" -gt 0 ] && [ -t 0 ] && [ -t 1 ]; then
      if confirm "$(t doctor_ask)"; then
        doctor_fix || true
        cmd_doctor --again
        return
      fi
      # A no counts for the terminal as well, it is not asked again.
      if printf '%s' "$DOCTOR_TERMINAL" | in_list "$tool"; then conf_set "$(_terminal_key "$tool")" off; fi
    fi
  fi
  [ "$DOCTOR_BAD" -eq 0 ] || return 1
  ok "$(t doctor_good)"
}

cmd_bench() {
  # shellcheck disable=SC2016
  zsh -fc '
    # A pseudo terminal, so that the complete line editor is part of the measurement.
    zmodload zsh/datetime zsh/zpty
    typeset -a runs
    run() { zpty shell zsh -ic exit; while zpty -r shell line 2>/dev/null; do :; done; zpty -d shell }
    run
    repeat 20 { s=$EPOCHREALTIME; run; runs+=($(( (EPOCHREALTIME - s) * 1000 ))) }
    runs=(${(on)runs})
    printf "min %.0f ms · median %.0f ms · max %.0f ms\n" $runs[1] $runs[10] $runs[-1]'
}

cmd_keys() {
  local line key width=0
  while IFS= read -r line; do
    key=${line%%::*}
    [ "${#key}" -le "$width" ] || width=${#key}
  done <<EOF
$(t keys_table)
EOF
  while IFS= read -r line; do
    key=${line%%::*}
    # printf counts bytes, so umlauts would break the columns.
    printf '  %s%s%s%*s%s\n' "$C_ACCENT" "$key" "$C_RESET" $((width + 3 - ${#key})) '' "${line##*::}"
  done <<EOF
$(t keys_table)
EOF
}
