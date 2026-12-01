# Builds the Mandown legacy (1.7.10 / 1.8.9) resource pack.
# Mojang art is not committed: the totem sprite comes from a Java 1.21 client JAR.
# Usage: powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21\1.21.jar" [-OutDir build]
#
# Mandown-pack.zip: OptiFine / MCPatcher CIT only (Lunar and other OptiFine-compatible clients read the same rules).
#   Genuine totems (the server's "11" disc with root NBT MandownCustomItem=TOTEM) show as the 1.21 totem.
#   Clients without CIT, and every ordinary "11" disc, keep the default textures: nothing else in the game changes.
#   The mcpatcher/cit path is read by MCPatcher (1.7.10) and OptiFine (1.7.10-1.8.9, which also reads optifine/cit).
param(
    [Parameter(Mandatory = $true)][string]$ClientJar,
    [string]$OutDir
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
# Windows PowerShell 5.1 leaves $PSScriptRoot empty inside param(), so the default is set here.
if (-not $OutDir) { $OutDir = Join-Path $PSScriptRoot 'build' }

# Fixed timestamp so the same inputs give the same ZIP bytes (and SHA-1).
$stamp = [DateTimeOffset]::new(2026, 1, 1, 0, 0, 0, [TimeSpan]::Zero)

function Read-JarEntry([string]$jarPath, [string]$entryName) {
    $jar = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $jarPath))
    try {
        $entry = $jar.GetEntry($entryName)
        if ($null -eq $entry) { throw "$entryName not found in $jarPath" }
        $ms = New-Object System.IO.MemoryStream
        $s = $entry.Open(); $s.CopyTo($ms); $s.Close()
        return , $ms.ToArray()
    } finally { $jar.Dispose() }
}

# Properties files are read as Latin-1, so non-ASCII characters (the color section sign) are written as Java unicode escapes.
function Text([string]$s) {
    $escaped = [regex]::Replace($s.Replace("`r`n", "`n"), '[^\x00-\x7F]', { param($m) '\u{0:x4}' -f [int][char]$m.Value })
    return , [System.Text.Encoding]::ASCII.GetBytes($escaped)
}

function Write-Pack([string]$path, [object[]]$files) {
    if (Test-Path $path) { Remove-Item $path }
    $zip = [System.IO.Compression.ZipFile]::Open($path, 'Create')
    try {
        foreach ($f in $files) {
            $entry = $zip.CreateEntry($f[0], 'Optimal')
            $entry.LastWriteTime = $stamp
            $w = $entry.Open(); $w.Write($f[1], 0, $f[1].Length); $w.Close()
        }
    } finally { $zip.Dispose() }
    Write-Output ("{0}  SHA-1: {1}" -f (Split-Path $path -Leaf), (Get-FileHash -Algorithm SHA1 $path).Hash.ToLower())
}

$totem = Read-JarEntry $ClientJar 'assets/minecraft/textures/item/totem_of_undying.png'
$mcmeta = [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'pack.mcmeta'))
# Mandown dragon logo (Mandown_logos\4.png, cropped onto the logo set's dark background), shown in the pack list.
$icon = [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'pack.png'))

$cit = 'assets/minecraft/mcpatcher/cit/mandown'
# Every rule also requires the totem's lore line (players can't add lore without commands), so no other item is retextured.
# Keep in sync with customitems.yml TOTEM.LORE ('&7to survive one fatal hit.').
$lore = "nbt.display.Lore=ipattern:*to survive one fatal hit*`n"
# Genuine totems only: the server puts this root NBT tag on every issued totem. nether_star covers totems issued before the disc change.
$totemRule = Text "type=item`nitems=minecraft:record_11 minecraft:nether_star`ntexture=totem`nnbt.MandownCustomItem=TOTEM`n$($lore)weight=10`n"
# Fallback for CIT versions that only match display tags: the exact colored name. Anvils strip section signs,
# so players cannot forge it by renaming a disc. Keep in sync with customitems.yml TOTEM.DISPLAY_NAME ('&6&lTotem of Undying').
$nameRule = Text "type=item`nitems=minecraft:record_11 minecraft:nether_star`ntexture=totem`nnbt.display.Name=$([char]0xA7)6$([char]0xA7)lTotem of Undying`n$($lore)weight=10`n"

$OutDir = [System.IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force $OutDir | Out-Null

Write-Pack (Join-Path $OutDir 'Mandown-pack.zip') @(
    @('pack.mcmeta', $mcmeta),
    @('pack.png', $icon),
    @("$cit/totem.properties", $totemRule),
    @("$cit/totem_name.properties", $nameRule),
    @("$cit/totem.png", $totem)
)
