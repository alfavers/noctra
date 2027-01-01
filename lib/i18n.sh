# shellcheck shell=bash
# Translations: locales/<code>.sh defines MSG_<key>. English is the fallback.

i18n_available() {
  local file
  for file in "$NOCTRA_HOME"/locales/*.sh; do
    basename "$file" .sh
  done
}

i18n_detect() {
  local lang
  lang=$(conf_get lang)
  [ -n "$lang" ] || lang=${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}
  lang=${lang%%[_.@-]*}
  case $lang in
    *[!a-z]* | '') lang=en ;;
  esac
  [ -f "$NOCTRA_HOME/locales/$lang.sh" ] || lang=en
  printf '%s' "$lang"
}

# The language of the desktop, for systems whose shell has none: often on macOS, and with Ubuntu in WSL.
# Asking takes a moment, so the installer does it once and keeps the answer.
i18n_system() {
  local lang list=
  [ -z "$(conf_get lang)" ] || return 0
  case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in '' | C | C.* | POSIX) ;; *) return 0 ;; esac
  if [ "$OS" = macos ]; then
    list=$(defaults read -g AppleLanguages 2>/dev/null | LC_ALL=C sed -n 's/^[^a-z]*\([a-z][a-z]*\).*/\1/p') || list=
  elif is_wsl; then
    list=$(_powershell '(Get-UICulture).TwoLetterISOLanguageName' 2>/dev/null) || list=
  fi
  # The user may have named several, the first one with a translation wins.
  for lang in $list; do
    if i18n_available | in_list "$lang"; then
      printf '%s' "$lang"
      return 0
    fi
  done
}

i18n_load() {
  NOCTRA_LANG=${1:-$(i18n_detect)}
  # shellcheck source=/dev/null
  . "$NOCTRA_HOME/locales/en.sh"
  # shellcheck source=/dev/null
  [ "$NOCTRA_LANG" = en ] || . "$NOCTRA_HOME/locales/$NOCTRA_LANG.sh"
}

t() { # key [args...]
  local var=MSG_$1
  shift
  # Part of a name can come from a setting, and bash runs commands inside of an index like x[$(command)].
  case $var in
    *[!A-Za-z0-9_]*)
      printf '%s' "$var"
      return 0
      ;;
  esac
  # Message strings are the format; they come from this repository only.
  # shellcheck disable=SC2059
  printf "${!var:-$var}" "$@"
}

cmd_lang() {
  local lang=${1:-} code
  if [ -z "$lang" ]; then
    for code in $(i18n_available); do
      [ "$code" = "$NOCTRA_LANG" ] && printf '* %s\n' "$code" || printf '  %s\n' "$code"
    done
    return 0
  fi
  if ! i18n_available | in_list "$lang"; then
    err "$(t lang_unknown "$lang" "$(i18n_available | tr '\n' ' ')")"
    return 2
  fi
  conf_set lang "$lang"
  i18n_load "$lang"
  theme_alone shell_strings "$(conf_get theme night)"
  ok "$(t lang_set "$lang")"
}
