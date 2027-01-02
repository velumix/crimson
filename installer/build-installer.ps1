<#
.SYNOPSIS
    Builds Crimson release binaries (optional) and packs the 100% Pure-Blood
    GPU self-extracting installer dist\Crimson-Setup-<version>-x64.exe
    (Zstd + SHA-256 verified, zero Inno Setup required).

.PARAMETER SkipBloodBuild
    Skip running `blood build --release` and reuse existing crimson.exe, crimson-cli.exe,
    crsh.exe, and crimson-setup.exe.
#>
[CmdletBinding()]
param(
    [switch]$SkipBloodBuild,
    [string]$Version = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir

# Read version from package.blood if not specified
if (-not $Version) {
    $pkgText = Get-Content (Join-Path $repoRoot "package.blood") -Raw
    if ($pkgText -match 'version:\s*"([^"]+)"') {
        $Version = $Matches[1]
    } else {
        $Version = "0.3.1"
    }
}

# Ensure Blood & LLVM are on PATH if installed in standard locations
$extraPaths = @(
    (Join-Path $env:USERPROFILE ".blood\bin"),
    (Join-Path $env:LOCALAPPDATA "Programs\Blood\bin"),
    "C:\Program Files\LLVM\bin"
)
foreach ($ep in $extraPaths) {
    if ((Test-Path $ep) -and ($env:Path -notlike "*$ep*")) {
        $env:Path = "$ep;$env:Path"
    }
}

Write-Host "Generating icons and embedded RGBA logo header..." -ForegroundColor Cyan
& (Join-Path $scriptDir "generate-assets.ps1") -OutDir (Join-Path $scriptDir "assets") -NativeDir (Join-Path $repoRoot "native")

if (-not $SkipBloodBuild) {
    Write-Host "Building crimson-cli.exe, crimson.exe (WINDOWS_GUI), crsh.exe, and Pure-Blood crimson-setup.exe (release)..." -ForegroundColor Cyan
    Push-Location $repoRoot
    try {
        blood build --release -o crimson-cli.exe
        if ($LASTEXITCODE -ne 0) { throw "blood build crimson-cli.exe failed ($LASTEXITCODE)" }

        # Patch staged copy to WINDOWS_GUI BEFORE replacing crimson.exe so crimson.exe
        # can never exist on disk with a console subsystem (subsys=3).
        $stagedGui = Join-Path $repoRoot "crimson.gui.tmp.exe"
        Copy-Item -Path (Join-Path $repoRoot "crimson-cli.exe") -Destination $stagedGui -Force
        & (Join-Path $scriptDir "set-subsystem.ps1") -ExePath $stagedGui -Subsystem Gui
        Move-Item -Path $stagedGui -Destination (Join-Path $repoRoot "crimson.exe") -Force

        blood build crimson.sh.main --release -o crsh.exe
        if ($LASTEXITCODE -ne 0) { throw "blood build crsh.exe failed ($LASTEXITCODE)" }

        $stagedSetup = Join-Path $repoRoot "crimson-setup.gui.tmp.exe"
        blood build crimson.setup.main --release -o $stagedSetup
        if ($LASTEXITCODE -ne 0) { throw "blood build crimson-setup.exe failed ($LASTEXITCODE)" }
        & (Join-Path $scriptDir "set-subsystem.ps1") -ExePath $stagedSetup -Subsystem Gui
        Move-Item -Path $stagedSetup -Destination (Join-Path $repoRoot "crimson-setup.exe") -Force
    } finally {
        Pop-Location
    }
}

foreach ($bin in @("crimson.exe", "crimson-cli.exe", "crsh.exe", "crimson-setup.exe")) {
    $p = Join-Path $repoRoot $bin
    if (-not (Test-Path $p)) {
        throw "Missing required binary: $p (run without -SkipBloodBuild)"
    }
}

Write-Host "Ensuring crimson.exe and crimson-setup.exe use WINDOWS_GUI subsystem (zero background console)..." -ForegroundColor Cyan
& (Join-Path $scriptDir "set-subsystem.ps1") -ExePath (Join-Path $repoRoot "crimson.exe") -Subsystem Gui
& (Join-Path $scriptDir "set-subsystem.ps1") -ExePath (Join-Path $repoRoot "crimson-setup.exe") -Subsystem Gui

# Blood embeds crimson.ico natively via package.blood; swap crsh.exe to its distinct crsh.ico
Write-Host "Embedding distinct crsh.ico into crsh.exe..." -ForegroundColor Cyan
& (Join-Path $scriptDir "embed-icon.ps1") -ExePath (Join-Path $repoRoot "crsh.exe") -IcoPath (Join-Path $scriptDir "assets\crsh.ico")

$outExe = Join-Path $repoRoot "dist\Crimson-Setup-$Version-x64.exe"
Write-Host "Packing Pure-Blood Zstd + SHA-256 self-extracting installer -> $outExe ..." -ForegroundColor Cyan
& (Join-Path $repoRoot "crimson-setup.exe") --pack --src $repoRoot --out $outExe
if ($LASTEXITCODE -ne 0) {
    throw "crimson-setup.exe --pack failed with exit code $LASTEXITCODE"
}

if (-not (Test-Path $outExe)) {
    throw "Expected output installer not found: $outExe"
}

$info = Get-Item $outExe
Write-Host ("Built Pure-Blood installer: {0} ({1:N2} MB)" -f $info.FullName, ($info.Length / 1MB)) -ForegroundColor Green
