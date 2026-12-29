$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$exe = Join-Path $root 'dist\PadBridge U\PadBridge U.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    throw "Optimized build not found. Run build-portable.ps1 first: $exe"
}

$running = Get-Process -Name 'PadBridge' -ErrorAction SilentlyContinue
if ($running) {
    throw 'The upstream PadBridge is running. Exit it before starting PadBridge U.'
}

$profileRoot = Join-Path $root 'test-profile'
$local = Join-Path $profileRoot 'LocalAppData'
$roaming = Join-Path $profileRoot 'RoamingAppData'
$temp = Join-Path $profileRoot 'Temp'
New-Item -ItemType Directory -Force -Path $local, $roaming, $temp | Out-Null

$env:LOCALAPPDATA = $local
$env:APPDATA = $roaming
$env:TEMP = $temp
$env:TMP = $temp
$env:PADBRIDGE_ISOLATED_BUILD = $root

Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
