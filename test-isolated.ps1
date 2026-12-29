param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$PytestArgs
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$source = Join-Path $root 'source\PadBridge'
$profileRoot = Join-Path $root 'test-profile'
$local = Join-Path $profileRoot 'LocalAppData'
$roaming = Join-Path $profileRoot 'RoamingAppData'
$temp = Join-Path $profileRoot 'Temp'
New-Item -ItemType Directory -Force -Path $local, $roaming, $temp | Out-Null

$env:LOCALAPPDATA = $local
$env:APPDATA = $roaming
$env:TEMP = $temp
$env:TMP = $temp
$env:QT_QPA_PLATFORM = 'offscreen'
$env:PYTHONPATH = "$source;$source\vendor\opendisplay-x11"

$python = Join-Path $root '.venv\Scripts\python.exe'
if ($PytestArgs.Count -eq 0) {
    $PytestArgs = @('tests\windows')
}
Push-Location $source
try {
    & $python -m pytest @PytestArgs
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}
exit $code
