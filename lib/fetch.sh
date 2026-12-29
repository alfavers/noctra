# shellcheck shell=bash
# Downloads. Nothing is unpacked or executed before its SHA-256 matches.

sha256_of() { # file
  if has sha256sum; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

fetch() { # url sha256 target
  local got
  info "$1"
  curl -fsSL --proto '=https' --retry 3 --connect-timeout 15 -o "$3" "$1" || {
    err "$(t fetch_failed "$1")"
    return 1
  }
  got=$(sha256_of "$3")
  if [ "$got" != "$2" ]; then
    rm -f "$3"
    err "$(t fetch_checksum "$1")"
    return 1
  fi
}

git_pin() { # url commit target
  if [ -d "$3/.git" ] && [ "$(git -C "$3" rev-parse HEAD 2>/dev/null)" = "$2" ]; then
    return 0
  fi
  rm -rf "$3.tmp"
  if git init -q "$3.tmp" &&
    git -C "$3.tmp" fetch -q --depth 1 "$1" "$2" &&
    git -C "$3.tmp" -c advice.detachedHead=false checkout -q FETCH_HEAD; then
    rm -rf "$3"
    mv "$3.tmp" "$3"
  else
    rm -rf "$3.tmp"
    err "$(t fetch_failed "$1")"
    return 1
  fi
}
