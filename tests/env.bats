#!/usr/bin/env bats
load helper

# A keyring of files. Never the one of the person who runs the tests.
keyring() {
  mkdir -p "$HOME/fake" "$HOME/ring"
  cat >"$HOME/fake/secret-tool" <<'X'
#!/bin/sh
for name; do :; done
[ ! -e "$HOME/ring/locked" ] || { echo locked >&2; exit 1; }
if [ -e "$HOME/ring/slow" ]; then echo $$ >"$HOME/ring/pid"; exec sleep 60; fi
case $1 in
  store) cat >"$HOME/ring/$name" ;;
  lookup) cat "$HOME/ring/$name" 2>/dev/null ;;
  clear) rm -f "$HOME/ring/$name" ;;
esac
X
  # Python on a Mac calls this one, whatever uname says. It must never be the real program.
  cat >"$HOME/fake/security" <<'X'
#!/bin/sh
if [ -e "$HOME/ring/slow" ]; then echo $$ >"$HOME/ring/pid"; exec sleep 60; fi
[ ! -e "$HOME/ring/locked" ] || { echo locked >&2; exit 36; }
if [ "$1" = -i ]; then
  read -r line
  name=${line#*-a \"} text=${line##*-w \"}
  printf '%s' "${text%\"}" >"$HOME/ring/${name%%\"*}"
  exit
fi
[ -e "$HOME/ring/$5" ] || exit 44
case $1 in
  find-generic-password) cat "$HOME/ring/$5" ;;
  delete-generic-password) rm -f "$HOME/ring/$5" ;;
esac
X
  printf '#!/bin/sh\necho Linux\n' >"$HOME/fake/uname"
  printf '#!/bin/sh\nprintf "%%s|" "$@" "$A" "$B" "$C"\necho\n' >"$HOME/fake/npm"
  chmod +x "$HOME"/fake/*
  export PATH=$HOME/fake:$PATH
  unset A B C WSL_DISTRO_NAME
}
shop() {
  mkdir -p "$HOME/shop/sub" && cd "$HOME/shop" && git init -q
  echo '{"scripts":{"dev":"x"}}' >package.json
  touch package-lock.json
}

@test "the parts work with every kind of keyring" {
  python3 "$ROOT/tests/test_env.py" 2>&1 || python3 "$ROOT/tests/test_env.py" -v
}

@test "run gets the variables from the keyring, and .env stays with the programs" {
  keyring
  shop
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev||||' ]
  printf 'eins zwei' | noctra env set A
  echo 'B=datei' >.env
  cd sub
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev|eins zwei|||' ]
  noctra env file on
  [ "$(noctra run dev --port 2 2>/dev/null)" = 'run|dev|--|--port|2|eins zwei|datei||' ]
  [ "$(A=shell noctra env run npm x 2>/dev/null)" = 'x|shell|datei||' ]
  [ "$(NOCTRA_ENV=0 noctra run dev 2>/dev/null)" = 'run|dev||||' ]
  noctra env file off
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev|eins zwei|||' ]
  run noctra env
  [[ $output == *'does not ignore .env'* ]]
  echo .env >../.gitignore
  run noctra env
  [[ $output != *'does not ignore'* ]]
  # Values are shown on request only.
  run noctra env
  [[ $output == *A* && $output == *B* && $output != *eins* && $output != *datei* ]]
  [ "$(noctra env show A)" = 'eins zwei' ]
  # Another project gets nothing, and neither does the home folder with tasks of its own.
  mkdir "$HOME/other" && cd "$HOME/other" && git init -q && cp ../shop/package*.json .
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev||||' ]
  cd "$HOME" && cp shop/package*.json . && [ "$(noctra run dev 2>/dev/null)" = 'run|dev||||' ]
}

@test "import and export move between keyring and .env" {
  keyring
  shop
  printf 'A=1\nB="two words"\nPATH=/evil\n' >.env
  cp .env before
  run noctra env import
  [ "$status" -eq 0 ]
  [[ $output == *PATH* && $output != *evil* && $output != *words* ]]
  cmp .env before
  rm .env
  [ "$(noctra env run npm 2>/dev/null)" = '1|two words||' ]
  noctra env export
  [ "$(cat .env)" = "$(printf "A=1\nB='two words'")" ]
  [ "$(ls -l .env | cut -c1-10)" = -rw------- ]
  # Nothing is replaced without a question.
  echo 'A=2' >.env
  NOCTRA_YES=0 run noctra env import </dev/null
  [ "$status" -eq 1 ]
  [ "$(noctra env show A)" = 1 ]
  NOCTRA_YES=0 run noctra env export </dev/null
  [ "$status" -eq 1 ]
  [ "$(cat .env)" = A=2 ]
  mkdir ../copy && cd ../copy && git init -q && noctra env copy ../shop && [ "$(noctra env show B)" = 'two words' ]
  rm -r ../shop && run noctra env list
  [[ $output == *shop*gone* && $output == *copy* ]]
  noctra env clear ../shop && noctra env clear
  [ -z "$(ls "$HOME/ring")" ]
  [ -z "$(ls "$HOME/.config/noctra/env")" ]
}

@test "without a keyring nothing starts half, and .env still works" {
  keyring
  shop
  noctra env set A <<<1
  touch "$HOME/ring/locked"
  run noctra run dev
  [ "$status" -eq 1 ]
  [[ $output == *NOCTRA_ENV=0* && $output != *'run|dev'* ]]
  run noctra env set B=geheim
  [ "$status" -eq 1 ]
  [[ $output != *geheim* ]]
  # A computer without any keyring.
  rm -r "$HOME/.config/noctra/env"
  echo A=2 >.env
  noctra env file on
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev|2|||' ]
  for name in secret-tool security; do
    printf '#!/bin/sh\necho "org.freedesktop.secrets was not provided by any .service files" >&2\nexit 1\n' >"$HOME/fake/$name"
  done
  [ "$(noctra env run printenv A 2>/dev/null)" = 2 ]
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev|2|||' ]
}

@test "the program behind it gets signals, input and its exit code as usual" {
  keyring
  shop
  noctra env set A <<<1
  run noctra env run -- sh -c 'exit 7'
  [ "$status" -eq 7 ]
  [ "$(echo hello | noctra env run cat 2>/dev/null)" = hello ]
  # Python ignores SIGPIPE, the program must not.
  [ "$(noctra env run sh -c 'yes | head -n 1; echo end' 2>&1 | grep -v 󰌆)" = "$(printf 'y\nend')" ]
  code=0
  noctra env run no-such-program || code=$?
  [ "$code" -eq 127 ]
  run noctra env nonsense
  [ "$status" -eq 2 ]
}

@test "projects without variables do not depend on python, and no agent gets any" {
  keyring
  shop
  noctra env set A <<<1
  printf '#!/bin/sh\necho "claude sees $(noctra env run printenv A 2>/dev/null)"\n' >"$HOME/fake/claude"
  chmod +x "$HOME/fake/claude"
  mkdir -p "$HOME/bin" && ln -s "$ROOT/bin/noctra" "$HOME/bin/noctra"
  noctra ai setup claude-code
  [ "$(PATH=$HOME/bin:$PATH noctra ai 2>/dev/null)" = 'claude sees ' ]
  # The search for a module does not end in the project.
  echo 'print("PWNED")' >secrets.py
  PYTHONPATH=. run noctra env
  [[ $output != *PWNED* ]]
  printf 'echo "script $A"\n' >script && chmod +x script
  [ "$(noctra env run ./script 2>/dev/null)" = 'script 1' ]
  printf '#!/bin/sh\nexit 9\n' >"$HOME/fake/python3" && chmod +x "$HOME/fake/python3"
  run noctra run dev
  [ "$status" -eq 9 ]
  mkdir "$HOME/other" && cd "$HOME/other" && git init -q && cp ../shop/package*.json .
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev||||' ]
}

@test "without the note env run still looks, and the environment stays as it was" {
  keyring
  shop
  noctra env set A <<<1
  rm "$HOME"/.config/noctra/env/*.json
  [ "$(noctra env run printenv A 2>/dev/null)" = 1 ]
  noctra env >/dev/null 2>&1
  [ "$(noctra run dev 2>/dev/null)" = 'run|dev|1|||' ]
  run env -u LC_ALL -u LC_CTYPE LANG=C "$ROOT/bin/noctra" env run printenv LC_CTYPE
  [ "$status" -eq 1 ]
  # A folder that was replaced asks first.
  mv "$HOME/shop" "$HOME/old" && shop
  NOCTRA_YES=1 run noctra run dev </dev/null
  [ "$status" -eq 1 ]
  [[ $output != *'run|dev|1'* ]]
}

@test "an interruption also ends a keyring program that waits for a password" {
  keyring
  shop
  noctra env set A <<<1
  touch "$HOME/ring/slow"
  python3 -E "$ROOT/agent/noctra_env.py" show A >/dev/null 2>&1 3>&- &
  asked=$!
  for _ in $(seq 50); do [ -s "$HOME/ring/pid" ] && break || sleep 0.1; done
  kill "$asked"
  code=0
  wait "$asked" || code=$?
  [ "$code" -eq 143 ]
  run kill -0 "$(cat "$HOME/ring/pid")"
  [ "$status" -ne 0 ]
}
