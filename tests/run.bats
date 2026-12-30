#!/usr/bin/env bats
load helper

# Every tool only prints how it was called.
fake() {
  mkdir -p "$HOME/fake"
  for tool in "$@"; do
    printf '#!/bin/sh\nprintf "%%s|" "%s" "$@"\necho\n' "$tool" >"$HOME/fake/$tool"
    chmod +x "$HOME/fake/$tool"
  done
  PATH=$HOME/fake:$PATH
}
project() { mkdir -p "$HOME/$1/sub/deep" && cd "$HOME/$1" && git init -q; }

@test "run uses the package manager of the project and passes arguments on" {
  fake npm pnpm yarn bun
  project a
  echo '{"scripts":{"build":"x","dev":"y","test":"z"}}' >package.json
  touch package-lock.json
  cd sub/deep
  [ "$(noctra run test --watch 'a b' 2>/dev/null)" = 'npm|run|test|--|--watch|a b|' ]
  [ "$(noctra run start 2>/dev/null)" = 'npm|run|dev|' ]
  rm ../../package-lock.json && touch ../../yarn.lock
  [ "$(noctra run build 2>/dev/null)" = 'yarn|run|build|' ]
  echo '{"packageManager":"pnpm@12","scripts":{"build":"x"}}' >../../package.json
  [ "$(noctra run build 2>/dev/null)" = 'pnpm|run|build|' ]
  run noctra run nope
  [ "$status" -eq 2 ] && [[ $output == *'Available: build install'* ]]
}

@test "listing the tasks of a hostile project runs nothing, and strange names are left out" {
  fake npm just make
  project evil
  cat >package.json <<'X'
{"packageManager":"$(touch PWNED)","scripts":{"ok":"x","$(touch PWNED)":"x","a b":"x","--global":"x","x;touch PWNED":"x","`touch PWNED`":"x","n\nl":"x"}}
X
  printf 'X := $(shell touch PWNED)\nall: dep\n\ttrue\n$(shell touch PWNED):\n\nY = z\n.PHONY: all\n' >Makefile
  touch package-lock.json
  run noctra run
  [[ $output == *'npm run ok'* && $output == *'make all'* ]]
  [[ $output != *PWNED* && $output != *global* && $output != *'a b'* && $output != *PHONY* ]]
  [ ! -e PWNED ]
}

@test "run knows the languages, and never leaves the repository" {
  fake go cargo php python3
  project outer
  echo '{"scripts":{"secret":"x"}}' >package.json
  mkdir inner && cd inner && git init -q
  run noctra run
  [ "$status" -eq 1 ]
  printf 'module x\n' >go.mod && [ "$(noctra run test ./a 2>/dev/null)" = 'go|test|./a|' ]
  rm go.mod && mkdir src && touch Cargo.toml src/main.rs && [ "$(noctra run lint 2>/dev/null)" = 'cargo|clippy|' ]
  rm Cargo.toml && touch artisan && [ "$(noctra run start 2>/dev/null)" = 'php|artisan|serve|' ]
  rm artisan && touch manage.py && [ "$(noctra run start 2>/dev/null)" = 'python3|manage.py|runserver|' ]
  rm manage.py && printf 'name = "fastapi"\n' >pyproject.toml && [ "$(noctra run start 2>/dev/null)" = 'python3|-m|fastapi|dev|' ]
}

@test "new creates a project with git and refuses bad names and existing folders" {
  noctra new empty my-app
  [ -f "$HOME/Projects/my-app/README.md" ] && [ -d "$HOME/Projects/my-app/.git" ]
  for name in my-app ../x -x 'a b' A 'a;b' ''; do
    run noctra new empty "$name" </dev/null
    [ "$status" -ne 0 ]
  done
  run noctra new nope x
  [ "$status" -eq 2 ]
  [ "$(ls "$HOME/Projects")" = my-app ]
}

@test "every template needs an environment that exists" {
  # shellcheck source=/dev/null
  . "$ROOT/lib/new.sh"
  while read -r id stack title; do
    [ -n "$title" ]
    [ "$stack" = - ] || [ -f "$ROOT/config/mise/stacks/$stack.toml" ] || { echo "$id"; return 1; }
    grep -qE "^    ([a-z| ]+ \| )?$id( \| [a-z| ]+)?\)" "$ROOT/lib/new.sh" || { echo "no case: $id"; return 1; }
  done <<<"$NEW_TEMPLATES"
}

@test "arguments reach the program, with the dashes each tool wants" {
  fake composer cargo pnpm
  project a
  mkdir src && touch src/main.rs Cargo.toml
  [ "$(noctra run start --port 3 2>/dev/null)" = 'cargo|run|--|--port|3|' ]
  [ "$(noctra run start -- --port 3 2>/dev/null)" = 'cargo|run|--|--port|3|' ]
  [ "$(noctra run test -- --nocapture 2>/dev/null)" = 'cargo|test|--|--nocapture|' ]
  rm Cargo.toml && echo '{"scripts":{"test":"x"}}' >composer.json
  [ "$(noctra run test --filter X 2>/dev/null)" = 'composer|run-script|test|--|--filter|X|' ]
  echo '{"packageManager":"pnpm@1","scripts":{"e2e":"x"}}' >package.json
  [ "$(noctra run e2e -- --ui 2>/dev/null)" = 'pnpm|run|e2e|--ui|' ]
}

@test "projects inside of a repository use its wrapper and its lock file" {
  project a
  touch gradlew uv.lock
  touch sub/build.gradle sub/deep/pyproject.toml
  echo pytest >sub/deep/pyproject.toml
  cd sub && [[ $(noctra run) == *'../gradlew build'* ]]
  cd deep && [[ $(noctra run) == *'uv run python -m pytest'* ]]
}

@test "the list goes on after a composer.json without scripts, and tools run outside of the project" {
  fake composer
  # shellcheck disable=SC2016
  printf '#!/bin/sh\npwd >>"$HOME/where"\nexec %s "$@"\n' "$(command -v jq)" >"$HOME/fake/jq"
  chmod +x "$HOME/fake/jq"
  project a
  echo '{}' >composer.json
  printf 'one two: x\nA ::= 1\nB := 2\n' >Makefile
  [ "$(noctra _tasks | tr '\n' ' ')" = 'install one two ' ]
  [ "$(sort -u "$HOME/where")" = "$HOME" ]
}

@test "new keeps files with similar names and refuses names that hide a tool" {
  mkdir -p "$HOME/Projects"
  echo mine >"$HOME/Projects/shop.zip.part"
  mkdir -p "$HOME/.config/noctra" && echo stacks=java >"$HOME/.config/noctra/settings.conf"
  mkdir "$HOME/fake" && printf '#!/bin/sh\nexit 22\n' >"$HOME/fake/curl" && chmod +x "$HOME/fake/curl"
  PATH=$HOME/fake:$PATH run noctra new spring shop
  [ "$status" -eq 1 ] && [[ $output == *'created nothing'* ]]
  [ "$(cat "$HOME/Projects/shop.zip.part")" = mine ] && [ ! -e "$HOME/Projects/shop" ]
  for name in fastapi pytest test django; do
    run noctra new empty "$name"
    [ "$status" -eq 2 ]
  done
}

@test "tasks may have letters of any language, but nothing that a shell or a terminal understands" {
  printf '%s' '{"scripts":{"build":"true","prüfen":"true","été:x":"true","a;b":"true","-x":"true","a b":"true","$(x)":"true"}}' >package.json
  for locale in en_US.UTF-8 C.UTF-8 tr_TR.UTF-8; do
    locale -a | grep -qix "$(sed 's/UTF-8/utf-*8/' <<<"$locale")" || continue
    out=$(LC_ALL=$locale noctra run </dev/null)
    for name in build prüfen été:x; do grep -qF "$name" <<<"$out"; done
    ! grep -F -e 'a;b' -e '-x' -e 'a b' -e '$(x)' <<<"$out"
  done
}
