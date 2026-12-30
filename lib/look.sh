# shellcheck shell=bash
# Light and dark with the system: "noctra theme auto". The setting "theme" always names the theme that is shown right now,
# theme_light and theme_dark are the two to choose from. If the system asks for more contrast, the contrast themes are used.

LOOK_UNIT=$CONFIG_ROOT/systemd/user/noctra-look.service
LOOK_AGENT=$HOME/Library/LaunchAgents/io.github.alfavers.noctra.look.plist

look_on() { [ "$(conf_get theme_auto)" = on ]; }

# The settings that all Linux desktops share: 1 is dark, 2 is light, 0 is no wish.
_look_portal() { # color-scheme|contrast
  gdbus call --session --timeout 3 --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop \
    --method org.freedesktop.portal.Settings.Read org.freedesktop.appearance "$1" 2>/dev/null |
    sed -n 's/.*uint32 \([0-9][0-9]*\).*/\1/p'
}

# light, dark, light-contrast or dark-contrast. Fails if the system does not say.
look_system() {
  local kind='' contrast=0 answer
  if [ "$OS" = macos ]; then
    kind=light
    [ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" != Dark ] || kind=dark
    contrast=$(defaults read com.apple.universalaccess increaseContrast 2>/dev/null) || contrast=0
  elif is_wsl; then
    # shellcheck disable=SC2016
    answer=$(_powershell '$a = Get-ItemProperty ''HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize''; $b = Get-ItemProperty ''HKCU:\Control Panel\Accessibility\HighContrast''; [string]$a.AppsUseLightTheme + '' '' + ([int]$b.Flags -band 1)' 2>/dev/null) || return 1
    case $answer in 0*) kind=dark ;; 1*) kind=light ;; esac
    contrast=${answer##* }
  elif has gdbus && answer=$(_look_portal color-scheme) && [ -n "$answer" ]; then
    kind=light
    [ "$answer" != 1 ] || kind=dark
    contrast=$(_look_portal contrast) || contrast=0
  elif _gnome_there org.gnome.desktop.interface; then
    kind=light
    [ "$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)" != "'prefer-dark'" ] || kind=dark
  fi
  [ -n "$kind" ] || return 1
  [ "$contrast" != 1 ] || kind=$kind-contrast
  printf '%s' "$kind"
}

theme_kind() ( # name
  # shellcheck source=/dev/null
  . "$NOCTRA_HOME/themes/$1.sh"
  printf '%s' "$THEME_KIND"
)

_look_theme() { # answer of look_system
  local name
  case $1 in
    *-contrast) name=contrast-${1%-contrast} ;;
    dark) name=$(conf_get theme_dark night) ;;
    *) name=$(conf_get theme_light dawn) ;;
  esac
  # A theme can be gone after a change of the version.
  theme_available | in_list "$name" || case $1 in dark*) name=night ;; *) name=dawn ;; esac
  printf '%s' "$name"
}

# Shows the theme that fits the system now. Does nothing if it is shown already. Runs through theme_alone.
look_update() {
  local look name
  look_on || return 0
  look=$(look_system) || return 1
  name=$(_look_theme "$look")
  # The file is missing if the last change was interrupted.
  if [ "$name" = "$(conf_get theme night)" ] && [ "$name" = "$(cat "$THEME_DIR/name" 2>/dev/null)" ]; then return 0; fi
  tools_env
  theme_change "$name"
  apple_switch "$name"
}

# Runs as a service of the desktop session. Every change starts Noctra anew, so an update needs no restart.
look_watch() {
  local line
  "$NOCTRA_HOME/bin/noctra" _look || true
  gdbus monitor --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop | while IFS= read -r line; do
    case $line in *SettingChanged*org.freedesktop.appearance*) "$NOCTRA_HOME/bin/noctra" _look || true ;; esac
  done
}

look_watched() { [ -f "$LOOK_UNIT" ] || [ -f "$LOOK_AGENT" ]; }

# The service does not see what the shell sets: without these it would write to other folders.
_look_folders() {
  printf 'XDG_%s=%s\n' CONFIG_HOME "$CONFIG_ROOT" CACHE_HOME "${NOCTRA_CACHE%/noctra}" STATE_HOME "${NOCTRA_STATE%/noctra}" DATA_HOME "$NOCTRA_DATA"
}

_look_plist() {
  local program
  program=$(printf '%s' "$NOCTRA_HOME/bin/noctra" | sed 's/&/\&amp;/g; s/</\&lt;/g')
  cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>io.github.alfavers.noctra.look</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$program</string><string>_look</string></array>
  <key>EnvironmentVariables</key><dict>
$(_look_folders | sed 's/&/\&amp;/g; s/</\&lt;/g; s|^\([^=]*\)=\(.*\)$|    <key>\1</key><string>\2</string>|')
  </dict>
  <key>RunAtLoad</key><true/>
  <key>WatchPaths</key><array>
    <string>$HOME/Library/Preferences/.GlobalPreferences.plist</string>
    <string>$HOME/Library/Preferences/com.apple.universalaccess.plist</string>
  </array>
</dict></plist>
EOF
}

# Without a watcher, for example in WSL, every new shell looks once in the background.
look_start() {
  real_home || return 0
  if [ "$OS" = macos ]; then
    mkdir -p "${LOOK_AGENT%/*}" && _look_plist >"$LOOK_AGENT" || return 1
    launchctl bootout "gui/$(id -u)" "$LOOK_AGENT" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$LOOK_AGENT" || {
      rm -f "$LOOK_AGENT"
      return 1
    }
  elif is_wsl || ! has gdbus || ! has systemctl || ! systemctl --user is-active -q graphical-session.target 2>/dev/null; then
    # Some desktops do not start this target, there the service would never run. Over SSH nobody can tell.
    [ -n "${SSH_CONNECTION:-}" ] || look_stop
  else
    mkdir -p "${LOOK_UNIT%/*}" || return 1
    cat >"$LOOK_UNIT" <<EOF
[Unit]
Description=Noctra: light and dark with the system
PartOf=graphical-session.target
After=graphical-session.target

[Service]
$(_look_folders | sed 's/%/%%/g; s/[\\"]/\\&/g; s/.*/Environment="&"/')
ExecStart="$(printf '%s' "$NOCTRA_HOME/bin/noctra" | sed 's/%/%%/g; s/[\\"]/\\&/g')" _look watch
Restart=always
RestartSec=5

[Install]
WantedBy=graphical-session.target
EOF
    if ! systemctl --user daemon-reload || ! systemctl --user enable -q noctra-look.service ||
      ! systemctl --user restart noctra-look.service; then
      look_stop
      return 1
    fi
  fi
}

look_stop() {
  if [ -f "$LOOK_AGENT" ]; then
    launchctl bootout "gui/$(id -u)" "$LOOK_AGENT" 2>/dev/null || true
    rm -f "$LOOK_AGENT"
  fi
  if [ -f "$LOOK_UNIT" ]; then
    systemctl --user disable -q --now noctra-look.service 2>/dev/null || true
    rm -f "$LOOK_UNIT"
    systemctl --user daemon-reload 2>/dev/null || true
  fi
}

look_auto() { # [theme theme]
  local name look
  for name in "$@"; do
    if ! theme_available | in_list "$name"; then
      err "$(t theme_unknown "$name" "$(theme_available | tr '\n' ' ')")"
      return 2
    fi
  done
  look=$(look_system) || {
    err "$(t look_unknown)"
    return 1
  }
  # Without names the theme of now stays for its half of the day.
  if [ $# -eq 0 ] && ! look_on; then set -- "$(conf_get theme night)"; fi
  for name in "$@"; do conf_set "theme_$(theme_kind "$name")" "$name"; done
  conf_set theme_auto on
  look_start || true
  look_watched || info "$(t look_shell)"
  name=$(_look_theme "$look")
  theme_alone theme_change "$name"
  apple_switch "$name"
  ok "$(t look_set "$(conf_get theme_light dawn)" "$(conf_get theme_dark night)" "$name")"
}

look_off() {
  look_on || return 0
  conf_set theme_auto off
  look_stop
  info "$(t look_off)"
}
