# shellcheck shell=bash disable=SC1003
# Windows Terminal with the shell in WSL 2: profile, colours and font are set up from inside of WSL.
#
# The profile is a fragment, an extra file Windows Terminal reads. Noctra leaves settings.json alone;
# Windows Terminal itself adds an entry for the new profile there.

is_wsl() { [ -n "${WSL_DISTRO_NAME:-}" ]; }

# Windows PowerShell belongs to Windows. Its folder is not in PATH if the user turned that off.
# Only fixed scripts without double quotes, because the way through two systems does not keep them reliably.
_powershell() { # script
  local program=powershell.exe
  has "$program" || program=$(wslpath -u 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' 2>/dev/null) || return 1
  # From a Linux folder Windows programs print a warning.
  (cd "$(wslpath -u 'C:\' 2>/dev/null || echo /)" && "$program" -NoProfile -NonInteractive -Command "\$ErrorActionPreference = 'Stop'; $1" </dev/null) | tr -d '\r'
}

# Folder for data of Windows programs, as a path in WSL. Asking takes about a second, so the answer is kept.
_windows_data() {
  local dir
  dir=$(conf_get windows_data)
  if [ -z "$dir" ] || [ ! -d "$dir" ]; then
    dir=$(_powershell "[Console]::OutputEncoding = [Text.Encoding]::UTF8; [Environment]::GetFolderPath('LocalApplicationData')") || return 1
    [ -n "$dir" ] && dir=$(wslpath -u "$dir") && [ -d "$dir" ] || return 1
    conf_set windows_data "$dir"
  fi
  printf '%s' "$dir"
}

_fragment_file() { # data folder
  printf '%s/Microsoft/Windows Terminal/Fragments/Noctra-WSL/%s.json' "$1" "$(printf '%s' "$WSL_DISTRO_NAME" | LC_ALL=C tr -c 'A-Za-z0-9._-' _)"
}

_json_text() { printf '%s' "$1" | sed 's/[\\"]/\\&/g'; }

# The colours are variables of the loaded theme.
_fragment() { # 16 colours
  local distro name key colors=
  distro=$(_json_text "$WSL_DISTRO_NAME")
  name="Noctra ($distro)"
  for key in black red green yellow blue purple cyan white brightBlack brightRed brightGreen brightYellow brightBlue \
    brightPurple brightCyan brightWhite; do
    colors="$colors, \"$key\": \"$1\""
    shift
  done
  cat <<EOF
{
  "profiles": [{
    "name": "$name",
    "commandline": "%SystemRoot%\\\\System32\\\\wsl.exe -d \\"$distro\\" --cd ~",
    "colorScheme": "$name",
    "font": { "face": "JetBrainsMono Nerd Font", "size": 11 },
    "cursorShape": "bar",
    "padding": "14, 10, 14, 10"
  }],
  "schemes": [{
    "name": "$name", "background": "$BG", "foreground": "$FG",
    "cursorColor": "$ACCENT", "selectionBackground": "$BG_SEL"$colors
  }]
}
EOF
}

wsl_render() { # 16 colours
  local data file
  # Windows Terminal reads the profile when it starts. Until then zsh and wsl_recolor send the colours.
  _colour_sequence "$@" >"$THEME_DIR/colours"
  # The other tools get their theme even if this does not work.
  if ! data=$(_windows_data) || ! file=$(_fragment_file "$data") || ! mkdir -p "${file%/*}" 2>/dev/null ||
    ! _fragment "$@" 2>/dev/null >"$file.tmp" || ! mv "$file.tmp" "$file"; then
    warn "$(t wsl_no_windows)"
  fi
}

_colour_sequence() { # 16 colours
  local color i=0
  for color in "$@"; do
    printf '\033]4;%s;%s\033\\' "$i" "$color"
    i=$((i + 1))
  done
  printf '\033]10;%s\033\\\033]11;%s\033\\\033]12;%s\033\\' "$FG" "$BG" "$ACCENT"
}

# Recolours the running tab.
wsl_recolor() {
  [ -n "${WT_SESSION:-}" ] && [ -z "${TMUX:-}" ] && [ -t 1 ] && [ -f "$THEME_DIR/colours" ] || return 0
  cat "$THEME_DIR/colours"
}

# Makes the fonts known at once. The registry alone counts from the next sign-in. A strict policy may forbid Add-Type.
_font_load() {
  cat <<'EOF'
try { $code = '[DllImport(~gdi32.dll~, CharSet = CharSet.Unicode)] public static extern int AddFontResourceW(string file);
[DllImport(~user32.dll~)] public static extern bool SendNotifyMessageW(IntPtr window, uint message, IntPtr a, IntPtr b);' -replace '~', [char]34;
$api = Add-Type -MemberDefinition $code -Name Fonts -Namespace Noctra -PassThru;
foreach ($style in 'Regular', 'Bold', 'Italic', 'BoldItalic') { $null = $api::AddFontResourceW($dir + $style + '.ttf') };
$null = $api::SendNotifyMessageW([IntPtr]0xffff, 0x1D, [IntPtr]::Zero, [IntPtr]::Zero) } catch { }
EOF
}

# Fonts for the user only, no administrator rights needed.
wsl_font() {
  local data dir style
  data=$(_windows_data) || {
    err "$(t wsl_no_windows)"
    return 1
  }
  dir="$data/Microsoft/Windows/Fonts"
  mkdir -p "$dir" || return 1
  for style in Regular Bold Italic BoldItalic; do
    # A font in use cannot be replaced, and it needs no replacement if it is the same.
    cmp -s "$(font_dir)/JetBrainsMonoNerdFont-$style.ttf" "$dir/JetBrainsMonoNerdFont-$style.ttf" ||
      cp "$(font_dir)/JetBrainsMonoNerdFont-$style.ttf" "$dir/" || return 1
  done
  _powershell "\$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'; \
if (-not (Test-Path \$key)) { New-Item \$key -Force | Out-Null }; \
\$dir = [Environment]::GetFolderPath('LocalApplicationData') + '\Microsoft\Windows\Fonts\JetBrainsMonoNerdFont-'; \
foreach (\$style in 'Regular', 'Bold', 'Italic', 'BoldItalic') { \
Set-ItemProperty \$key ('JetBrainsMono NF ' + (\$style -replace 'dI', 'd I') + ' (TrueType)') (\$dir + \$style + '.ttf') }; \
$(_font_load)" || return 1
  ok "JetBrainsMono Nerd Font (Windows)"
}

wsl_ready() {
  local data
  data=$(_windows_data) && [ -f "$(_fragment_file "$data")" ]
}

# The font stays: other profiles may use it by now.
wsl_remove() {
  local data file
  is_wsl || return 0
  data=$(_windows_data) || return 0
  file=$(_fragment_file "$data")
  rm -f "$file"
  rmdir "${file%/*}" 2>/dev/null || true
}
