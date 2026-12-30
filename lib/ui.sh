# shellcheck shell=bash disable=SC2034
# Terminal output and prompts.

C_RESET='' C_BOLD='' C_DIM='' C_ACCENT='' C_OK='' C_WARN='' C_ERR=''
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
  C_RESET=$'\e[0m' C_BOLD=$'\e[1m' C_DIM=$'\e[2m' C_ACCENT=$'\e[35m'
  C_OK=$'\e[32m' C_WARN=$'\e[33m' C_ERR=$'\e[31m'
fi

NOCTRA_YES=${NOCTRA_YES:-0}

step() { printf '\n%s▸ %s%s\n' "$C_BOLD$C_ACCENT" "$1" "$C_RESET"; }
info() { printf '  %s%s%s\n' "$C_DIM" "$1" "$C_RESET"; }
ok() { printf '  %s✓%s %s\n' "$C_OK" "$C_RESET" "$1"; }
warn() { printf '  %s!%s %s\n' "$C_WARN" "$C_RESET" "$1" >&2; }
err() { printf '  %s✗%s %s\n' "$C_ERR" "$C_RESET" "$1" >&2; }

# Without a terminal and without --yes the answer is always no.
confirm() { # question
  [ "$NOCTRA_YES" != 1 ] || return 0
  [ -t 0 ] || return 1
  local answer
  printf '  %s?%s %s %s ' "$C_ACCENT" "$C_RESET" "$1" "$(t yes_no_hint)"
  read -r answer || return 1
  case $answer in
    # Whole words only: "stop" and "skip" are no consent.
    [yY] | [yY]es | [jJ] | [jJ]a | [sS] | [sS]i | [sS]í | [sS]ì | [sS]im | [oO] | [oO]ui | [eE] | [eE]vet) return 0 ;;
    *) return 1 ;;
  esac
}
