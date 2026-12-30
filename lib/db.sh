# shellcheck shell=bash
# Look into the databases of a project. The work is done by agent/noctra_db.py.

cmd_db() {
  gadgets_python || {
    err "$(t gadgets_python)"
    return 1
  }
  # -E: a PYTHONPATH of the project must not bring other modules in.
  NOCTRA_LANG=$NOCTRA_LANG python3 -E "$NOCTRA_HOME/agent/noctra_db.py" "$@"
}
