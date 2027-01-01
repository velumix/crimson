<#
.SYNOPSIS
    Generates Crimson's bespoke faceted Blood-emblem icons (crimson.ico, crsh.ico, blood-file.ico),
    Inno Setup modern wizard artwork (wizard-sidebar.bmp, wizard-small.bmp),
    and the C RGBA header (native/crimson_logo_data.h) used for the in-window GPU logo and runtime WM_SETICON.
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

Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
New-Item -ItemType Directory -Force -Path $NativeDir | Out-Null

function New-BloodDropPath {
    param([float]$X, [float]$Y, [float]$BoxSize)
    # Official blood-lang.org droplet normalized inside a square of side BoxSize
    $s = $BoxSize / 556.0
    $ox = $X - 234.0 * $s
    $oy = $Y - 244.75 * $s
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc([float](492.0*$s + $ox), [float](297.48*$s + $oy), [float](40.0*$s), [float](40.0*$s), -150.0, 120.0)
    $p.AddArc([float](354.0*$s + $ox), [float](432.02*$s + $oy), [float](316.0*$s), [float](316.0*$s), -30.44, 240.88)
    $p.CloseFigure()
    return $p
}

function New-RoundedRectPath {
    param([float]$X, [float]$Y, [float]$W, [float]$H, [float]$R)
    $d = $R * 2.0
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc($X, $Y, $d, $d, 180, 90)
    $p.AddArc($X + $W - $d, $Y, $d, $d, 270, 90)
    $p.AddArc($X + $W - $d, $Y + $H - $d, $d, $d, 0, 90)
    $p.AddArc($X, $Y + $H - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function Draw-ObsidianTile {
    param($g, [float]$sz)
    $pad = [float]($sz * 0.04)
    $w = [float]($sz - 2.0 * $pad)
    $r = [float]($sz * 0.23)
    $tile = New-RoundedRectPath -X $pad -Y $pad -W $w -H $w -R $r

    # Deep obsidian gradient (padded +-2px to avoid 1px GDI+ endpoint wrap)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]0, [float]($pad - 2.0)),
        [System.Drawing.PointF]::new([float]0, [float]($pad + $w + 2.0)),
        [System.Drawing.Color]::FromArgb(255, 24, 18, 26),
        [System.Drawing.Color]::FromArgb(255, 11, 11, 15)
    )
    $g.FillPath($bgBrush, $tile)
    $bgBrush.Dispose()

    # Subtle radial crimson ambient glow behind emblem (clipped to tile)
    $state = $g.Save()
    $g.SetClip($tile)
    $glowR = [float]($sz * 0.88)
    $glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $glowPath.AddEllipse([float](($sz - $glowR) / 2.0), [float]($sz * 0.08), $glowR, $glowR)
    $glowBrush = New-Object System.Drawing.Drawing2D.PathGradientBrush($glowPath)
    $glowBrush.CenterColor = [System.Drawing.Color]::FromArgb(72, 220, 31, 58)
    $glowBrush.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 220, 31, 58))
    $g.FillPath($glowBrush, $glowPath)
    $glowBrush.Dispose()
    $glowPath.Dispose()
    $g.Restore($state)

    # Crisp 2-tone crimson-obsidian rim bevel (padded +-2px to avoid GDI+ wrap seam)
    $penW = [float]([Math]::Max(1.2, $sz * 0.028))
    $rimBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]0, [float]($pad - 2.0)),
        [System.Drawing.PointF]::new([float]0, [float]($pad + $w + 2.0)),
        [System.Drawing.Color]::FromArgb(255, 110, 34, 52),
        [System.Drawing.Color]::FromArgb(255, 42, 22, 30)
    )
    $rimPen = New-Object System.Drawing.Pen($rimBrush, $penW)
    $g.DrawPath($rimPen, $tile)
    $rimPen.Dispose()
    $rimBrush.Dispose()
    $tile.Dispose()
}

function Draw-FacetedBloodDrop {
    param($g, [float]$X, [float]$Y, [float]$BoxSize, [bool]$WithChevron = $true)
    $drop = New-BloodDropPath -X $X -Y $Y -BoxSize $BoxSize
    $cx = [float]($X + $BoxSize * 0.5)

    $state = $g.Save()
    $g.SetClip($drop)

    # Base vibrant crimson fill (left/highlight side)
    $leftBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]$X, [float]$Y),
        [System.Drawing.PointF]::new([float]($X + $BoxSize), [float]($Y + $BoxSize)),
        [System.Drawing.Color]::FromArgb(255, 255, 58, 86),
        [System.Drawing.Color]::FromArgb(255, 212, 24, 52)
    )
    $g.FillPath($leftBrush, $drop)
    $leftBrush.Dispose()

    # Right half deep ruby crystal facet
    $rightBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]$cx, [float]$Y),
        [System.Drawing.PointF]::new([float]($X + $BoxSize), [float]($Y + $BoxSize)),
        [System.Drawing.Color]::FromArgb(255, 198, 20, 48),
        [System.Drawing.Color]::FromArgb(255, 122, 10, 30)
    )
    $g.FillRectangle($rightBrush, [float]$cx, [float]$Y, [float]($BoxSize * 0.55), [float]($BoxSize * 1.05))
    $rightBrush.Dispose()

    # Crisp diagonal lower shadow facet for gem-cut look
    $facetPts = [System.Drawing.PointF[]]@(
        [System.Drawing.PointF]::new([float]$cx, [float]($Y + $BoxSize * 0.58)),
        [System.Drawing.PointF]::new([float]($X + $BoxSize * 0.92), [float]($Y + $BoxSize * 0.42)),
        [System.Drawing.PointF]::new([float]($X + $BoxSize * 0.92), [float]($Y + $BoxSize * 1.02)),
        [System.Drawing.PointF]::new([float]($X + $BoxSize * 0.12), [float]($Y + $BoxSize * 1.02))
    )
    $facetBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(52, 60, 4, 16))
    $g.FillPolygon($facetBrush, $facetPts)
    $facetBrush.Dispose()

    # Subtle specular highlight glint on upper-left flank
    $glintPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(115, 255, 210, 218), [float]([Math]::Max(1.0, $BoxSize * 0.042)))
    $glintPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $glintPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawLine(
        $glintPen,
        [float]($X + $BoxSize * 0.44),
        [float]($Y + $BoxSize * 0.23),
        [float]($X + $BoxSize * 0.31),
        [float]($Y + $BoxSize * 0.50)
    )
    $glintPen.Dispose()

    $g.Restore($state)

    # Integrated geometric terminal chevron '>' carved in the lower body
    if ($WithChevron) {
        $stroke = [float]([Math]::Max(1.5, $BoxSize * 0.095))
        $chevPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(245, 13, 12, 17), $stroke)
        $chevPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
        $chevPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
        $chevPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
        $cPts = [System.Drawing.PointF[]]@(
            [System.Drawing.PointF]::new([float]($X + $BoxSize * 0.42), [float]($Y + $BoxSize * 0.52)),
            [System.Drawing.PointF]::new([float]($X + $BoxSize * 0.59), [float]($Y + $BoxSize * 0.63)),
            [System.Drawing.PointF]::new([float]($X + $BoxSize * 0.42), [float]($Y + $BoxSize * 0.74))
        )
        $g.DrawLines($chevPen, $cPts)
        $chevPen.Dispose()
    }

    $drop.Dispose()
}

function Draw-CrimsonAppIcon {
    param($g, [float]$sz)
    Draw-ObsidianTile -g $g -sz $sz
    $dropBox = [float]($sz * 0.76)
    $dx = [float](($sz - $dropBox) / 2.0)
    $dy = [float](($sz - $dropBox) / 2.0 - $sz * 0.01)
    Draw-FacetedBloodDrop -g $g -X $dx -Y $dy -BoxSize $dropBox -WithChevron $true
}

function Draw-CrshAppIcon {
    param($g, [float]$sz)
    Draw-ObsidianTile -g $g -sz $sz
    $stroke = [float]([Math]::Max(1.8, $sz * 0.10))
    $chevBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]0, [float]($sz * 0.25)),
        [System.Drawing.PointF]::new([float]0, [float]($sz * 0.75)),
        [System.Drawing.Color]::FromArgb(255, 255, 62, 92),
        [System.Drawing.Color]::FromArgb(255, 200, 20, 48)
    )
    $chevPen = New-Object System.Drawing.Pen($chevBrush, $stroke)
    $chevPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $chevPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $chevPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $pts = [System.Drawing.PointF[]]@(
        [System.Drawing.PointF]::new([float]($sz * 0.25), [float]($sz * 0.33)),
        [System.Drawing.PointF]::new([float]($sz * 0.46), [float]($sz * 0.50)),
        [System.Drawing.PointF]::new([float]($sz * 0.25), [float]($sz * 0.67))
    )
    $g.DrawLines($chevPen, $pts)
    $chevPen.Dispose()
    $chevBrush.Dispose()

    $barPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 242, 242, 248), $stroke)
    $barPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $barPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawLine($barPen, [float]($sz * 0.54), [float]($sz * 0.67), [float]($sz * 0.76), [float]($sz * 0.67))
    $barPen.Dispose()
}

function Render-SupersampledBitmap {
    param([int]$TargetSize, [scriptblock]$DrawAt)
    # Render at 4x (min 256px) and downsample with HighQualityBicubic for razor-sharp edges
    $hi = [Math]::Max(256, $TargetSize * 4)
    $hiBmp = New-Object System.Drawing.Bitmap($hi, $hi, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $hg = [System.Drawing.Graphics]::FromImage($hiBmp)
    $hg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $hg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $hg.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $hg.Clear([System.Drawing.Color]::Transparent)
    & $DrawAt $hg ([float]$hi)
    $hg.Dispose()

    if ($TargetSize -eq $hi) { return $hiBmp }

    $outBmp = New-Object System.Drawing.Bitmap($TargetSize, $TargetSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $og = [System.Drawing.Graphics]::FromImage($outBmp)
    $og.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $og.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $og.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $og.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $og.Clear([System.Drawing.Color]::Transparent)
    $og.DrawImage($hiBmp, 0, 0, $TargetSize, $TargetSize)
    $og.Dispose()
    $hiBmp.Dispose()
    return $outBmp
}

function Write-MultiResIco {
    param([string]$Path, [int[]]$Sizes, [scriptblock]$DrawAt)
    $pngList = New-Object System.Collections.ArrayList
    foreach ($sz in $Sizes) {
        $bmp = Render-SupersampledBitmap -TargetSize $sz -DrawAt $DrawAt
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        [void]$pngList.Add($ms.ToArray())
        $ms.Dispose()
    }

    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Create)
    $bw = New-Object System.IO.BinaryWriter($fs)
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
    $bw.Close()
    $fs.Close()
}

$icoSizes = @(16, 24, 32, 48, 64, 128, 256)

Write-MultiResIco -Path (Join-Path $OutDir "crimson.ico") -Sizes $icoSizes -DrawAt {
    param($g, $sz)
    Draw-CrimsonAppIcon -g $g -sz $sz
}

Write-MultiResIco -Path (Join-Path $OutDir "crsh.ico") -Sizes $icoSizes -DrawAt {
    param($g, $sz)
    Draw-CrshAppIcon -g $g -sz $sz
}

Write-MultiResIco -Path (Join-Path $OutDir "blood-file.ico") -Sizes $icoSizes -DrawAt {
    param($g, $sz)
    Draw-FacetedBloodDrop -g $g -X 0 -Y 0 -BoxSize $sz -WithChevron $false
}

# Wizard sidebar (328x628) + small icon (110x110)
function Write-WizardSidebar {
    param([string]$Path, [int]$W, [int]$H)
    $bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]0, [float]0),
        [System.Drawing.PointF]::new([float]0, [float]$H),
        [System.Drawing.Color]::FromArgb(255, 20, 14, 20),
        [System.Drawing.Color]::FromArgb(255, 10, 10, 13)
    )
    $g.FillRectangle($bg, 0, 0, $W, $H)
    $bg.Dispose()

    $ruleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 220, 31, 58))
    $ruleW = [int][Math]::Max(2, [Math]::Round($W * 0.018))
    $g.FillRectangle($ruleBrush, $W - $ruleW, 0, $ruleW, $H)
    $ruleBrush.Dispose()

    $iconSz = [int][Math]::Round($W * 0.56)
    $iconBmp = Render-SupersampledBitmap -TargetSize $iconSz -DrawAt { param($ig, $isz) Draw-CrimsonAppIcon -g $ig -sz $isz }
    $g.DrawImage($iconBmp, [int](($W - $iconSz) / 2), [int]($H * 0.19), $iconSz, $iconSz)
    $iconBmp.Dispose()

    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $titleFont = New-Object System.Drawing.Font("Segoe UI", [float]($W * 0.125), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $subFont = New-Object System.Drawing.Font("Consolas", [float]($W * 0.068), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $whiteBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 248, 248, 250))
    $mutedBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 160, 156, 168))
    $redBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 220, 31, 58))

    $g.DrawString("CRIMSON", $titleFont, $whiteBrush, [float]($W / 2.0), [float]($H * 0.55), $sf)
    $g.DrawString("GPU TERMINAL", $subFont, $mutedBrush, [float]($W / 2.0), [float]($H * 0.64), $sf)
    $g.DrawString("AI AGENT + CRSH", $subFont, $mutedBrush, [float]($W / 2.0), [float]($H * 0.69), $sf)
    $g.DrawString("PURE BLOOD", $subFont, $redBrush, [float]($W / 2.0), [float]($H * 0.86), $sf)

    $titleFont.Dispose(); $subFont.Dispose(); $whiteBrush.Dispose(); $mutedBrush.Dispose(); $redBrush.Dispose(); $sf.Dispose()
    $g.Dispose()
    $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bmp.Dispose()
}

function Write-WizardSmall {
    param([string]$Path, [int]$W, [int]$H)
    $bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.Clear([System.Drawing.Color]::FromArgb(255, 12, 12, 16))
    $iconBmp = Render-SupersampledBitmap -TargetSize $W -DrawAt { param($ig, $isz) Draw-CrimsonAppIcon -g $ig -sz $isz }
    $g.DrawImage($iconBmp, 0, 0, $W, $H)
    $iconBmp.Dispose()
    $g.Dispose()
    $bmp.Save($Path, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bmp.Dispose()
}

Write-WizardSidebar -Path (Join-Path $OutDir "wizard-sidebar.bmp") -W 328 -H 628
Write-WizardSmall -Path (Join-Path $OutDir "wizard-small.bmp") -W 110 -H 110

# Generate native/crimson_logo_data.h (48x48 straight-alpha RGBA for GPU titlebar + runtime WM_SETICON)
function Format-RgbaCArray {
    param([System.Drawing.Bitmap]$Bmp, [string]$VarName)
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("static const unsigned char $VarName[$($Bmp.Width * $Bmp.Height * 4)] = {")
    $count = 0
    for ($y = 0; $y -lt $Bmp.Height; $y++) {
        [void]$sb.Append("    ")
        for ($x = 0; $x -lt $Bmp.Width; $x++) {
            $c = $Bmp.GetPixel($x, $y)
            [void]$sb.AppendFormat("{0},{1},{2},{3},", $c.R, $c.G, $c.B, $c.A)
            $count += 4
        }
        [void]$sb.AppendLine()
    }
    [void]$sb.AppendLine("};")
    return $sb.ToString()
}

$logo48 = Render-SupersampledBitmap -TargetSize 48 -DrawAt { param($ig, $isz) Draw-CrimsonAppIcon -g $ig -sz $isz }
$crsh48 = Render-SupersampledBitmap -TargetSize 48 -DrawAt { param($ig, $isz) Draw-CrshAppIcon -g $ig -sz $isz }

$hdr = New-Object System.Text.StringBuilder
[void]$hdr.AppendLine("/* Auto-generated by installer/generate-assets.ps1 — do not edit manually. */")
[void]$hdr.AppendLine("#ifndef CRIMSON_LOGO_DATA_H")
[void]$hdr.AppendLine("#define CRIMSON_LOGO_DATA_H")
[void]$hdr.AppendLine("#define CRIMSON_LOGO_DIM 48")
[void]$hdr.Append((Format-RgbaCArray -Bmp $logo48 -VarName "CRIMSON_LOGO_RGBA"))
[void]$hdr.Append((Format-RgbaCArray -Bmp $crsh48 -VarName "CRSH_LOGO_RGBA"))
[void]$hdr.AppendLine("#endif")
[System.IO.File]::WriteAllText((Join-Path $NativeDir "crimson_logo_data.h"), $hdr.ToString(), [System.Text.Encoding]::ASCII)

if ($SavePreview) {
    # Save contact sheet preview when explicitly requested via -SavePreview
    $prev = New-Object System.Drawing.Bitmap(640, 320, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $pg = [System.Drawing.Graphics]::FromImage($prev)
    $pg.Clear([System.Drawing.Color]::FromArgb(255, 19, 21, 28))
    $b256 = Render-SupersampledBitmap -TargetSize 256 -DrawAt { param($ig, $isz) Draw-CrimsonAppIcon -g $ig -sz $isz }
    $c128 = Render-SupersampledBitmap -TargetSize 128 -DrawAt { param($ig, $isz) Draw-CrshAppIcon -g $ig -sz $isz }
    $f128 = Render-SupersampledBitmap -TargetSize 128 -DrawAt { param($ig, $isz) Draw-FacetedBloodDrop -g $ig -X 0 -Y 0 -BoxSize $isz -WithChevron $false }
    $b24 = Render-SupersampledBitmap -TargetSize 24 -DrawAt { param($ig, $isz) Draw-CrimsonAppIcon -g $ig -sz $isz }
    $pg.DrawImage($b256, 24, 32, 256, 256)
    $pg.DrawImage($c128, 312, 32, 128, 128)
    $pg.DrawImage($f128, 472, 32, 128, 128)
    $pg.DrawImage($logo48, 312, 192, 48, 48)
    $pg.DrawImage($b24, 384, 204, 24, 24)
    $pg.Dispose()
    $prev.Save((Join-Path $OutDir "logo-preview.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $prev.Dispose(); $b256.Dispose(); $c128.Dispose(); $f128.Dispose(); $b24.Dispose()
}
$logo48.Dispose(); $crsh48.Dispose()

Get-ChildItem $OutDir | Select-Object Name, Length
Get-Item (Join-Path $NativeDir "crimson_logo_data.h") | Select-Object Name, Length
