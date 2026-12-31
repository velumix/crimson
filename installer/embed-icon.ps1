<#
.SYNOPSIS
    Embeds a multi-resolution .ico file directly into a Windows PE executable (.exe)
    as RT_GROUP_ICON (ID 1) + RT_ICON frames using Win32 BeginUpdateResourceW / UpdateResourceW.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ExePath,
    [Parameter(Mandatory = $true)][string]$IcoPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ExePath = (Resolve-Path $ExePath).Path
$IcoPath = (Resolve-Path $IcoPath).Path

Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;

public static class PeIconEmbedder {
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr BeginUpdateResourceW(string pFileName, bool bDeleteExistingResources);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool UpdateResourceW(IntPtr hUpdate, IntPtr lpType, IntPtr lpName, ushort wLanguage, byte[] lpData, uint cbData);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool EndUpdateResourceW(IntPtr hUpdate, bool fDiscard);

    private static readonly IntPtr RT_ICON = new IntPtr(3);
    private static readonly IntPtr RT_GROUP_ICON = new IntPtr(14);

    public static void Embed(string exePath, string icoPath) {
        byte[] ico = File.ReadAllBytes(icoPath);
        if (ico.Length < 6) throw new InvalidDataException("ICO file too small.");
        ushort reserved = BitConverter.ToUInt16(ico, 0);
        ushort type = BitConverter.ToUInt16(ico, 2);
        ushort count = BitConverter.ToUInt16(ico, 4);
        if (reserved != 0 || type != 1 || count == 0) {
            throw new InvalidDataException("Invalid ICO header.");
        }

        IntPtr hUpdate = BeginUpdateResourceW(exePath, false);
        if (hUpdate == IntPtr.Zero) {
            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), "BeginUpdateResourceW failed.");
        }

        bool ok = false;
        try {
            using (MemoryStream grp = new MemoryStream())
            using (BinaryWriter bw = new BinaryWriter(grp)) {
                bw.Write((ushort)0);
                bw.Write((ushort)1);
                bw.Write(count);

                for (ushort i = 0; i < count; i++) {
                    int entryOff = 6 + i * 16;
                    byte w = ico[entryOff + 0];
                    byte h = ico[entryOff + 1];
                    byte colorCount = ico[entryOff + 2];
                    byte res = ico[entryOff + 3];
                    ushort planes = BitConverter.ToUInt16(ico, entryOff + 4);
                    ushort bitCount = BitConverter.ToUInt16(ico, entryOff + 6);
                    uint bytesInRes = BitConverter.ToUInt32(ico, entryOff + 8);
                    uint imgOffset = BitConverter.ToUInt32(ico, entryOff + 12);

                    byte[] frame = new byte[bytesInRes];
                    Buffer.BlockCopy(ico, (int)imgOffset, frame, 0, (int)bytesInRes);

                    ushort iconId = (ushort)(i + 1);
                    if (!UpdateResourceW(hUpdate, RT_ICON, new IntPtr(iconId), 0, frame, bytesInRes)) {
                        throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), "UpdateResourceW(RT_ICON) failed.");
                    }

                    bw.Write(w);
                    bw.Write(h);
                    bw.Write(colorCount);
                    bw.Write(res);
                    bw.Write(planes);
                    bw.Write(bitCount);
                    bw.Write(bytesInRes);
                    bw.Write(iconId);
                }

                byte[] grpBytes = grp.ToArray();
                if (!UpdateResourceW(hUpdate, RT_GROUP_ICON, new IntPtr(1), 0, grpBytes, (uint)grpBytes.Length)) {
                    throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), "UpdateResourceW(RT_GROUP_ICON) failed.");
                }
            }
            ok = true;
        } finally {
            if (!EndUpdateResourceW(hUpdate, !ok)) {
                if (ok) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), "EndUpdateResourceW failed.");
            }
        }
    }
}
"@

[PeIconEmbedder]::Embed($ExePath, $IcoPath)
Write-Host "Embedded icon $IcoPath into $ExePath" -ForegroundColor Green
