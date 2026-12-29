# shellcheck shell=bash
# Diagnosis, start-up time and key overview.

DOCTOR_BAD=0

check() { # label hint command...
  local label=$1 hint=$2
  shift 2
  if "$@" >/dev/null 2>&1; then
    ok "$label"
  else
    err "$label"
    info "→ $hint"
    DOCTOR_BAD=$((DOCTOR_BAD + 1))
  fi
}

_login_is_zsh() { [ "$(basename "$(login_shell)")" = zsh ]; }
_utf8() { [ "$(locale charmap 2>/dev/null)" = UTF-8 ]; }
_zsh_starts() { [ -z "$(zsh -ic exit 2>&1 </dev/null)" ]; }
# An identity per folder (includeIf) or for the whole computer counts as well.
_git_identity() {
  { git config --includes user.name && git config --includes user.email; } ||
    git config --get-regexp '^includeif\.'
}
_font_there() { [ -f "$(font_dir)/.version" ]; }

cmd_doctor() {
  local tool file path i=0 missing=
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
  for tool in $missing; do check "$tool" "noctra install" has "$tool"; done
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
  check "$(t doctor_font)" "noctra install" _font_there
  tool=$(terminal_name)
  case $tool in
    kitty | iTerm2 | Ghostty | WezTerm | Alacritty | "Windows Terminal" | Ptyxis | "GNOME Terminal") check "$(t doctor_terminal "$tool")" "$(t doctor_terminal_hint)" terminal_ready "$tool" ;;
    Terminal.app) if apple_ready; then info "Terminal: $tool"; else warn "$(t terminal_apple_old)"; fi ;;
    ?*) info "Terminal: $tool" ;;
  esac
  step "$(t doctor_shell)"
  check "$(t doctor_zsh)" "zsh -ic exit" _zsh_starts
  check "$(t doctor_login)" "noctra install" _login_is_zsh
  check "$(t doctor_utf8)" "locale" _utf8
  echo
  if [ "$DOCTOR_BAD" -gt 0 ]; then
    err "$(t doctor_bad "$DOCTOR_BAD")"
    return 1
  fi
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
