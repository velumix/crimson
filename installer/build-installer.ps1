<#
.SYNOPSIS
    Builds Crimson release binaries (optional), generates installer icons/artwork,
    and compiles dist\Crimson-Setup-<version>-x64.exe via Inno Setup.

.PARAMETER SkipBloodBuild
    Skip running `blood build --release` and reuse existing crimson.exe / crsh.exe.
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
    (Join-Path $env:LOCALAPPDATA "Programs\Blood\bin"),
    "C:\Program Files\LLVM\bin"
)
foreach ($ep in $extraPaths) {
    if ((Test-Path $ep) -and ($env:Path -notlike "*$ep*")) {
        $env:Path = "$ep;$env:Path"
    }
}

Write-Host "Generating installer icons, wizard artwork, and embedded RGBA header..." -ForegroundColor Cyan
& (Join-Path $scriptDir "generate-assets.ps1") -OutDir (Join-Path $scriptDir "assets") -NativeDir (Join-Path $repoRoot "native")

if (-not $SkipBloodBuild) {
    Write-Host "Building crimson-cli.exe, crimson.exe (GUI subsystem), and crsh.exe (release)..." -ForegroundColor Cyan
    Push-Location $repoRoot
    try {
        blood build --release -o crimson-cli.exe
        if ($LASTEXITCODE -ne 0) { throw "blood build crimson-cli.exe failed ($LASTEXITCODE)" }
        Copy-Item -Path (Join-Path $repoRoot "crimson-cli.exe") -Destination (Join-Path $repoRoot "crimson.exe") -Force
        blood build crimson.sh.main --release -o crsh.exe
        if ($LASTEXITCODE -ne 0) { throw "blood build crsh.exe failed ($LASTEXITCODE)" }
    } finally {
        Pop-Location
    }
}

foreach ($bin in @("crimson.exe", "crimson-cli.exe", "crsh.exe")) {
    $p = Join-Path $repoRoot $bin
    if (-not (Test-Path $p)) {
        throw "Missing required binary: $p (run without -SkipBloodBuild)"
    }
}

Write-Host "Setting crimson.exe to WINDOWS_GUI subsystem (zero background console)..." -ForegroundColor Cyan
& (Join-Path $scriptDir "set-subsystem.ps1") -ExePath (Join-Path $repoRoot "crimson.exe") -Subsystem Gui

Write-Host "Embedding Win32 PE icons into crimson.exe, crimson-cli.exe, and crsh.exe..." -ForegroundColor Cyan
& (Join-Path $scriptDir "embed-icon.ps1") -ExePath (Join-Path $repoRoot "crimson.exe") -IcoPath (Join-Path $scriptDir "assets\crimson.ico")
& (Join-Path $scriptDir "embed-icon.ps1") -ExePath (Join-Path $repoRoot "crimson-cli.exe") -IcoPath (Join-Path $scriptDir "assets\crimson.ico")
& (Join-Path $scriptDir "embed-icon.ps1") -ExePath (Join-Path $repoRoot "crsh.exe") -IcoPath (Join-Path $scriptDir "assets\crsh.ico")

# Locate ISCC.exe (Inno Setup 6 or 7)
$iscc = $null
$cmd = Get-Command iscc.exe -ErrorAction SilentlyContinue
if ($cmd) { $iscc = $cmd.Source }

if (-not $iscc) {
    $candidates = @(
        "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
        "C:\Program Files\Inno Setup 6\ISCC.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe")
    )
    $regRoots = @(
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($rr in $regRoots) {
        $hits = Get-ItemProperty $rr -ErrorAction SilentlyContinue | Where-Object {
            $_.PSObject.Properties['DisplayName'] -and
            $_.DisplayName -like "*Inno Setup*" -and
            $_.PSObject.Properties['InstallLocation'] -and
            $_.InstallLocation
        }
        foreach ($h in $hits) {
            $candidates += (Join-Path $h.InstallLocation "ISCC.exe")
        }
    }
    foreach ($c in $candidates) {
        if (Test-Path $c) {
            $iscc = $c
            break
        }
    }
}

if (-not $iscc) {
    throw "Could not locate ISCC.exe (Inno Setup). Install via: winget install JRSoftware.InnoSetup"
}

Write-Host "Compiling installer with: $iscc" -ForegroundColor Cyan
$issPath = Join-Path $scriptDir "crimson.iss"
& $iscc "/DMyAppVersion=$Version" $issPath
if ($LASTEXITCODE -ne 0) {
    throw "ISCC.exe failed with exit code $LASTEXITCODE"
}

$outExe = Join-Path $repoRoot "dist\Crimson-Setup-$Version-x64.exe"
if (-not (Test-Path $outExe)) {
    throw "Expected output installer not found: $outExe"
}

$info = Get-Item $outExe
Write-Host ("Built installer: {0} ({1:N2} MB)" -f $info.FullName, ($info.Length / 1MB)) -ForegroundColor Green
