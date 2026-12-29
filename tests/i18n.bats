load helper

keys() { sed -n 's/^MSG_\([a-z0-9_]*\)=.*/\1/p' "$1" | sort; }

# Order of placeholders per message, one line each.
placeholders() {
  bash -c '. "$1"; for v in $(compgen -v MSG_ | sort); do
    printf "%s %s\n" "$v" "$(printf "%s" "${!v}" | grep -o "%." | tr -d "\n")"; done' _ "$1"
}

@test "all languages have the same keys" {
  for file in "$ROOT"/locales/*.sh; do
    diff <(keys "$ROOT/locales/en.sh") <(keys "$file")
  done
}

@test "all languages have the same placeholders" {
  for file in "$ROOT"/locales/*.sh; do
    diff <(placeholders "$ROOT/locales/en.sh") <(placeholders "$file")
  done
}

@test "every message used in the code exists" {
  for key in $(grep -ohE '\bt [a-z][a-z0-9_]+' "$ROOT"/lib/*.sh "$ROOT/bin/noctra" | cut -d' ' -f2 | sort -u); do
    grep -q "^MSG_$key=" "$ROOT/locales/en.sh" || { echo "missing: $key"; return 1; }
  done
}

@test "language follows the locale, the setting wins, unknown falls back" {
  LC_ALL=de_DE.UTF-8 run noctra help
  [[ $output == *Aufruf* ]]
  noctra lang fr
  LC_ALL=de_DE.UTF-8 run noctra help
  [[ $output == *Utilisation* ]]
  rm -r "$HOME/.config/noctra"
  LC_ALL=xx_XX.UTF-8 run noctra help
  [[ $output == *Usage* ]]
}

@test "an unknown language is refused" {
  run noctra lang ../../etc
  [ "$status" -eq 2 ]
}

@test "the manual and the guide have the same structure in every language" {
  for file in "$ROOT"/locales/*.sh; do
    lang=$(basename "$file" .sh)
    for text in docs/manual guide/; do
      case $text in docs/*) sep=. ;; *) sep= ;; esac
      diff <(grep -oE '^(#+|\||-|[0-9]\.|```)' "$ROOT/$text${sep}en.md") <(grep -oE '^(#+|\||-|[0-9]\.|```)' "$ROOT/$text$sep$lang.md")
    done
  done
}

@test "the manuals name every command and the READMEs link to files that exist" {
  # shellcheck source=/dev/null
  commands=$(sed -n "s/^NOCTRA_COMMANDS='\(.*\)'/\1/p" "$ROOT/lib/env.sh")
  slash=$(sed -n 's/^COMMANDS = (\(.*\))/\1/p' "$ROOT/agent/noctra_agent.py" | tr -d '",')
  [ -n "$commands" ] && [ -n "$slash" ]
  for file in "$ROOT"/docs/manual.*.md; do
    for word in $commands; do grep -q "noctra $word" "$file" || { echo "$file: $word"; return 1; }; done
    for word in $slash; do grep -qF "\`$word" "$file" || { echo "$file: $word"; return 1; }; done
  done
  for word in $commands; do grep -q "noctra $word" "$ROOT/README.md" || { echo "README: $word"; return 1; }; done
  for link in $(grep -ohE '\]\([^)#:]+' "$ROOT"/README*.md | cut -c3-); do [ -e "$ROOT/$link" ] || { echo "$link"; return 1; }; done
}

@test "the installer takes the language of the desktop if the shell has none" {
  mkdir "$HOME/fake"
  printf '#!/bin/sh\ncase "$*" in *UICulture*) printf "de\\r\\n" ;; esac\n' >"$HOME/fake/powershell.exe"
  printf '#!/bin/sh\necho /\n' >"$HOME/fake/wslpath"
  chmod +x "$HOME"/fake/*
  export PATH=$HOME/fake:$PATH WSL_DISTRO_NAME=Ubuntu
  LC_ALL=fr_FR.UTF-8 noctra install --config-only --yes
  ! grep -q ^lang= "$HOME/.config/noctra/settings.conf"
  LC_ALL=C.UTF-8 noctra install --config-only --yes
  grep -qx lang=de "$HOME/.config/noctra/settings.conf"
  LC_ALL=C.UTF-8 run noctra help
  [[ $output == *Aufruf* ]]
}

@test "the list of languages of macOS is understood" {
  mkdir "$HOME/fake"
  printf '#!/bin/sh\nprintf "(\\n    \\"tr-TR\\",\\n    \\"es-MX\\",\\n    \\"en-US\\"\\n)\\n"\n' >"$HOME/fake/defaults"
  chmod +x "$HOME/fake/defaults"
  # shellcheck disable=SC2016
  PATH=$HOME/fake:$PATH LC_ALL=C bash -euc '. "$1/lib/env.sh"; NOCTRA_HOME=$1 OS=macos; . "$1/lib/i18n.sh"; [ "$(i18n_system)" = es ]' - "$ROOT"
}
