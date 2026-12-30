# shellcheck shell=bash
# New projects from the official templates of each framework: noctra new next shop

# id, needed stack, title
NEW_TEMPLATES='next node Next.js · React
react node React · Vite
vue node Vue · Vite
nuxt node Nuxt · Vue
svelte node SvelteKit
astro node Astro
angular node Angular
solid node Solid · Vite
nest node NestJS
hono node Hono
fastapi python FastAPI
django python Django
python python Python · uv
laravel php Laravel
rails ruby Ruby on Rails
go go Go
rust rust Rust
dotnet dotnet ASP.NET Core · C#
spring java Spring Boot
flutter flutter Flutter
swift swift Swift
deno deno Deno
zig zig Zig
cpp cpp C++ · CMake
empty - README'

NEW_RESERVED='test tests self super std core main config application plugin runner destroy class package import public static void enum fn mod use pub
pytest ruff uv pip flask typing json site types string dart java node php ruby perl bash kotlin'
NEW_RESERVED=$(printf '%s' "$NEW_RESERVED" | tr '\n' ' ')

_new_field() { printf '%s\n' "$NEW_TEMPLATES" | awk -v id="$1" -v n="$2" '$1 == id { if (n == 3) { $1 = $2 = ""; sub(/^ +/, "") ; print } else print $n }'; }

_new_say() {
  printf '%s❯ %s%s\n' "$C_ACCENT" "$*" "$C_RESET" >&2
  "$@"
}

# Runs in the parent folder and creates the folder "name".
_new_create() { # template name
  local name=$2 java zip
  case $1 in
    next) _new_say pnpm create next-app@latest "$name" --yes --use-pnpm --disable-git ;;
    react | vue | solid)
      _new_say pnpm create vite@latest "$name" --template "$1-ts" --no-interactive && (cd "$name" && _new_say pnpm install)
      ;;
    nuxt) _new_say pnpm dlx nuxi@latest init "$name" --template minimal --packageManager pnpm --gitInit false ;;
    svelte) _new_say pnpm dlx sv@latest create "$name" --template minimal --types ts --no-add-ons --install pnpm ;;
    astro) _new_say pnpm create astro@latest "$name" --template minimal --install --no-git --yes ;;
    angular) _new_say pnpm dlx @angular/cli@latest new "$name" --defaults --skip-git --package-manager pnpm ;;
    nest) _new_say pnpm dlx @nestjs/cli@latest new "$name" --package-manager pnpm --skip-git --strict ;;
    hono) _new_say pnpm create hono@latest "$name" --template nodejs --install --pm pnpm ;;
    fastapi)
      _new_say uv init --vcs none "$name" && cd "$name" && _new_say uv add 'fastapi[standard]' && _new_say uv add --dev pytest ruff || return 1
      cat >main.py <<'EOF'
from fastapi import FastAPI

app = FastAPI()


@app.get("/")
def home() -> dict[str, str]:
    return {"message": "Hello"}
EOF
      cat >test_main.py <<'EOF'
from fastapi.testclient import TestClient

from main import app


def test_home():
    assert TestClient(app).get("/").json() == {"message": "Hello"}
EOF
      ;;
    django)
      _new_say uv init --bare --vcs none "$name" && cd "$name" && _new_say uv add django && _new_say uv add --dev ruff &&
        _new_say uv run django-admin startproject config .
      ;;
    python)
      _new_say uv init --vcs none "$name" && cd "$name" && _new_say uv add --dev pytest ruff || return 1
      ;;
    laravel) _new_say composer create-project --no-interaction laravel/laravel "$name" ;;
    rails) _new_say gem exec rails new "$name" --skip-git ;;
    go)
      mkdir "$name" && cd "$name" && _new_say go mod init "$name" || return 1
      printf 'package main\n\nimport "fmt"\n\nfunc main() {\n\tfmt.Println("Hello")\n}\n' >main.go
      ;;
    rust) _new_say cargo new --vcs none "$name" ;;
    dotnet) _new_say dotnet new webapi -o "$name" && (cd "$name" && _new_say dotnet new gitignore) ;;
    spring)
      # The site only offers some versions of Java. Its default is an old one, so take the one that is installed.
      java=$(stack_tools java | sed 's/^java \([0-9]*\).*/\1/')
      zip=$(mktemp -d) || return 1
      if _new_say curl -fsSL --proto '=https' -o "$zip/a.zip" \
        "https://start.spring.io/starter.zip?type=gradle-project&language=java&dependencies=web,devtools&javaVersion=$java&baseDir=$name&name=$name&artifactId=$name" &&
        if has unzip; then unzip -q "$zip/a.zip"; else python3 -m zipfile -e "$zip/a.zip" .; fi &&
        chmod +x "$name/gradlew"; then
        rm -rf "$zip"
      else
        rm -rf "$zip"
        return 1
      fi
      ;;
    flutter) _new_say flutter create --project-name "$(printf '%s' "$name" | tr - _)" "$name" ;;
    swift) mkdir "$name" && cd "$name" && _new_say swift package init --type executable --name "$name" ;;
    deno) _new_say deno init "$name" ;;
    zig) mkdir "$name" && cd "$name" && _new_say zig init ;;
    cpp)
      mkdir -p "$name/src" && cd "$name" || return 1
      printf '%s\n' 'cmake_minimum_required(VERSION 3.25)' "project($(printf '%s' "$name" | tr - _) LANGUAGES CXX)" '' \
        'set(CMAKE_CXX_STANDARD 23)' 'set(CMAKE_CXX_STANDARD_REQUIRED ON)' 'set(CMAKE_EXPORT_COMPILE_COMMANDS ON)' '' \
        'add_executable(app src/main.cpp)' '' 'enable_testing()' 'add_test(NAME app COMMAND app)' >CMakeLists.txt
      printf '#include <iostream>\n\nint main() {\n  std::cout << "Hello\\n";\n}\n' >src/main.cpp
      printf 'build/\n' >.gitignore
      ;;
    empty) mkdir "$name" && printf '# %s\n' "$name" >"$name/README.md" ;;
  esac
}

# The version of the language is written down, so that the project builds the same way everywhere.
_new_pin() { # stack
  local tool version
  case $1 in
    node | python | go | rust | ruby | java | dotnet | swift | deno | zig | flutter) ;;
    *) return 0 ;;
  esac
  if [ -e mise.toml ] || ! has mise; then return 0; fi
  read -r tool version _ <<<"$(stack_tools "$1")"
  version=$(printf '%s' "$version" | cut -d. -f1,2)
  printf '[tools]\n%s = "%s"\n' "$tool" "$version" >mise.toml && mise trust --quiet mise.toml 2>/dev/null || true
}

cmd_new() { # [template] [name]
  local template=${1:-} name=${2:-} stack root dir
  if [ -z "$template" ]; then
    if [ ! -t 0 ] || [ ! -t 1 ] || ! has fzf; then
      printf '%s\n' "$NEW_TEMPLATES" | awk '{ id = $1; $1 = $2 = ""; printf "  %-10s%s\n", id, $0 }'
      return 0
    fi
    template=$(printf '%s\n' "$NEW_TEMPLATES" | awk '{ id = $1; stack = $2; $1 = $2 = ""; printf "%s\t%-26s \033[2m%s\033[0m\n", id, $0, stack }' |
      pick "$(t menu_new)" "$(t pick_hint)" --ansi) || return 0
  fi
  stack=$(_new_field "$template" 2)
  if [ -z "$stack" ]; then
    err "$(t new_unknown "$template" "$(printf '%s\n' "$NEW_TEMPLATES" | cut -d' ' -f1 | tr '\n' ' ')")"
    return 2
  fi
  if [ -z "$name" ] && [ -t 0 ]; then
    printf '  %s?%s %s ' "$C_ACCENT" "$C_RESET" "$(t new_name)"
    read -r name || return 1
  fi
  # Allowed as a package name everywhere, and harmless as an argument.
  if ! matches "$name" '^[a-z][a-z0-9]*(-[a-z0-9]+)*$' || [ "${#name}" -gt 50 ]; then
    err "$(t new_bad_name)"
    return 2
  fi
  # Names of tools, frameworks and keywords: the templates refuse them or, worse, the project would hide the real one.
  case " $NEW_RESERVED $(printf '%s\n' "$NEW_TEMPLATES" | cut -d' ' -f1 | tr '\n' ' ')" in
    *" $name "*)
      err "$(t new_reserved "$name")"
      return 2
      ;;
  esac
  root=$(project_roots | head -n 1)
  dir=$root/$name
  if [ -e "$dir" ] || [ -L "$dir" ]; then
    err "$(t new_exists "$dir")"
    return 1
  fi
  if [ "$stack" != - ] && ! stack_enabled "$stack"; then
    if ! confirm "$(t new_stack "$(_new_field "$template" 3)" "$stack")"; then return 1; fi
    cmd_stack "$stack" || return 1
    tools_env
  elif [ "$stack" != - ]; then
    tools_env
  fi
  mkdir -p "$root" || return 1
  if ! (cd "$root" && _new_create "$template" "$name") || [ ! -d "$dir" ]; then
    # What is already there stays: some tools fail only at the last step.
    if [ -d "$dir" ]; then err "$(t new_failed "$dir")"; else err "$(t new_nothing)"; fi
    return 1
  fi
  (
    cd "$dir" || exit 1
    _new_pin "$stack"
    [ -d .git ] || git init --quiet --initial-branch=main
  ) || warn "$(t step_failed)"
  ok "$(t new_done "$dir")"
  ! _run_known "$dir" || info "$(t new_next)"
  if [ -t 0 ] && [ -t 1 ] && has tmux && confirm "$(t new_open)"; then cmd_project "$dir"; fi
}
