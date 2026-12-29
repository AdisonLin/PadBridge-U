$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$source = Join-Path $root 'source\PadBridge'
$python = Join-Path $root '.venv\Scripts\python.exe'
$dist = Join-Path $root 'dist'
$buildRoot = [IO.Path]::GetFullPath((Join-Path $root 'build')) + [IO.Path]::DirectorySeparatorChar
$stageRoot = [IO.Path]::GetFullPath((Join-Path $root 'build\source-package'))

if (-not (Test-Path -LiteralPath $source)) {
    throw "Source directory not found: $source"
}
if (-not (Test-Path -LiteralPath $python)) {
    throw "Virtual environment Python not found: $python"
}
if (-not $stageRoot.StartsWith($buildRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to use a staging path outside the build directory: $stageRoot"
}

$env:PYTHONPATH = "$source;$source\vendor\opendisplay-x11"
$version = (& $python -c "from padbridge_app import __version__; print(__version__)").Trim()
if ($LASTEXITCODE -ne 0 -or -not $version) {
    throw 'Unable to read the source package version.'
}

$packageName = "PadBridge-U-$version"
$stage = [IO.Path]::GetFullPath((Join-Path $stageRoot $packageName))
if (-not $stage.StartsWith($buildRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to clean a staging path outside the build directory: $stage"
}
if (Test-Path -LiteralPath $stage) {
    Remove-Item -LiteralPath $stage -Recurse -Force
}

$sourceStage = Join-Path $stage 'source\PadBridge'
New-Item -ItemType Directory -Force -Path $sourceStage | Out-Null
$copyDirectories = @('.cache\components', '.github', 'docs', 'packaging', 'padbridge_app', 'tests', 'vendor')
foreach ($relative in $copyDirectories) {
    $from = Join-Path $source $relative
    if (-not (Test-Path -LiteralPath $from)) {
        throw "Required source directory not found: $from"
    }
    $to = Join-Path $sourceStage $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
    Copy-Item -LiteralPath $from -Destination $to -Recurse -Force
}

$copyFiles = @(
    '.editorconfig', '.gitattributes', '.gitignore', 'app.py', 'bootstrap.ps1',
    'bootstrap.sh', 'CONTRIBUTING.md', 'enable_display.py', 'LICENSE', 'padbridge',
    'padbridge.cmd', 'padbridge.svg', 'README.md', 'requirements-windows-dev.txt',
    'requirements-windows.txt', 'settings.toml', 'test.ps1', 'test.sh'
)
foreach ($relative in $copyFiles) {
    $from = Join-Path $source $relative
    if (-not (Test-Path -LiteralPath $from)) {
        throw "Required source file not found: $from"
    }
    Copy-Item -LiteralPath $from -Destination (Join-Path $sourceStage $relative) -Force
}

Copy-Item -LiteralPath (Join-Path $root 'README.md') -Destination (Join-Path $stage 'README.md') -Force
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination (Join-Path $stage 'LICENSE') -Force
Copy-Item -LiteralPath (Join-Path $root 'NOTICE.md') -Destination (Join-Path $stage 'NOTICE.md') -Force
Copy-Item -LiteralPath (Join-Path $root '.gitignore') -Destination (Join-Path $stage '.gitignore') -Force
Copy-Item -LiteralPath (Join-Path $root 'build-portable.ps1') -Destination (Join-Path $stage 'build-portable.ps1') -Force
Copy-Item -LiteralPath (Join-Path $root 'package-source.ps1') -Destination (Join-Path $stage 'package-source.ps1') -Force
Copy-Item -LiteralPath (Join-Path $root 'test-isolated.ps1') -Destination (Join-Path $stage 'test-isolated.ps1') -Force
Copy-Item -LiteralPath (Join-Path $root 'run-isolated.ps1') -Destination (Join-Path $stage 'run-isolated.ps1') -Force
Copy-Item -LiteralPath (Join-Path $root 'docs') -Destination (Join-Path $stage 'docs') -Recurse -Force

$cacheDirectories = Get-ChildItem -LiteralPath $stage -Recurse -Force -Directory |
    Where-Object { $_.Name -in @('__pycache__', '.pytest_cache') } |
    Sort-Object FullName -Descending
foreach ($directory in $cacheDirectories) {
    Remove-Item -LiteralPath $directory.FullName -Recurse -Force
}
Get-ChildItem -LiteralPath $stage -Recurse -File -Force -Filter '*.pyc' |
    Remove-Item -Force

New-Item -ItemType Directory -Force -Path $dist | Out-Null
$zip = Join-Path $dist "$packageName-source.zip"
if (Test-Path -LiteralPath $zip) {
    Remove-Item -LiteralPath $zip -Force
}
try {
    Compress-Archive -LiteralPath $stage -DestinationPath $zip -CompressionLevel Optimal
} finally {
    if (Test-Path -LiteralPath $stage) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
Write-Host "SOURCE_ZIP=$zip"
