#!/usr/bin/env bats
load helper

# No container of the person who runs the tests.
quiet() {
  mkdir -p "$HOME/fake" "$HOME/shop"
  printf '#!/bin/sh\nexit 1\n' | tee "$HOME/fake/docker" >"$HOME/fake/podman"
  chmod +x "$HOME"/fake/*
  export PATH=$HOME/fake:$PATH NOCTRA_ENV=0
  cd "$HOME/shop" && git init -q
  python3 -c 'import sqlite3; l = sqlite3.connect("a.db"); l.executescript("create table t(id integer primary key, name text); insert into t(name) values (\"eins\"), (null)")'
}

@test "the parts work" {
  python3 "$ROOT/tests/test_db.py" 2>&1
}

@test "a project without a database says so" {
  quiet
  rm a.db
  run noctra db
  [ "$status" -eq 1 ]
  [[ $output == *DATABASE_URL* ]]
}

@test "tables and questions for scripts" {
  quiet
  [ "$(noctra db query 'select name from t order by id' --csv)" = $'name\neins\n""' ]
  run noctra db show t
  [[ $output == *eins* && $output == *NULL* ]]
  run noctra db query 'delete from t'
  [ "$status" -eq 1 ]
  [ "$(noctra db query 'select count(*) n from t' --json | tr -d ' \n')" = '[{"n":"2"}]' ]
  # The secrets module of the project is not the one of Python.
  echo 'print("PWNED")' >secrets.py
  PYTHONPATH=. run noctra db list
  [[ $output != *PWNED* && $output == *a.db* ]]
  # Without a terminal there is no viewer.
  run noctra db </dev/null
  [ "$status" -eq 1 ]
}
