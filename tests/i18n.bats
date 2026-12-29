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
