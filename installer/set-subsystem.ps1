<#
.SYNOPSIS
    Sets the Windows PE OptionalHeader.Subsystem field (2 = WINDOWS_GUI, 3 = WINDOWS_CUI)
    and updates the PE checksum via imagehlp.dll!MapFileAndCheckSumW.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ExePath,
    [ValidateSet("Gui", "Console")][string]$Subsystem = "Gui"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ExePath = (Resolve-Path $ExePath).Path
$targetVal = if ($Subsystem -eq "Gui") { [UInt16]2 } else { [UInt16]3 }

$bytes = [System.IO.File]::ReadAllBytes($ExePath)
if ($bytes.Length -lt 0x40 -or $bytes[0] -ne 0x4D -or $bytes[1] -ne 0x5A) {
    throw "Not a valid MZ/PE executable: $ExePath"
}
$peOff = [BitConverter]::ToInt32($bytes, 0x3C)
if ($bytes[$peOff] -ne 0x50 -or $bytes[$peOff + 1] -ne 0x45 -or $bytes[$peOff + 2] -ne 0 -or $bytes[$peOff + 3] -ne 0) {
    throw "Invalid PE signature in: $ExePath"
}
# OptionalHeader starts at peOff + 24; Subsystem is at OptionalHeader + 68 for both PE32 and PE32+
$subsysOff = $peOff + 24 + 68
$subBytes = [BitConverter]::GetBytes($targetVal)
$bytes[$subsysOff] = $subBytes[0]
$bytes[$subsysOff + 1] = $subBytes[1]

function Write-BytesWithRetry([string]$Path, [byte[]]$Data) {
    for ($attempt = 1; $attempt -le 8; $attempt++) {
        try {
            [System.IO.File]::WriteAllBytes($Path, $Data)
            return
        } catch [System.IO.IOException] {
            if ($attempt -eq 8) { throw }
            Start-Sleep -Milliseconds (150 * $attempt)
        }
    }
}

Write-BytesWithRetry -Path $ExePath -Data $bytes

# Recompute PE OptionalHeader.CheckSum cleanly
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class PeChecksum {
    [DllImport("imagehlp.dll", CharSet = CharSet.Unicode)]
    public static extern uint MapFileAndCheckSumW(string Filename, out uint HeaderSum, out uint CheckSum);
}
"@
[uint32]$hdrSum = 0
[uint32]$newSum = 0
$rc = [PeChecksum]::MapFileAndCheckSumW($ExePath, [ref]$hdrSum, [ref]$newSum)
if ($rc -eq 0) {
    $bytes = [System.IO.File]::ReadAllBytes($ExePath)
    $csumOff = $peOff + 24 + 64
    $csBytes = [BitConverter]::GetBytes($newSum)
    [Array]::Copy($csBytes, 0, $bytes, $csumOff, 4)
    Write-BytesWithRetry -Path $ExePath -Data $bytes
}

# Verify written PE Subsystem header so a silent failure can never leave a console binary behind
$verifyBytes = [System.IO.File]::ReadAllBytes($ExePath)
$actualVal = [BitConverter]::ToUInt16($verifyBytes, $subsysOff)
if ($actualVal -ne $targetVal) {
    throw "PE Subsystem verification failed on ${ExePath}: expected $targetVal ($Subsystem), got $actualVal"
}

Write-Host "Set PE Subsystem=$Subsystem ($targetVal) on $ExePath" -ForegroundColor Green
