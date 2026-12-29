<#
.SYNOPSIS
  Sets up Noctra on Windows: the shell runs in WSL 2, Windows Terminal gets a profile with colours and font.
.DESCRIPTION
  Changes nothing on Windows itself. The installer inside of WSL shows what it does and asks first.
.PARAMETER Distribution
  WSL distribution, by default the default one.
#>
[CmdletBinding()]
param([ValidatePattern('^[\w. -]+$')][string]$Distribution)

$ErrorActionPreference = 'Stop'
# Older versions of WSL ignore this and write UTF-16, which arrives with zeros between the letters.
$env:WSL_UTF8 = '1'

if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
  Write-Host 'WSL is missing. Run this as administrator, restart Windows and start again:  wsl --install -d Ubuntu'
  exit 1
}
# Distributions of Docker are no place to work in.
$found = @(wsl.exe --list --quiet | ForEach-Object { ("$_" -replace "`0", '').Trim() } | Where-Object { $_ -and $_ -notlike 'docker-desktop*' })
if ($LASTEXITCODE -ne 0 -or -not $found) {
  Write-Host 'No Linux distribution found. Run this, create your Linux user and start again:  wsl --install -d Ubuntu'
  exit 1
}
if (-not $Distribution) { $Distribution = $found[0] }
if ($found -notcontains $Distribution) {
  Write-Host "Unknown distribution: $Distribution. Installed: $($found -join ', ')"
  exit 1
}

# No double quotes in here: Windows PowerShell does not pass them on.
$script = @'
if grep -q Microsoft /proc/version; then echo This is WSL 1. Run in Windows: wsl --set-version NAME 2; exit 3; fi
if [ $(id -u) = 0 ]; then echo Please create a Linux user first, Noctra is not made for root.; exit 3; fi
if ! command -v git >/dev/null || ! command -v curl >/dev/null; then
  command -v apt-get >/dev/null || { echo Please install git and curl first.; exit 3; }
  echo sudo apt-get install git curl
  sudo apt-get update -q && sudo apt-get install -y git curl || exit 1
fi
cd && dir=.local/share/noctra
[ -d $dir/.git ] || git clone -q https://github.com/alfavers/noctra.git $dir || exit 1
exec $dir/install.sh
'@ -replace "`r", ''

Write-Host "Noctra: $Distribution"
wsl.exe --distribution $Distribution --cd '~' --exec bash -c $script
exit $LASTEXITCODE
