load helper

# A desktop that says what the files "scheme" and "contrast" hold, and a service manager that only writes down.
desktop() {
  mkdir -p "$HOME/fake"
  cat >"$HOME/fake/gdbus" <<'S'
#!/bin/sh
for last; do :; done
case $* in
  *monitor*) echo "/org/freedesktop/portal/desktop: org.freedesktop.portal.Settings.SettingChanged ('org.freedesktop.appearance', 'color-scheme', <uint32 1>)" ;;
  *) [ -r "$HOME/fake/$last" ] && printf '(<<uint32 %s>>,)\n' "$(cat "$HOME/fake/$last")" ;;
esac
S
  printf '#!/bin/sh\necho "$*" >>"$HOME/fake/calls"\n' >"$HOME/fake/systemctl"
  printf '#!/bin/sh\nexit 1\n' >"$HOME/fake/gsettings"
  # The same answers from macOS.
  cat >"$HOME/fake/defaults" <<'S'
#!/bin/sh
case $1.$3 in
  read.AppleInterfaceStyle) [ "$(cat "$HOME/fake/color-scheme")" = 1 ] && echo Dark ;;
  read.increaseContrast) cat "$HOME/fake/contrast" ;;
  *) exit 1 ;;
esac
S
  cp "$HOME/fake/systemctl" "$HOME/fake/launchctl"
  chmod +x "$HOME"/fake/*
  export PATH=$HOME/fake:$PATH NOCTRA_SETTINGS_TEST=1
  unset WSL_DISTRO_NAME
  echo 0 >"$HOME/fake/contrast"
  echo "$1" >"$HOME/fake/color-scheme"
}

mac() {
  desktop "$1"
  printf '#!/bin/sh\n[ "$1" = -r ] && echo 25.1.0 || echo Darwin\n' >"$HOME/fake/uname"
  chmod +x "$HOME/fake/uname"
}

shown() { sed -n 's/^theme=//p' "$HOME/.config/noctra/settings.conf"; }

@test "auto follows the system, with the themes the user chose" {
  desktop 1
  noctra theme ember
  noctra theme auto
  [ "$(shown)" = ember ]
  echo 2 >"$HOME/fake/color-scheme"
  noctra _look
  [ "$(shown)" = dawn ]
  grep -q 'kind = "light"' "$HOME/.cache/noctra/theme/palette.lua"
  echo 1 >"$HOME/fake/color-scheme"
  # launchd starts Noctra for every change, Linux has a service that waits for them.
  if [ "$(uname)" = Linux ]; then noctra _look watch; else noctra _look; fi
  [ "$(shown)" = ember ]
  noctra theme auto contrast-light velvet
  [ "$(shown)" = velvet ]
  echo 0 >"$HOME/fake/color-scheme"
  noctra _look
  [ "$(shown)" = contrast-light ]
}

@test "the wish for more contrast wins over the chosen themes" {
  desktop 1
  noctra theme auto
  echo 1 >"$HOME/fake/contrast"
  noctra _look
  [ "$(shown)" = contrast-dark ]
  echo 2 >"$HOME/fake/color-scheme"
  noctra _look
  [ "$(shown)" = contrast-light ]
  echo 0 >"$HOME/fake/contrast"
  noctra _look
  [ "$(shown)" = dawn ]
}

@test "a fixed theme ends the automatic one and removes the service" {
  [ "$(uname)" = Linux ] || skip
  desktop 1
  noctra theme auto
  unit=$HOME/.config/systemd/user/noctra-look.service
  grep -qF "ExecStart=\"$ROOT/bin/noctra\" _look watch" "$unit"
  grep -q 'enable.*noctra-look' "$HOME/fake/calls"
  noctra theme aurora
  [ ! -e "$unit" ]
  grep -q 'disable.*noctra-look' "$HOME/fake/calls"
  echo 2 >"$HOME/fake/color-scheme"
  noctra _look
  [ "$(shown)" = aurora ]
  noctra theme auto
  noctra uninstall --yes
  [ ! -e "$unit" ]
}

@test "macOS: launchd watches the settings until a fixed theme is chosen" {
  mac 1
  export XDG_CACHE_HOME="$HOME/other & more"
  noctra theme auto
  [ "$(shown)" = night ]
  agent=$HOME/Library/LaunchAgents/io.github.alfavers.noctra.look.plist
  grep -q "^bootstrap gui/$(id -u) $agent" "$HOME/fake/calls"
  python3 - "$agent" "$ROOT" "$XDG_CACHE_HOME" "$HOME" <<'P'
import plistlib, sys
data, (root, cache, home) = plistlib.load(open(sys.argv[1], "rb")), sys.argv[2:]
assert data["ProgramArguments"] == ["/bin/bash", root + "/bin/noctra", "_look"], data
assert data["EnvironmentVariables"]["XDG_CACHE_HOME"] == cache, data
assert home + "/Library/Preferences/.GlobalPreferences.plist" in data["WatchPaths"], data
P
  : >"$HOME/fake/calls"
  noctra theme aurora
  [ ! -e "$agent" ]
  grep -q "^bootout gui/$(id -u) $agent" "$HOME/fake/calls"
}

@test "macOS: a refused service is not left behind, new shells look themselves" {
  mac 2
  printf '#!/bin/sh\nexit 5\n' >"$HOME/fake/launchctl"
  noctra theme auto
  [ "$(shown)" = dawn ]
  [ ! -e "$HOME/Library/LaunchAgents/io.github.alfavers.noctra.look.plist" ]
  grep -qx _noctra_look=1 "$HOME/.cache/noctra/theme/theme.zsh"
}

@test "a system that says nothing changes nothing" {
  [ "$(uname)" = Linux ] || skip
  desktop 1
  rm "$HOME/fake/color-scheme"
  noctra theme ember
  run noctra theme auto
  [ "$status" -eq 1 ]
  [ "$(shown)" = ember ]
  ! grep -q theme_auto=on "$HOME/.config/noctra/settings.conf"
  run noctra theme auto nope
  [ "$status" -eq 2 ]
}

@test "open shells follow at the next prompt, own settings stay" {
  noctra install --config-only --yes
  noctra theme night
  mkdir -p "$HOME/.config/noctra"
  echo "BAT_THEME=mine; ZSH_HIGHLIGHT_STYLES[path]='fg=red'" >"$HOME/.config/noctra/local.zsh"
  run env ROOT="$ROOT" zsh -d -ic '
    before=$FZF_DEFAULT_OPTS
    touch -t 202001010000 $_noctra_cache/theme/theme.zsh; _noctra_look_follow
    "$ROOT/bin/noctra" theme dawn >/dev/null
    _noctra_look_follow
    print -r -- "kind=$NOCTRA_THEME_KIND bat=$BAT_THEME path=$ZSH_HIGHLIGHT_STYLES[path] command=$ZSH_HIGHLIGHT_STYLES[command]"
    [[ $before != $FZF_DEFAULT_OPTS && $FZF_DEFAULT_OPTS == *$_noctra_fzf_colors* ]] && print fzf=new' </dev/null
  [[ $output == *'kind=light bat=mine path=fg=red command=fg=#2458c5'* ]]
  [[ $output == *fzf=new* ]]
}

@test "changes at the same time end with one complete theme" {
  desktop 1
  noctra theme auto dawn velvet
  for i in 1 2 3 4; do
    echo $((i % 2 + 1)) >"$HOME/fake/color-scheme"
    noctra _look 2>>"$HOME/errors" & one=$!
    noctra _look 2>>"$HOME/errors" & two=$!
    wait "$one"
    wait "$two"
  done
  noctra _look & one=$!
  noctra theme ember
  wait "$one"
  [ ! -s "$HOME/errors" ]
  [ "$(shown)" = ember ]
  [ "$(cat "$HOME/.cache/noctra/theme/name")" = ember ]
  [ ! -e "$HOME/.cache/noctra/theme.lock" ]
}

@test "an interrupted change is made up for, a lock left behind does not block" {
  desktop 1
  noctra theme auto dawn velvet
  rm "$HOME/.cache/noctra/theme/name"
  mkdir "$HOME/.cache/noctra/theme.lock"
  sh -c 'echo $$' >"$HOME/.cache/noctra/theme.lock/pid"
  noctra _look
  [ "$(cat "$HOME/.cache/noctra/theme/name")" = velvet ]
}

@test "the service uses the folders of the shell and comes back with a new installation" {
  [ "$(uname)" = Linux ] || skip
  desktop 1
  export XDG_CACHE_HOME="$HOME/other 100%"
  noctra theme auto
  unit=$HOME/.config/systemd/user/noctra-look.service
  grep -qxF "Environment=\"XDG_CACHE_HOME=$HOME/other 100%%\"" "$unit"
  rm "$unit"
  noctra install --config-only --yes
  [ -f "$unit" ]
}

@test "without the target of the desktop session every shell looks itself" {
  [ "$(uname)" = Linux ] || skip
  desktop 1
  printf '#!/bin/sh\ncase $* in *is-active*) exit 3 ;; esac\n' >"$HOME/fake/systemctl"
  noctra theme auto
  [ ! -e "$HOME/.config/systemd/user/noctra-look.service" ]
  grep -qx _noctra_look=1 "$HOME/.cache/noctra/theme/theme.zsh"
  # An update over SSH leaves the service of the desktop alone.
  mkdir -p "$HOME/.config/systemd/user"
  echo unit >"$HOME/.config/systemd/user/noctra-look.service"
  SSH_CONNECTION=x noctra install --config-only --yes
  [ -f "$HOME/.config/systemd/user/noctra-look.service" ]
}

@test "a shell started before the first theme keeps its fzf options" {
  noctra install --config-only --yes
  mv "$HOME/.cache/noctra/theme/theme.zsh" "$HOME/theme.zsh"
  run zsh -d -ic 'before=$FZF_DEFAULT_OPTS; mv ~/theme.zsh $_noctra_cache/theme/theme.zsh; _noctra_look_follow; [[ -n $before && $before == $FZF_DEFAULT_OPTS ]] && print same' </dev/null
  [[ $output == *same* ]]
}

@test "values the user removed do not come back" {
  noctra install --config-only --yes
  echo "unset BAT_THEME 'ZSH_HIGHLIGHT_STYLES[path]'" >"$HOME/.config/noctra/local.zsh"
  run env ROOT="$ROOT" zsh -d -ic '"$ROOT/bin/noctra" theme dawn >/dev/null; _noctra_look_follow
    print "$NOCTRA_THEME_KIND ${+BAT_THEME} ${+ZSH_HIGHLIGHT_STYLES[path]}"' </dev/null
  [[ $output == *'light 0 0'* ]]
}
