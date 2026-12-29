sources := "bin/noctra install.sh ci/run.sh lib/*.sh locales/*.sh themes/*.sh"

# Run every check
check: lint test

# Clean containers, result as commit status on GitHub
ci *args:
    ci/run.sh {{args}}

lint:
    shellcheck {{sources}}
    shfmt -d -i 2 -ci bin/noctra install.sh lib
    find config -name "*.zsh" -exec zsh -n {} \;

fmt:
    shfmt -w -i 2 -ci bin/noctra install.sh lib

test:
    #!/usr/bin/env bash
    # Files are independent: run them side by side.
    python3 tests/test_agent.py & pids=($!)
    for file in tests/*.bats; do bats "$file" & pids+=($!); done
    status=0
    for pid in "${pids[@]}"; do wait "$pid" || status=1; done
    exit $status
