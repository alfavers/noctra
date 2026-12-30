# shellcheck shell=bash
# The same settings on several computers. They are encrypted here with age and travel through a Git repository of the user.
# The repository holds one unreadable file. The key never goes there: it is carried to another computer by hand.

SYNC_KEY=$NOCTRA_CONFIG/sync.key
SYNC_LIST=$NOCTRA_CONFIG/sync.list
SYNC_DIR=$NOCTRA_STATE/sync
SYNC_SETTINGS='lang theme theme_auto theme_light theme_dark name stacks motion gadgets gadgets_set gadgets_bar gadgets_welcome gadgets_quality notify notify_after weather_unit world_zones ai_provider ai_model_claude ai_model_openai ai_model_mistral ai_model_claude-code'

_sync_git() {
  # A repository without working files: nothing of it is ever written into a folder.
  git --git-dir="$SYNC_DIR/repo" -c core.hooksPath=/dev/null -c user.name=Noctra -c user.email=noctra@localhost "$@"
}

# Known only with the key. It stands in front of the data, so nobody else can hand over files that would be accepted.
# The number behind it only grows. An old state, put back by somebody with access to the repository, is noticed.
_sync_proof() { grep '^AGE-SECRET-KEY-' "$SYNC_KEY" | head -n 1 | tr -d '\r\n' | { if has sha256sum; then sha256sum; else shasum -a 256; fi; } | cut -d' ' -f1; }

# ~ is only text here: some versions of bash would replace it.
_sync_short() { # absolute path
  case $1 in
    "$HOME"/*) printf '%s/%s' '~' "${1#"$HOME"/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

# Private keys and passwords stay out, even if their folder is on the list or a link leads to them.
_sync_refused() { # path below the home folder
  local real folder link n=0
  ! _sync_refused_name "$1" || return 0
  real=$HOME/$1
  while [ -L "$real" ] && [ "$n" -lt 20 ]; do
    link=$(readlink "$real")
    case $link in /*) real=$link ;; *) real=$(dirname "$real")/$link ;; esac
    n=$((n + 1))
  done
  folder=$(cd "$(dirname "$real")" 2>/dev/null && pwd -P) || return 1
  real=$folder/$(basename "$real")
  for link in "$NOCTRA_CONFIG" "$NOCTRA_STATE" "$NOCTRA_CACHE"; do
    folder=$(cd "$link" 2>/dev/null && pwd -P) || folder=$link
    case $real in "$folder" | "$folder"/*) return 0 ;; esac
  done
  folder=$(cd "$HOME" && pwd -P)
  case $real in "$folder"/*) real=${real#"$folder"/} ;; *) real=${real#/} ;; esac
  _sync_refused_name "$real" || { [ -f "$HOME/$1" ] && LC_ALL=C grep -qE -- '-----BEGIN [A-Z ]*PRIVATE KEY|AGE-SECRET-KEY-' "$HOME/$1" 2>/dev/null; }
}

_sync_refused_name() { # path below the home folder
  # In Turkish the small letter of "I" is not "i", so not in the language of the user.
  set -- "$1" "$(printf '%s' "$1" | LC_ALL=C tr '[:upper:]' '[:lower:]')"
  case "/$2" in
    */../* | */.. | */./* | *//* | *[[:cntrl:]]*) return 0 ;;
    */.git/* | */.gnupg/* | */.password-store/* | */.aws/* | */.kube/* | */.docker/config.json | */gh/hosts.yml) return 0 ;;
  esac
  case "/$1" in
    "${NOCTRA_CONFIG#"$HOME"}"/* | "${NOCTRA_STATE#"$HOME"}"/* | "${NOCTRA_CACHE#"$HOME"}"/*) return 0 ;;
  esac
  case ${2##*/} in
    *.pub) return 1 ;;
    *.jks | *.keystore | *credentials.json | credentials.* | secrets | secrets.* | secret.* | .htpasswd | .vault-token | auth.json | token | token.json | tokens.json) return 0 ;;
    id_* | *.pem | *.key | *.p12 | *.pfx | *.kdbx | .netrc | .git-credentials | .pgpass | .npmrc | .pypirc | .env | .env.* | credentials) return 0 ;;
  esac
  return 1
}

_sync_put() { # source target
  mkdir -p "$(dirname "$2")" && cp -p "$1" "$2"
}

# Copies all that is synchronised into a folder: settings/, noctra/ and home/.
_sync_collect() { # folder list-file
  local key value file entry
  mkdir -p "$1/settings" "$1/noctra" "$1/home" || return 1
  for key in $SYNC_SETTINGS; do
    value=$(conf_get "$key")
    [ -z "$value" ] || printf '%s\n' "$value" >"$1/settings/$key" || return 1
  done
  for file in local.zsh btop.conf sync.list yazi/yazi.toml yazi/keymap.toml yazi/init.lua yazi/package.toml; do
    [ ! -f "$NOCTRA_CONFIG/$file" ] || _sync_put "$NOCTRA_CONFIG/$file" "$1/noctra/$file" || return 1
  done
  for key in $(theme_available); do
    theme_is_own "$key" || continue
    if theme_valid "$THEME_OWN/$key.theme"; then
      _sync_put "$THEME_OWN/$key.theme" "$1/noctra/themes/$key.theme" || return 1
    else
      warn "$(t theme_broken "$(_sync_short "$THEME_OWN/$key.theme")")"
    fi
  done
  [ -f "$2" ] || return 0
  while IFS= read -r entry; do
    entry=${entry%/}
    case $entry in '') continue ;; esac
    [ -e "$HOME/$entry" ] || continue
    while IFS= read -r file; do
      file=${file#"$HOME"/}
      # A name with a line break arrives in pieces.
      [ -f "$HOME/$file" ] || continue
      ! _sync_refused "$file" || continue
      if [ ! -r "$HOME/$file" ]; then
        warn "$(t sync_no_file "$(_sync_short "$HOME/$file")")"
        continue
      fi
      _sync_put "$HOME/$file" "$1/home/$file" || return 1
    done <<EOF
$(if [ -d "$HOME/$entry" ]; then find "$HOME/$entry/" -name .git -prune -o -type f -print | tr -s /; else printf '%s\n' "$HOME/$entry"; fi)
EOF
  done <"$2"
}

# True for a file that this version accepts from another computer.
_sync_accepts() { # path in the folder, list-file
  local key entry
  case $1 in
    settings/*)
      for key in $SYNC_SETTINGS; do [ "settings/$key" != "$1" ] || return 0; done
      ;;
    noctra/local.zsh | noctra/btop.conf | noctra/sync.list | noctra/yazi/yazi.toml | noctra/yazi/keymap.toml | noctra/yazi/init.lua | noctra/yazi/package.toml) return 0 ;;
    noctra/themes/*.theme)
      key=${1#noctra/themes/}
      _theme_name "${key%.theme}"
      return
      ;;
    home/*)
      ! _sync_refused "${1#home/}" || return 1
      [ -f "$2" ] || return 1
      while IFS= read -r entry; do
        entry=${entry%/}
        case $entry in '') continue ;; esac
        case ${1#home/} in "$entry" | "$entry"/*) return 0 ;; esac
      done <"$2"
      ;;
  esac
  return 1
}

_sync_files() { (cd "$1" 2>/dev/null && find . -type f | sed 's|^\./||' | sort); }

_sync_name() { # path in the folder -> name for the user
  case $1 in
    settings/*) printf '%s' "${1#settings/}" ;;
    noctra/*) _sync_short "$NOCTRA_CONFIG/${1#noctra/}" ;;
    *) _sync_short "$HOME/${1#home/}" ;;
  esac
}

# A setting can name something that only a newer version knows. Then the repository keeps it and nothing changes here.
_sync_known() { # folder path
  local value
  [ -f "$1/$2" ] || return 0
  value=$(head -n 1 "$1/$2" | tr -d '[:cntrl:]')
  case $2 in
    settings/theme | settings/theme_light | settings/theme_dark) theme_available | in_list "$value" || { _theme_free "$value" && theme_valid "$1/noctra/themes/$value.theme"; } ;;
    noctra/themes/*)
      value=${2#noctra/themes/}
      _theme_free "${value%.theme}" && theme_valid "$1/$2"
      ;;
    settings/lang) i18n_available | in_list "$value" ;;
    settings/motion | settings/theme_auto | settings/gadgets | settings/gadgets_bar | settings/gadgets_welcome | settings/notify) [ "$value" = on ] || [ "$value" = off ] ;;
    settings/gadgets_set) matches "$value" '^[a-z0-9_,+-]*$' ;;
    settings/notify_after) matches "$value" '^[1-9][0-9]{0,4}$' ;;
    settings/gadgets_quality) printf 'auto\nhigh\neco\n' | in_list "$value" ;;
    settings/weather_unit) [ "$value" = c ] || [ "$value" = f ] ;;
    settings/world_zones) matches "$value" '^[A-Za-z0-9_/,+-]*$' ;;
    settings/stacks) ! printf '%s\n' "$value" | tr ',' '\n' | grep -vxF "$(stack_available)" >/dev/null ;;
  esac
}

# Writes one file of another computer into place. The old one is in the backups.
_sync_apply() { # folder path
  local value target
  case $2 in
    settings/*)
      value=$(head -n 1 "$1/$2" | tr -d '[:cntrl:]')
      [ ! -f "$SETTINGS" ] || backup_file "$SETTINGS" || return 1
      conf_set "${2#settings/}" "$value"
      return
      ;;
    noctra/*) target=$NOCTRA_CONFIG/${2#noctra/} ;;
    *) target=$HOME/${2#home/} ;;
  esac
  if [ -e "$target" ]; then
    backup_file "$target" && cat "$1/$2" >"$target"
  else
    mkdir -p "$(dirname "$target")" && cp -p "$1/$2" "$target"
  fi
}

_sync_lock() { # folder target number
  {
    printf 'noctra-sync 1 %s %s\n' "$(_sync_proof)" "$3"
    (cd "$1" && COPYFILE_DISABLE=1 tar -cf - settings noctra home)
  } | age -r "$(age-keygen -y "$SYNC_KEY")" -o "$2"
}

_sync_unlock() { # file folder
  local plain=$2.plain head
  mkdir -p "$2"
  if ! age -d -i "$SYNC_KEY" -o "$plain" "$1" 2>/dev/null; then
    err "$(t sync_wrong_key)"
    return 1
  fi
  head=$(head -n 1 "$plain" | tr -d '\0')
  SYNC_NUMBER=${head##* }
  case $SYNC_NUMBER in '' | *[!0-9]* | ??????????*) SYNC_NUMBER=0 ;; esac
  if [ "$head" != "noctra-sync 1 $(_sync_proof) $SYNC_NUMBER" ]; then
    err "$(t sync_foreign)"
    return 1
  fi
  if [ "$SYNC_NUMBER" -lt "$(cat "$SYNC_DIR/number" 2>/dev/null || echo 0)" ]; then
    err "$(t sync_old)"
    return 1
  fi
  tail -n +2 "$plain" | tar -xf - -C "$2" && rm -f "$plain"
}

# Decides for one file. Sets SYNC_TAKE to local or remote.
_sync_decide() { # work path
  local work=$1 path=$2 base=$SYNC_DIR/base
  SYNC_TAKE=local
  [ -f "$work/remote/$path" ] || return 0
  if [ ! -f "$work/local/$path" ]; then
    SYNC_TAKE=remote
  elif cmp -s "$work/local/$path" "$work/remote/$path"; then
    return 0
  elif [ -f "$base/$path" ] && cmp -s "$work/local/$path" "$base/$path"; then
    SYNC_TAKE=remote
  elif [ -f "$base/$path" ] && cmp -s "$work/remote/$path" "$base/$path"; then
    return 0
  elif [ ! -d "$base" ]; then
    # The first time here: the settings of the user come from the other computer.
    SYNC_TAKE=remote
  else
    warn "$(t sync_conflict "$(_sync_name "$path")")"
    if [ "$NOCTRA_YES" != 1 ] && [ ! -t 0 ]; then return 1; fi
    case $path in
      settings/*) printf '    %s ≠ %s\n' "$(head -n 1 "$work/local/$path" | tr -d '[:cntrl:]')" "$(head -n 1 "$work/remote/$path" | tr -d '[:cntrl:]')" ;;
      *) diff -u "$work/local/$path" "$work/remote/$path" | tail -n +3 | head -n 40 | tr -d '\000-\010\013-\037\177' | sed 's/^/    /' || true ;;
    esac
    ! confirm "$(t sync_take)" || SYNC_TAKE=remote
  fi
}

# One round in a private folder. Returns 3 if another computer was faster.
_sync_round() { # work
  local work=$1 path key list taken='' parent='' sent=0 old_theme old_lang old_stacks old_motion old_auto auto='' remote=0
  old_theme=$(conf_get theme) old_lang=$(conf_get lang) old_stacks=$(conf_get stacks) old_motion=$(conf_get motion) old_auto=$(conf_get theme_auto)
  SYNC_NUMBER=$(cat "$SYNC_DIR/number" 2>/dev/null) || SYNC_NUMBER=0
  rm -rf "$work/local" "$work/remote" "$work/result" "$work/later"
  # Interrupted while the last state was stored.
  [ -d "$SYNC_DIR/base" ] || [ ! -d "$SYNC_DIR/base.old" ] || mv "$SYNC_DIR/base.old" "$SYNC_DIR/base"
  mkdir -p "$work/remote" "$work/result/settings" "$work/result/noctra" "$work/result/home" || return 1
  if ! path=$(_sync_git ls-remote origin refs/heads/main); then
    err "$(t sync_offline)"
    return 1
  fi
  if [ -n "$path" ]; then
    _sync_git fetch -q origin main && parent=$(_sync_git rev-parse FETCH_HEAD) || return 1
    if ! _sync_git cat-file blob "$parent:noctra.age" >"$work/in.age" 2>/dev/null; then
      err "$(t sync_foreign)"
      return 1
    fi
    _sync_unlock "$work/in.age" "$work/remote" || return 1
    remote=1
  fi

  # The list comes first, it says which other files count.
  _sync_collect "$work/local" "$SYNC_LIST" || return 1
  _sync_decide "$work" noctra/sync.list || return 4
  list=$work/$SYNC_TAKE/noctra/sync.list
  if [ "$SYNC_TAKE" = remote ]; then
    rm -rf "$work/local"
    _sync_collect "$work/local" "$list" || return 1
  fi

  if [ "$remote" = 1 ] && [ ! -d "$SYNC_DIR/base" ]; then
    info "$(t sync_first)"
    while IFS= read -r path; do
      if ! _sync_accepts "$path" "$list" || ! _sync_known "$work/remote" "$path"; then continue; fi
      cmp -s "$work/local/$path" "$work/remote/$path" || printf '    %s\n' "$(_sync_name "$path")"
    done <<EOF
$(_sync_files "$work/remote")
EOF
    confirm "$(t sync_first_ask)" || return 4
  fi

  # First every decision, then the changes: whoever stops in between has changed nothing.
  # The questions need the terminal, so the list comes in through another number.
  while IFS= read -r path <&3; do
    # The first line of the list is always there.
    [ -n "$path" ] || continue
    [ -f "$work/local/$path" ] || [ -f "$work/remote/$path" ] || continue
    # With "auto" every computer shows what its own system asks for.
    if [ "$path" = settings/theme ] && [ "$auto" = on ]; then continue; fi
    case $path in
      noctra/themes/*)
        # A theme with a mistake in it stays as it is here until it is corrected.
        key=$THEME_OWN/${path#noctra/themes/}
        if [ ! -f "$work/local/$path" ] && { [ -e "$key" ] || [ -L "$key" ]; }; then
          _sync_put "$work/remote/$path" "$work/result/$path" || return 1
          printf '%s\n' "$path" >>"$work/later"
          continue
        fi
        ;;
    esac
    if ! _sync_accepts "$path" "$list" || ! _sync_known "$work/remote" "$path"; then
      case $path:$([ -f "$work/local/$path" ] && echo here) in
        home/*) ;;
        # What lies there is of no use to anybody, the one from here is.
        noctra/themes/*:here) _sync_put "$work/local/$path" "$work/result/$path" || return 1 ;;
        *) [ ! -f "$work/remote/$path" ] || _sync_put "$work/remote/$path" "$work/result/$path" || return 1 ;;
      esac
      continue
    fi
    if [ "$path" = settings/theme ] && [ "$old_auto" = on ] && [ -f "$work/remote/$path" ]; then
      # The other computer went back to a fixed theme. What is shown here was only the choice of the system.
      SYNC_TAKE=remote
    else
      _sync_decide "$work" "$path" 3<&- || return 4
    fi
    [ "$path" != settings/theme_auto ] || auto=$(cat "$work/$SYNC_TAKE/$path")
    # For example a file here that is a folder on the other computer.
    _sync_put "$work/$SYNC_TAKE/$path" "$work/result/$path" 2>/dev/null || {
      err "$(t block_failed "$(_sync_name "$path")")"
      return 1
    }
    [ "$SYNC_TAKE" = local ] || taken="$taken$path
"
  done 3<<EOF
settings/theme_auto
$({ _sync_files "$work/local" && _sync_files "$work/remote"; } | sort -u | grep -vx settings/theme_auto)
EOF

  while IFS= read -r path; do
    [ -n "$path" ] || continue
    _sync_apply "$work/result" "$path" || {
      err "$(t block_failed "$(_sync_name "$path")")"
      return 1
    }
    printf '  %s↓%s %s\n' "$C_ACCENT" "$C_RESET" "$(_sync_name "$path")"
  done <<EOF
$taken
EOF

  [ "$old_lang" = "$(conf_get lang)" ] || i18n_load "$(conf_get lang)"
  if [ "${old_auto:-off}" != "$(conf_get theme_auto off)" ]; then
    if look_on; then look_start || true; else look_stop; fi
  fi
  theme_alone look_update || true
  if [ "$old_theme$old_lang$old_motion$old_auto" != "$(conf_get theme)$(conf_get lang)$(conf_get motion)$(conf_get theme_auto)" ] ||
    printf '%s' "$taken" | grep -qxF "noctra/themes/$(conf_get theme night).theme"; then
    theme_alone theme_refresh || return 1
  fi

  # The first upload happens even without a setting: it ties the repository to this key.
  [ "$remote" = 1 ] || sent=1
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    cmp -s "$work/result/$path" "$work/remote/$path" && continue
    printf '  %s↑%s %s\n' "$C_ACCENT" "$C_RESET" "$(_sync_name "$path")"
    sent=1
  done <<EOF
$(_sync_files "$work/result")
EOF
  # A file that is no longer on the list disappears from the repository as well.
  [ "$(_sync_files "$work/result")" = "$(_sync_files "$work/remote")" ] || sent=1

  if [ "$sent" = 1 ]; then
    SYNC_NUMBER=$((SYNC_NUMBER + 1))
    _sync_lock "$work/result" "$work/noctra.age" "$SYNC_NUMBER" && path=$(_sync_git hash-object -w --stdin <"$work/noctra.age") &&
      path=$(printf '100644 blob %s\tnoctra.age\n' "$path" | _sync_git mktree) &&
      path=$(_sync_git commit-tree "$path" ${parent:+-p "$parent"} -m sync) || return 1
    _sync_git push -q origin "$path:refs/heads/main" 2>"$work/push.log" || {
      # Somebody pushed in the meantime, or the push is not allowed at all.
      [ "$(_sync_git ls-remote origin refs/heads/main 2>/dev/null | cut -f1)" = "$parent" ] || return 3
      tail -n 5 "$work/push.log" | tr -d '\000-\010\013-\037\177' >&2
      err "$(t sync_push_failed)"
      return 1
    }
  fi
  rm -rf "$SYNC_DIR/base.new" "$SYNC_DIR/base.old"
  cp -Rp "$work/result" "$SYNC_DIR/base.new" || return 1
  # What was put off has not been seen here. Otherwise a change of another computer would be lost without a question.
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    rm -f "$SYNC_DIR/base.new/$path"
    [ ! -f "$SYNC_DIR/base/$path" ] || _sync_put "$SYNC_DIR/base/$path" "$SYNC_DIR/base.new/$path" || return 1
  done <<EOF
$(cat "$work/later" 2>/dev/null || true)
EOF
  { [ ! -d "$SYNC_DIR/base" ] || mv "$SYNC_DIR/base" "$SYNC_DIR/base.old"; } &&
    mv "$SYNC_DIR/base.new" "$SYNC_DIR/base" && printf '%s\n' "$SYNC_NUMBER" >"$SYNC_DIR/number" || return 1
  rm -rf "$SYNC_DIR/base.old"
  if [ -z "$taken" ] && [ "$sent" = 0 ]; then ok "$(t sync_same)"; else ok "$(t sync_done)"; fi
  [ "$old_stacks" = "$(conf_get stacks)" ] || info "$(t sync_stacks "$(conf_get stacks)")"
}

# Only one run at a time: creating a folder succeeds for exactly one of them.
_sync_claim() {
  local other
  if ! mkdir "$SYNC_DIR/running" 2>/dev/null; then
    # The other run may have started this very moment.
    [ -s "$SYNC_DIR/running/pid" ] || sleep 1
    other=$(cat "$SYNC_DIR/running/pid" 2>/dev/null) || other=
    # After a crash the number can belong to any other program.
    if [ -n "$other" ] && { ps -A -o pid= -o args= 2>/dev/null || ps -o pid,args; } | awk -v pid="$other" '$1 == pid && /noctra/ { found = 1 } END { exit !found }'; then
      err "$(t sync_running)"
      return 1
    fi
    rm -rf "$SYNC_DIR/running"
    mkdir "$SYNC_DIR/running" 2>/dev/null || {
      err "$(t sync_running)"
      return 1
    }
  fi
  printf '%s\n' "$$" >"$SYNC_DIR/running/pid"
}

sync_now() {
  local work=$SYNC_DIR/work status=3 try=0
  _sync_claim || return 1
  # It holds the settings in plain text, so it goes away on Ctrl+C as well.
  trap 'rm -rf "$SYNC_DIR/work" "$SYNC_DIR/running"' EXIT
  trap 'exit 130' INT TERM HUP
  rm -rf "$work" && (umask 077 && mkdir "$work") || return 1
  while [ "$status" = 3 ] && [ "$try" -lt 3 ]; do
    status=0
    _sync_round "$work" || status=$?
    try=$((try + 1))
  done
  rm -rf "$work" "$SYNC_DIR/running"
  trap - EXIT INT TERM HUP
  case $status in
    0) return 0 ;;
    3) err "$(t sync_push_failed)" ;;
    4) info "$(t aborted)" ;;
  esac
  return 1
}

_sync_ready() { [ -f "$SYNC_KEY" ] && [ -f "$SYNC_DIR/repo/HEAD" ]; }

# Reads the key without showing it. Accepts the line alone or the whole file of age-keygen.
_sync_read_key() {
  local line='' key=''
  printf '  %s ' "$(t sync_ask_key)" >&2
  while [ -z "$key" ] && IFS= read -rs line; do
    line=$(printf '%s' "$line" | tr -d '[:space:]')
    case $line in
      AGE-SECRET-KEY-*) key=$line ;;
      '#'*) ;;
      *) break ;;
    esac
  done
  echo >&2
  [ -n "$key" ] || return 1
  printf '%s\n' "$key"
}

sync_setup() { # [url]
  local url=${1:-} new=$SYNC_DIR/repo.new key remote
  if [ -z "$url" ]; then
    if has gh && gh auth status >/dev/null 2>&1; then
      url=$(gh repo view noctra-sync --json sshUrl,isPrivate --jq 'select(.isPrivate).sshUrl' 2>/dev/null) || url=
      if [ -z "$url" ]; then
        confirm "$(t sync_create)" || return 1
        gh repo create noctra-sync --private >/dev/null || return 1
        url=$(gh repo view noctra-sync --json sshUrl --jq .sshUrl) || return 1
      fi
      # The way that gh itself uses for Git on this computer.
      [ "$(gh config get git_protocol 2>/dev/null)" = ssh ] || url=$(gh repo view noctra-sync --json url --jq .url).git
    else
      err "$(t sync_need_url)"
      return 2
    fi
  fi
  # "name::address" would start a program of that name.
  if [[ $url == -* ]] || matches "$url" '^[A-Za-z0-9+.-]+::'; then
    err "$(t sync_need_url)"
    return 2
  fi
  mkdir -p "$SYNC_DIR" "$NOCTRA_CONFIG" && chmod 700 "$SYNC_DIR" || return 1
  rm -rf "$new"
  git init -q --bare "$new" && git -C "$new" remote add origin "$url" || return 1
  remote=$(git -C "$new" ls-remote origin refs/heads/main) || {
    rm -rf "$new"
    err "$(t sync_offline)"
    return 1
  }
  if [ -n "$remote" ]; then
    git -C "$new" fetch -q --depth 1 origin main || return 1
    # Any other repository would lose its files from sight here.
    if [ "$(git -C "$new" ls-tree --name-only FETCH_HEAD)" != noctra.age ]; then
      rm -rf "$new"
      err "$(t sync_not_ours "$url")"
      return 1
    fi
    # The key here can belong to another repository, for example after a wrong address.
    if [ ! -f "$SYNC_KEY" ] || ! git -C "$new" cat-file blob FETCH_HEAD:noctra.age | age -d -i "$SYNC_KEY" >/dev/null 2>&1; then
      key=$(_sync_read_key) || key=
      (umask 077 && printf '%s\n' "$key" >"$SYNC_KEY.new") || return 1
      if ! git -C "$new" cat-file blob FETCH_HEAD:noctra.age | age -d -i "$SYNC_KEY.new" >/dev/null 2>&1; then
        rm -rf "$new" "$SYNC_KEY.new"
        err "$(t sync_wrong_key)"
        return 1
      fi
      [ ! -f "$SYNC_KEY" ] || mv "$SYNC_KEY" "$NOCTRA_CONFIG/sync.old.key" || return 1
      mv "$SYNC_KEY.new" "$SYNC_KEY" || return 1
    fi
  elif [ ! -f "$SYNC_KEY" ]; then
    if ! (umask 077 && age-keygen 2>/dev/null | grep '^AGE-SECRET-KEY-' >"$SYNC_KEY.new") || ! mv "$SYNC_KEY.new" "$SYNC_KEY"; then
      rm -rf "$new" "$SYNC_KEY.new"
      err "$(t sync_no_age)"
      return 1
    fi
  fi
  rm -rf "$SYNC_DIR/repo" "$SYNC_DIR"/base* "$SYNC_DIR/number"
  mv "$new" "$SYNC_DIR/repo" || return 1
  sync_now || return 1
  info "$(t sync_key_hint)"
}

sync_add() { # file...
  local file dir rel
  [ $# -gt 0 ] || {
    err "$(t option_value add)"
    return 2
  }
  for file in "$@"; do
    case $file in -*) file=./$file ;; esac
    [ -e "$file" ] || {
      err "$(t sync_no_file "$file")"
      return 2
    }
    # Only the folder is resolved: a link keeps its own name.
    if [ -d "$file" ]; then dir=$(cd "$file" && pwd -P) rel=; else dir=$(cd "$(dirname "$file")" && pwd -P) rel=/$(basename "$file"); fi
    rel=$dir$rel
    case $rel in
      "$(cd "$HOME" && pwd -P)"/*) rel=${rel#"$(cd "$HOME" && pwd -P)"/} ;;
      *)
        err "$(t sync_outside "$file")"
        return 2
        ;;
    esac
    if _sync_refused "$rel" || { [ -d "$file" ] && _sync_refused "$rel/file"; }; then
      err "$(t sync_refused "$file")"
      return 2
    fi
    mkdir -p "$NOCTRA_CONFIG"
    grep -qxF -- "$rel" "$SYNC_LIST" 2>/dev/null || printf '%s\n' "$rel" >>"$SYNC_LIST"
    ok "$(_sync_short "$HOME/$rel")"
  done
}

cmd_sync() { # [setup [url] | add file... | remove file | list | key | off]
  local action=${1:-now} tool file
  [ $# -eq 0 ] || shift
  git_own
  case $action in
    now | setup)
      for tool in git age age-keygen; do
        "$tool" --version >/dev/null 2>&1 || tools_env
        has "$tool" || {
          err "$(t remote_missing "$tool")"
          info "→ noctra install"
          return 1
        }
      done
      ;;
  esac
  case $action in
    now)
      if _sync_ready; then
        sync_now
      elif [ -t 0 ]; then
        info "$(t sync_intro)"
        sync_setup
      else
        t sync_usage
        echo
      fi
      ;;
    setup) sync_setup "$@" ;;
    add) sync_add "$@" ;;
    remove)
      file=${1:-}
      case $file in "$HOME"/*) file=${file#"$HOME"/} ;; [~]/*) file=${file#??} ;; esac
      file=${file%/}
      if [ -z "$file" ] || ! grep -qxF -- "$file" "$SYNC_LIST" 2>/dev/null; then
        err "$(t sync_no_file "$file")"
        return 2
      fi
      tool=$(grep -vxF -- "$file" "$SYNC_LIST" || true)
      printf '%s\n' "$tool" | sed '/^$/d' >"$SYNC_LIST"
      ok "$(_sync_short "$HOME/$file")"
      ;;
    list)
      for file in local.zsh btop.conf yazi; do [ ! -e "$NOCTRA_CONFIG/$file" ] || printf '  %s\n' "$(_sync_short "$NOCTRA_CONFIG/$file")"; done
      [ ! -f "$SYNC_LIST" ] || sed -e '/^$/d' -e 's|^|  ~/|' "$SYNC_LIST"
      ;;
    key)
      [ -f "$SYNC_KEY" ] || {
        err "$(t sync_need_setup)"
        return 1
      }
      [ ! -t 1 ] || info "$(t sync_key_warn)"
      grep '^AGE-SECRET-KEY-' "$SYNC_KEY"
      ;;
    off)
      rm -rf "$SYNC_DIR"
      ok "$(t sync_off "$(_sync_short "$SYNC_KEY")")"
      ;;
    -h | --help | help)
      t sync_usage
      echo
      ;;
    *)
      err "$(t option_unknown "$action")"
      return 2
      ;;
  esac
}
