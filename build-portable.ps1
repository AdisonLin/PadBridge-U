$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$source = Join-Path $root 'source\PadBridge'
$python = Join-Path $root '.venv\Scripts\python.exe'
$work = Join-Path $root 'build\windows'
$dist = Join-Path $root 'dist'
$bundle = Join-Path $dist 'PadBridge U'
$payloadDir = Join-Path $source '.cache\components'
$payload = Join-Path $payloadDir 'VirtualDisplayDriver.zip'

New-Item -ItemType Directory -Force -Path $work, $payloadDir | Out-Null
if (-not (Test-Path -LiteralPath $payload)) {
    throw "Missing driver payload: $payload. Restore VirtualDisplayDriver.zip before building."
}

$env:PYTHONPATH = "$source;$source\vendor\opendisplay-x11"
$env:QT_QPA_PLATFORM = 'offscreen'
$env:PYINSTALLER_CONFIG_DIR = Join-Path $root '.pyinstaller'

$resources = & $python -c @"
import sys
from pathlib import Path
source = Path(r'$source')
sys.path[:0] = [str(source), str(source / 'packaging'), str(source / 'vendor/opendisplay-x11')]
from padbridge_app import PRODUCT_NAME, __version__
from windows_resources import resources
icon, version = resources(source, Path(r'$work'), __version__, PRODUCT_NAME)
print(icon)
print(version)
"@
if ($LASTEXITCODE -ne 0) {
    throw 'Failed to generate Windows icon/version resources.'
}
$icon = $resources[0]
$version = $resources[1]

& $python -m PyInstaller --noconfirm --clean `
    --name 'PadBridge U' --onedir --windowed `
    --icon $icon --version-file $version `
    --paths (Join-Path $source 'vendor\opendisplay-x11') `
    --collect-all av --collect-all zeroconf --collect-all dxcam --collect-all winrt `
    --add-data "$source\padbridge.svg;." `
    --add-data "$source\padbridge_app\windows\styles.qss;padbridge_app\windows" `
    --add-data "$source\padbridge_app\windows\display_control.ps1;padbridge_app\windows" `
    --add-data "$payload;padbridge_app\windows" `
    --copy-metadata av --copy-metadata zeroconf --copy-metadata psutil `
    --copy-metadata PySide6-Essentials `
    --exclude-module gi --exclude-module Xlib --exclude-module tkinter --exclude-module pystray `
    --distpath $dist --workpath $work --specpath $work `
    "$source\app.py"
if ($LASTEXITCODE -ne 0) {
    throw 'PyInstaller build failed.'
}

Copy-Item -LiteralPath $icon -Destination (Join-Path $bundle (Split-Path -Leaf $icon)) -Force
Copy-Item -LiteralPath (Join-Path $source 'LICENSE') -Destination (Join-Path $bundle 'LICENSE') -Force
Copy-Item -LiteralPath (Join-Path $root 'README.md') -Destination (Join-Path $bundle 'README.md') -Force
Copy-Item -LiteralPath (Join-Path $root 'NOTICE.md') -Destination (Join-Path $bundle 'NOTICE.md') -Force
$docs = Join-Path $bundle 'docs'
$projectDocs = Join-Path $docs 'PadBridge-U'
New-Item -ItemType Directory -Force -Path $projectDocs | Out-Null
Copy-Item -LiteralPath (Join-Path $source 'docs\windows.md') -Destination (Join-Path $docs 'windows.md') -Force
Copy-Item -LiteralPath (Join-Path $root 'README.md') -Destination (Join-Path $projectDocs 'README.md') -Force
Copy-Item -LiteralPath (Join-Path $root 'docs\优化说明.md') -Destination (Join-Path $projectDocs '优化说明.md') -Force
Copy-Item -LiteralPath (Join-Path $root 'docs\构建与测试.md') -Destination (Join-Path $projectDocs '构建与测试.md') -Force
Copy-Item -LiteralPath (Join-Path $root 'docs\来源与归属.md') -Destination (Join-Path $projectDocs '来源与归属.md') -Force

& $python -c @"
import pefile
import sys
pe = pefile.PE(r'$bundle\PadBridge U.exe', fast_load=True)
subsystem = pe.OPTIONAL_HEADER.Subsystem
print(f'PE_SUBSYSTEM={subsystem}')
if subsystem != 2:
    sys.exit('Expected Windows GUI subsystem (2), refusing a console executable')
"@
if ($LASTEXITCODE -ne 0) {
    throw 'Built executable is not a Windows GUI-subsystem application.'
}

$buildVersion = (& $python -c "from padbridge_app import __version__; print(__version__)").Trim()
if ($LASTEXITCODE -ne 0 -or -not $buildVersion) {
    throw 'Unable to read the optimized build version.'
}
@{
    product = 'PadBridge U'
    version = $buildVersion
    upstream = 'PadBridge 0.3.4'
    source_archive = 'source.zip'
    optimizations = @(
        'No console window on launch'
        'Tray exit forcibly disconnects and removes the virtual display'
    )
} | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $bundle 'BUILD-INFO-OPTIMIZED.json') -Encoding UTF8

& (Join-Path $root 'package-source.ps1')
$sourceZip = Join-Path $dist "PadBridge-U-$buildVersion-source.zip"
if (-not (Test-Path -LiteralPath $sourceZip)) {
    throw "Source archive was not created: $sourceZip"
}
Copy-Item -LiteralPath $sourceZip -Destination (Join-Path $bundle 'source.zip') -Force

$zip = Join-Path $dist 'PadBridge-U-optimized-windows-x64.zip'
Compress-Archive -LiteralPath $bundle -DestinationPath $zip -Force
$checksumTargets = @((Join-Path $bundle 'PadBridge U.exe'), $zip, $sourceZip)
$checksums = foreach ($target in $checksumTargets) {
    $hash = Get-FileHash -LiteralPath $target -Algorithm SHA256
    "{0}  {1}" -f $hash.Hash.ToLowerInvariant(), (Split-Path -Leaf $target)
}
$checksums | Set-Content -LiteralPath (Join-Path $dist 'SHA256SUMS.txt') -Encoding ASCII
Write-Host "PORTABLE_BUNDLE=$bundle"
Write-Host "PORTABLE_ZIP=$zip"
Write-Host "SOURCE_ZIP=$sourceZip"
