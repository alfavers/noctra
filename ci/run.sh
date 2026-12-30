#!/usr/bin/env bash
# Local CI: tests the committed state in clean containers and reports the result to GitHub.
#   ci/run.sh            test HEAD and set the commit status "local-ci"
#   ci/run.sh --no-post  test only
set -euo pipefail
cd "$(dirname "$0")/.."

commit=$(git rev-parse HEAD)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
[ -z "$(git status --porcelain)" ] || echo "note: uncommitted changes are not tested" >&2
git clone -q --no-hardlinks . "$work/src"
git -C "$work/src" checkout -q --detach "$commit"

post() { # state description
  [ "${NO_POST:-0}" = 1 ] || gh api -X POST "repos/{owner}/{repo}/statuses/$commit" -f state="$1" \
    -f context=local-ci -f description="$2" >/dev/null
}
[ "${1:-}" != --no-post ] || NO_POST=1

container() { # name
  local old
  old=$(podman image inspect --format '{{.Id}}' "noctra-ci-$1" 2>/dev/null) || old=
  podman build -q -t "noctra-ci-$1" -f "$work/src/ci/Containerfile.$1" "$work/src/ci" >/dev/null || return 1
  # The image before this one is of no use any more. It stays if something still runs in it.
  if [ -n "$old" ] && [ "$old" != "$(podman image inspect --format '{{.Id}}' "noctra-ci-$1")" ]; then podman rmi "$old" >/dev/null 2>&1 || true; fi
    podman run --rm --network=none -v "$work/src:/src:ro,z" "noctra-ci-$1" bash -c '
      bash --version | head -n 1
      git config --global --add safe.directory /src
      cd /src && export PYTHONDONTWRITEBYTECODE=1
      python3 tests/test_agent.py & pids=$!
      for file in tests/*.bats; do bats "$file" & pids="$pids $!"; done
      status=0
      for pid in $pids; do wait "$pid" || status=1; done
      exit $status'
}

post pending "running on the developer machine"
(cd "$work/src" && just check) >"$work/host.log" 2>&1 &
host=$!
container ubuntu >"$work/ubuntu.log" 2>&1 &
ubuntu=$!
container bash32 >"$work/bash32.log" 2>&1 &
bash32=$!

failed=
wait "$host" || failed="$failed host"
wait "$ubuntu" || failed="$failed ubuntu"
wait "$bash32" || failed="$failed bash32"
for name in host ubuntu bash32; do
  case " $failed " in
    *" $name "*)
      printf '✗ %s\n' "$name"
      grep -vE '^ok ' "$work/$name.log" | tail -n 60
      ;;
    *) printf '✓ %s\n' "$name" ;;
  esac
done
if [ -n "$failed" ]; then
  post failure "failed:$failed"
  exit 1
fi
post success "host, Ubuntu 24.04, bash 3.2"
