<#
.SYNOPSIS
    Compiles Crimson's freestanding transparent Ruby Crystal master icons
    (installer/assets/master/*.png) into multi-resolution Windows ICOs
    (crimson.ico, crsh.ico, blood-file.ico) and the embedded straight-alpha RGBA
    header (native/crimson_logo_data.h) used by the GPU titlebar, Pure-Blood
    Setup wizard, and runtime WM_SETICON.
#>
[CmdletBinding()]
param(
    [string]$OutDir = "",
    [string]$NativeDir = "",
    [switch]$SavePreview
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
if (-not $OutDir) { $OutDir = Join-Path $scriptDir "assets" }
if (-not $NativeDir) { $NativeDir = Join-Path $repoRoot "native" }
$masterDir = Join-Path $OutDir "master"

Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $NativeDir | Out-Null

function Load-ScaledMaster {
    param([string]$MasterPath, [int]$TargetSize, [float]$PadFrac = 0.02)
    if (-not (Test-Path $MasterPath)) {
        throw "Missing master icon artwork: $MasterPath"
    }
    $src = New-Object System.Drawing.Bitmap($MasterPath)
    try {
        $outBmp = New-Object System.Drawing.Bitmap($TargetSize, $TargetSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $g = [System.Drawing.Graphics]::FromImage($outBmp)
        try {
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
            $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
            $g.Clear([System.Drawing.Color]::Transparent)

            $pad = [float]([Math]::Floor($TargetSize * $PadFrac))
            $drawSz = [float]($TargetSize - 2.0 * $pad)
            $attrs = New-Object System.Drawing.Imaging.ImageAttributes
            $attrs.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
            $destRect = New-Object System.Drawing.Rectangle([int]$pad, [int]$pad, [int]$drawSz, [int]$drawSz)
            $g.DrawImage($src, $destRect, 0, 0, $src.Width, $src.Height, [System.Drawing.GraphicsUnit]::Pixel, $attrs)
            $attrs.Dispose()
        } finally {
            $g.Dispose()
        }
        return $outBmp
    } finally {
        $src.Dispose()
    }
}

function Write-MultiResIcoFromMaster {
    param([string]$MasterPath, [string]$OutIcoPath, [int[]]$Sizes)
    $pngList = New-Object System.Collections.ArrayList
    foreach ($sz in $Sizes) {
        $bmp = Load-ScaledMaster -MasterPath $MasterPath -TargetSize $sz -PadFrac 0.02
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        [void]$pngList.Add($ms.ToArray())
        $ms.Dispose()
    }

    $fs = [System.IO.File]::Open($OutIcoPath, [System.IO.FileMode]::Create)
    $bw = New-Object System.IO.BinaryWriter($fs)
    try {
        $bw.Write([UInt16]0)
        $bw.Write([UInt16]1)
        $bw.Write([UInt16]$Sizes.Count)
        $offset = 6 + 16 * $Sizes.Count
        for ($i = 0; $i -lt $Sizes.Count; $i++) {
            $w = if ($Sizes[$i] -eq 256) { 0 } else { $Sizes[$i] }
            $bytes = $pngList[$i]
            $bw.Write([Byte]$w)
            $bw.Write([Byte]$w)
            $bw.Write([Byte]0)
            $bw.Write([Byte]0)
            $bw.Write([UInt16]1)
            $bw.Write([UInt16]32)
            $bw.Write([UInt32]$bytes.Length)
            $bw.Write([UInt32]$offset)
            $offset += $bytes.Length
        }
        for ($i = 0; $i -lt $Sizes.Count; $i++) {
            $bw.Write($pngList[$i])
        }
    } finally {
        $bw.Close()
        $fs.Close()
    }
}

function Format-RgbaCArray {
    param([System.Drawing.Bitmap]$Bmp, [string]$VarName)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("static const unsigned char $VarName[$($Bmp.Width * $Bmp.Height * 4)] = {")
    for ($y = 0; $y -lt $Bmp.Height; $y++) {
        [void]$sb.Append("    ")
        for ($x = 0; $x -lt $Bmp.Width; $x++) {
            $c = $Bmp.GetPixel($x, $y)
            [void]$sb.AppendFormat("{0},{1},{2},{3},", $c.R, $c.G, $c.B, $c.A)
        }
        [void]$sb.AppendLine()
    }
    [void]$sb.AppendLine("};")
    return $sb.ToString()
}

$crimsonMaster = Join-Path $masterDir "crimson-master.png"
$crshMaster    = Join-Path $masterDir "crsh-master.png"
$bloodMaster   = Join-Path $masterDir "blood-file-master.png"
$icoSizes      = @(16, 24, 32, 48, 64, 128, 256)

Write-MultiResIcoFromMaster -MasterPath $crimsonMaster -OutIcoPath (Join-Path $OutDir "crimson.ico")    -Sizes $icoSizes
Write-MultiResIcoFromMaster -MasterPath $crshMaster    -OutIcoPath (Join-Path $OutDir "crsh.ico")       -Sizes $icoSizes
Write-MultiResIcoFromMaster -MasterPath $bloodMaster   -OutIcoPath (Join-Path $OutDir "blood-file.ico") -Sizes $icoSizes

# Embedded 128x128 straight-alpha RGBA header for Retina boot loader, GPU titlebar, Setup GUI, and runtime WM_SETICON
$logoDim = 128
$logoHi = Load-ScaledMaster -MasterPath $crimsonMaster -TargetSize $logoDim -PadFrac 0.02
$crshHi = Load-ScaledMaster -MasterPath $crshMaster    -TargetSize $logoDim -PadFrac 0.02

$hdr = New-Object System.Text.StringBuilder
[void]$hdr.AppendLine("/* Auto-generated by installer/generate-assets.ps1 from installer/assets/master/*.png */")
[void]$hdr.AppendLine("#ifndef CRIMSON_LOGO_DATA_H")
[void]$hdr.AppendLine("#define CRIMSON_LOGO_DATA_H")
[void]$hdr.AppendLine("#define CRIMSON_LOGO_DIM $logoDim")
[void]$hdr.Append((Format-RgbaCArray -Bmp $logoHi -VarName "CRIMSON_LOGO_RGBA"))
[void]$hdr.Append((Format-RgbaCArray -Bmp $crshHi -VarName "CRSH_LOGO_RGBA"))
[void]$hdr.AppendLine("#endif")
[System.IO.File]::WriteAllText((Join-Path $NativeDir "crimson_logo_data.h"), $hdr.ToString(), [System.Text.Encoding]::ASCII)

# Touch native/win_chrome.c so incremental Blood builds always recompile the embedded header
$winChromeC = Join-Path $NativeDir "win_chrome.c"
if (Test-Path $winChromeC) {
    (Get-Item $winChromeC).LastWriteTimeUtc = [DateTime]::UtcNow
}

if ($SavePreview) {
    $prev = New-Object System.Drawing.Bitmap(640, 320, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $pg = [System.Drawing.Graphics]::FromImage($prev)
    $pg.Clear([System.Drawing.Color]::FromArgb(255, 19, 21, 28))
    $b256 = Load-ScaledMaster -MasterPath $crimsonMaster -TargetSize 256 -PadFrac 0.02
    $c128 = Load-ScaledMaster -MasterPath $crshMaster    -TargetSize 128 -PadFrac 0.02
    $f128 = Load-ScaledMaster -MasterPath $bloodMaster   -TargetSize 128 -PadFrac 0.02
    $b24  = Load-ScaledMaster -MasterPath $crimsonMaster -TargetSize 24  -PadFrac 0.02
    $pg.DrawImage($b256, 24, 32, 256, 256)
    $pg.DrawImage($c128, 312, 32, 128, 128)
    $pg.DrawImage($f128, 472, 32, 128, 128)
    $pg.DrawImage($logoHi, 312, 192, 64, 64)
    $pg.DrawImage($b24, 384, 204, 24, 24)
    $pg.Dispose()
    $prev.Save((Join-Path $OutDir "logo-preview.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $prev.Dispose(); $b256.Dispose(); $c128.Dispose(); $f128.Dispose(); $b24.Dispose()
}

$logoHi.Dispose()
$crshHi.Dispose()

Get-ChildItem $OutDir -File | Select-Object Name, Length
Get-Item (Join-Path $NativeDir "crimson_logo_data.h") | Select-Object Name, Length
