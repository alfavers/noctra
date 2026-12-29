# shellcheck shell=bash
# Suggests a commit message with the chosen AI provider. Nothing is sent without consent.

cmd_commit() {
  local file status=0 provider
  provider=$(ai_provider)
  if [ -z "$provider" ]; then
    err "$(t ai_not_ready)"
    return 1
  fi
  if git diff --cached --quiet; then
    err "$(t commit_nothing)"
    return 1
  fi
  git --no-pager diff --cached --stat
  # Always ask, even with NOCTRA_YES: the diff leaves this computer.
  NOCTRA_YES=0 confirm "$(t commit_confirm "$(ai_label "$provider")")" || return 1
  file=$(mktemp) || return 1
  if git --no-pager diff --cached --no-ext-diff --no-color | ai_once commit >"$file" && [ -s "$file" ]; then
    git commit -e -F "$file" || status=$?
  else
    err "$(t commit_failed)"
    status=1
  fi
  rm -f "$file"
  return "$status"
}
