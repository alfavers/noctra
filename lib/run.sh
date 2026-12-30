# shellcheck shell=bash
# One command to start, test and build any project: noctra run test.
#
# Finding the tasks only reads files. Nothing of a project runs before the user has chosen it. Names come from files
# that may be hostile, so only harmless characters are accepted, and commands are never given to a shell.

RUN_FILES='package.json deno.json deno.jsonc justfile Justfile .justfile Makefile makefile GNUmakefile Cargo.toml go.mod pyproject.toml
manage.py composer.json artisan Gemfile pubspec.yaml gradlew build.gradle build.gradle.kts mvnw pom.xml build.zig Package.swift
CMakeLists.txt compose.yaml compose.yml docker-compose.yaml docker-compose.yml main.tf'

_run_known() { # dir
  local file
  for file in $RUN_FILES; do [ ! -f "$1/$file" ] || return 0; done
  for file in "$1"/*.sln "$1"/*.slnx "$1"/*.csproj "$1"/*.fsproj; do [ ! -f "$file" ] || return 0; done
  return 1
}

# The nearest folder with a project file, but never outside of the repository. Without one the home folder is the limit.
run_root() {
  local dir top
  dir=$(pwd -P)
  top=$(git rev-parse --show-toplevel 2>/dev/null) || top=$HOME
  while :; do
    if [ "$dir" = "$HOME" ] && [ "$dir" != "$(pwd -P)" ]; then return 1; fi
    if _run_known "$dir"; then
      printf '%s' "$dir"
      return 0
    fi
    [ "$dir" != "$top" ] && [ "$dir" != / ] || return 1
    dir=$(dirname "$dir")
  done
}

_task() { printf '%s\t%s\n' "$1" "$2"; } # name command

# Reads names and prints a task for each harmless one.
_tasks_named() { # command prefix
  local name
  while IFS= read -r name; do
    if [[ $name =~ ^[[:alnum:]_][[:alnum:]_.:@/+-]*$ ]]; then _task "$name" "$1 $name"; fi
  done
}

# From the home folder: a project can ask mise for other versions of a tool, and listing must not install them.
_jq() { (cd "$HOME" && jq "$@"); }

_json_keys() { # file key
  # shellcheck disable=SC2016
  _jq -r --arg key "$2" '.[$key] // {} | if type == "object" then keys_unsorted[] else empty end' "$1" 2>/dev/null || true
}

# The package manager: named in package.json, otherwise the lock file here or further up decides.
_run_node() { # dir
  local name dir=$1
  name=$(_jq -r '.packageManager // "" | strings | split("@")[0]' "$1/package.json" 2>/dev/null) || name=
  case $name in npm | pnpm | yarn | bun)
    printf '%s' "$name"
    return 0
    ;;
  esac
  while :; do
    if [ -f "$dir/pnpm-lock.yaml" ]; then
      name=pnpm
    elif [ -f "$dir/yarn.lock" ]; then
      name=yarn
    elif [ -f "$dir/bun.lock" ] || [ -f "$dir/bun.lockb" ]; then
      name=bun
    elif [ -f "$dir/package-lock.json" ]; then
      name=npm
    else
      name=
    fi
    if [ -n "$name" ] || [ -e "$dir/.git" ] || [ "$dir" = / ]; then break; fi
    dir=$(dirname "$dir")
  done
  [ -n "$name" ] || { if has pnpm; then name=pnpm; else name=npm; fi; }
  printf '%s' "$name"
}

# A file next to the project or further up in the repository, as a relative path.
_run_up() { # dir file
  local dir=$1 up=
  while :; do
    if [ -f "$dir/$2" ]; then
      printf '%s' "$up$2"
      return 0
    fi
    [ ! -e "$dir/.git" ] && [ "$dir" != / ] && [ "$dir" != "$HOME" ] || return 1
    dir=$(dirname "$dir") up=../$up
  done
}

run_tasks() { # dir
  local dir=$1 tool file
  if [ -f "$dir/package.json" ]; then
    tool=$(_run_node "$dir")
    # What developers start most often comes first.
    _json_keys "$dir/package.json" scripts | awk '
      { name[NR] = $0 } END { n = split("dev start serve test build lint format", first, " ")
        for (i = 1; i <= n; i++) for (j = 1; j <= NR; j++) if (name[j] == first[i]) { print name[j]; name[j] = "" }
        for (j = 1; j <= NR; j++) if (name[j] != "") print name[j] }' | _tasks_named "$tool run"
    _task install "$tool install"
  fi
  for file in deno.json deno.jsonc; do
    [ -f "$dir/$file" ] || continue
    _json_keys "$dir/$file" tasks | _tasks_named "deno task"
    _task test "deno test"
    _task lint "deno lint"
    _task format "deno fmt"
  done
  if [ -f "$dir/manage.py" ] || [ -f "$dir/pyproject.toml" ]; then
    tool=python3
    [ ! -x "$dir/.venv/bin/python" ] || tool=.venv/bin/python
    if _run_up "$dir" uv.lock >/dev/null; then
      tool='uv run python'
    elif _run_up "$dir" poetry.lock >/dev/null; then
      tool='poetry run python'
    fi
    if [ -f "$dir/manage.py" ]; then
      _task start "$tool manage.py runserver"
      _task test "$tool manage.py test"
      _task migrate "$tool manage.py migrate"
    else
      ! LC_ALL=C grep -qi fastapi "$dir/pyproject.toml" || _task start "$tool -m fastapi dev"
      if [ "$tool" = 'uv run python' ]; then
        # Programs the project defines itself: name = "module:function"
        awk '/^\[/ { inside = /^\[project\.scripts\]/; next } inside && / = / { gsub(/"/, "", $1); print $1 }' "$dir/pyproject.toml" |
          _tasks_named "uv run"
      fi
      if [ -f "$dir/main.py" ] && ! LC_ALL=C grep -qi fastapi "$dir/pyproject.toml"; then _task start "$tool main.py"; fi
      ! grep -q pytest "$dir/pyproject.toml" || _task test "$tool -m pytest"
    fi
    if grep -qs ruff "$dir/pyproject.toml"; then
      _task lint "$tool -m ruff check"
      _task format "$tool -m ruff format"
    fi
    case $tool in
      uv*) _task install "uv sync" ;;
      poetry*) _task install "poetry install" ;;
    esac
  fi
  if [ -f "$dir/artisan" ]; then
    _task start "php artisan serve"
    _task test "php artisan test"
    _task migrate "php artisan migrate"
  fi
  if [ -f "$dir/composer.json" ]; then
    _json_keys "$dir/composer.json" scripts | { grep -vE '^(pre|post)-' || true; } | _tasks_named "composer run-script"
    _task install "composer install"
  fi
  if [ -f "$dir/Gemfile" ]; then
    if [ -f "$dir/bin/rails" ]; then
      _task start "bin/rails server"
      _task test "bin/rails test"
      _task migrate "bin/rails db:migrate"
    fi
    [ ! -f "$dir/.rspec" ] || _task test "bundle exec rspec"
    _task install "bundle install"
  fi
  if [ -f "$dir/Cargo.toml" ]; then
    # A library has nothing to start.
    if [ -f "$dir/src/main.rs" ] || [ -d "$dir/src/bin" ] || grep -qE '^\[(\[bin\]|workspace)' "$dir/Cargo.toml"; then _task start "cargo run"; fi
    _task test "cargo test"
    _task build "cargo build"
    _task lint "cargo clippy"
    _task format "cargo fmt"
  fi
  if [ -f "$dir/go.mod" ]; then
    [ ! -f "$dir/main.go" ] || _task start "go run ."
    _task test "go test ./..."
    _task build "go build ./..."
    _task lint "go vet ./..."
    _task format "go fmt ./..."
  fi
  for file in "$dir"/*.csproj "$dir"/*.fsproj; do
    [ -f "$file" ] || continue
    _task start "dotnet run"
    break
  done
  for file in "$dir"/*.sln "$dir"/*.slnx "$dir"/*.csproj "$dir"/*.fsproj; do
    [ -f "$file" ] || continue
    _task test "dotnet test"
    _task build "dotnet build"
    _task format "dotnet format"
    break
  done
  if [ -f "$dir/pubspec.yaml" ]; then
    tool=dart
    ! grep -q 'sdk: flutter' "$dir/pubspec.yaml" || tool=flutter
    _task start "$tool run"
    _task test "$tool test"
    _task lint "$tool analyze"
    _task format "dart format ."
    _task install "$tool pub get"
  fi
  if [ -f "$dir/gradlew" ] || [ -f "$dir/build.gradle" ] || [ -f "$dir/build.gradle.kts" ]; then
    tool=gradle
    ! file=$(_run_up "$dir" gradlew) || tool=$file
    case $tool in gradlew) tool=./gradlew ;; esac
    if grep -qs org.springframework.boot "$dir/build.gradle" "$dir/build.gradle.kts"; then
      _task start "$tool bootRun"
    else
      _task start "$tool run"
    fi
    _task test "$tool test"
    _task build "$tool build"
  fi
  if [ -f "$dir/pom.xml" ]; then
    tool=mvn
    ! file=$(_run_up "$dir" mvnw) || tool=$file
    case $tool in mvnw) tool=./mvnw ;; esac
    ! grep -q spring-boot "$dir/pom.xml" || _task start "$tool spring-boot:run"
    _task test "$tool test"
    _task build "$tool package"
  fi
  if [ -f "$dir/build.zig" ]; then
    _task start "zig build run"
    _task test "zig build test"
    _task build "zig build"
    _task format "zig fmt ."
  fi
  if [ -f "$dir/Package.swift" ]; then
    # The new build system of Swift 6.4 does not understand the linker of Fedora and others.
    tool=
    [ "$OS" != linux ] || tool=' --build-system native'
    _task start "swift run$tool"
    _task test "swift test$tool"
    _task build "swift build$tool"
  fi
  if [ -f "$dir/CMakeLists.txt" ]; then
    _task configure "cmake -S . -B build"
    _task build "cmake --build build"
    _task test "ctest --test-dir build"
  fi
  if [ -f "$dir/main.tf" ]; then
    _task init "tofu init"
    _task plan "tofu plan"
    _task lint "tofu validate"
    _task format "tofu fmt"
  fi
  for file in compose.yaml compose.yml docker-compose.yaml docker-compose.yml; do
    [ -f "$dir/$file" ] || continue
    tool=docker
    has docker || ! has podman || tool=podman
    _task up "$tool compose up"
    _task down "$tool compose down"
    break
  done
  for file in justfile Justfile .justfile; do
    if [ ! -f "$dir/$file" ] || ! has just; then continue; fi
    (cd "$HOME" && just --justfile "$dir/$file" --working-directory "$dir" --summary 2>/dev/null || true) | tr ' ' '\n' | _tasks_named just
    break
  done
  for file in GNUmakefile makefile Makefile; do
    [ -f "$dir/$file" ] || continue
    # Read and not asked: make runs parts of the file even when it only lists the targets.
    LC_ALL=C awk '/^[A-Za-z0-9_][A-Za-z0-9_ -]*:([^=:]|$)/ { sub(/:.*/, ""); for (i = 1; i <= NF; i++) if (!seen[$i]++) print $i }' "$dir/$file" |
      _tasks_named make
    break
  done
}

# Exact names first. Otherwise words with the same meaning, so that "start" also finds "dev".
_run_find() { # tasks name
  local name found more=
  case $2 in
    start | dev | serve) more="dev start serve up" ;;
    test) more="tests check" ;;
    lint) more="check analyze" ;;
    format) more="fmt" ;;
  esac
  for name in "$2" $more; do
    found=$(printf '%s\n' "$1" | awk -F '\t' -v name="$name" '$1 == name')
    if [ -n "$found" ]; then
      printf '%s\n' "$found"
      return 0
    fi
  done
  return 1
}

_run_pick() { # title; reads tasks
  awk -F '\t' '{ printf "%s\t\033[1m%-16s\033[0m \033[2m%s\033[0m\n", $2, $1, $2 }' | pick "$1" "$(t run_hint)" --ansi
}

cmd_run() { # [task] [arguments...]
  local dir tasks found command name=${1:-} words=()
  [ $# -eq 0 ] || shift
  if ! dir=$(run_root); then
    err "$(t run_none)"
    return 1
  fi
  if [ -f "$dir/package.json" ] && ! has jq; then warn "$(t run_missing jq)"; fi
  tasks=$(run_tasks "$dir")
  if [ -z "$tasks" ]; then
    err "$(t run_none)"
    return 1
  fi
  if [ -n "$name" ]; then
    found=$(_run_find "$tasks" "$name") || {
      err "$(t run_unknown "$name" "$(printf '%s\n' "$tasks" | cut -f1 | awk '!seen[$0]++' | tr '\n' ' ')")"
      return 2
    }
  else
    found=$tasks
  fi
  if [ -n "$name" ] && [ "$(printf '%s\n' "$found" | wc -l)" -eq 1 ]; then
    command=${found#*$'\t'}
  elif [ -t 0 ] && [ -t 1 ] && has fzf; then
    command=$(printf '%s\n' "$found" | _run_pick "$(basename "$dir" | tr -d '[:cntrl:]')") || return 0
  elif [ -n "$name" ]; then
    # Without a terminal nobody can choose, the first one is the one of the main language.
    command=$(printf '%s\n' "$found" | head -n 1 | cut -f2)
  else
    printf '%s\n' "$found" | awk -F '\t' '{ printf "  %-16s %s\n", $1, $2 }'
    return 0
  fi
  # Split at blanks only: neither patterns nor variables are expanded.
  read -r -a words <<<"$command"
  case "$command " in
    # These keep arguments for themselves without two dashes.
    'npm run '* | 'composer run-script '* | 'cargo run '* | 'zig build '* | 'dotnet run '*)
      if [ $# -gt 0 ] && [ "$1" != -- ]; then words+=(--); fi
      ;;
    # And these would hand the dashes on.
    'pnpm run '* | 'yarn run '* | 'bun run '*) [ "${1:-}" != -- ] || shift ;;
    # With a package of its own, not all of them.
    'go test '*) case ${1:-} in [!-]*) words=(go test) ;; esac ;;
  esac
  case ${words[0]} in
    */*) ;;
    *)
      has "${words[0]}" || tools_env
      has "${words[0]}" || {
        err "$(t run_missing "${words[0]}")"
        return 127
      }
      ;;
  esac
  printf '%s❯ %s%s\n' "$C_ACCENT" "${words[*]}${*:+ $*}" "$C_RESET" >&2
  cd "$dir" && env_start "${words[@]}" "$@"
}
