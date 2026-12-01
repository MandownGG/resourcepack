# Builds the Mandown legacy (1.7.10 / 1.8.9) resource pack.
# Mojang art is not committed: the totem sprite comes from a Java 1.21 client JAR.
# Usage: powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21\1.21.jar" [-OutDir build]
#   (also reads the 1.8.9 JAR for the vanilla glyph widths and the 1.21 sound from the launcher's assets folder)
#
# Mandown-pack.zip:
#   - Item texture: OptiFine / MCPatcher CIT only (Lunar and other OptiFine-compatible clients read the same rules).
#     Genuine totems (root NBT MandownCustomItem=TOTEM) show as the 1.21 totem; nothing else is retextured.
#     The mcpatcher/cit path is read by MCPatcher (1.7.10) and OptiFine (1.7.10-1.8.9, which also reads optifine/cit).
#   - Rescue popup: private-use characters U+E000-U+E003 become the totem at 4 growing sizes (any client). HCF sends them
#     one per tick as a title, so the totem pops up mid-screen like 1.11+. No vanilla character changes.
#   - Rescue sound: the new sound event mandown.totem.use is the 1.21 totem sound. Vanilla sounds are untouched.
param(
    [Parameter(Mandatory = $true)][string]$ClientJar,
    [string]$LegacyJar,
    [string]$AssetsDir,
    [string]$OutDir
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem, System.Drawing
# Windows PowerShell 5.1 leaves $PSScriptRoot empty inside param(), so the defaults are set here.
if (-not $OutDir) { $OutDir = Join-Path $PSScriptRoot 'build' }
if (-not $LegacyJar) { $LegacyJar = Join-Path $env:APPDATA '.minecraft\versions\1.8.9\1.8.9.jar' }
# versions\<id>\<id>.jar -> the launcher's assets folder two levels up
if (-not $AssetsDir) { $AssetsDir = Join-Path (Split-Path (Split-Path (Split-Path (Resolve-Path $ClientJar)))) 'assets' }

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

# Popup glyphs: unicode page E0 at 512x512 (32 px cells; 1.7/1.8 scale pages by texture size). Frame sizes keep whole pixels.
# Keep in sync with TotemCustomItem.POP_FIRST_GLYPH / POP_FRAME_COUNT in HCF.
$frameSizes = @(8, 16, 24, 32)
$sprite = [System.Drawing.Bitmap]::new([System.IO.MemoryStream]::new($totem))
$page = [System.Drawing.Bitmap]::new(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($page)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$glyphSizes = Read-JarEntry $LegacyJar 'assets/minecraft/font/glyph_sizes.bin'
for ($i = 0; $i -lt $frameSizes.Count; $i++) {
    $size = $frameSizes[$i]
    $offset = (32 - $size) / 2
    $g.DrawImage($sprite, [System.Drawing.Rectangle]::new($i * 32 + $offset, $offset, $size, $size))
    # Width byte: high nibble = first column, low nibble = last column, in 1/16ths of the cell.
    $first = [int][Math]::Floor($offset / 2); $last = [int][Math]::Ceiling(($offset + $size) / 2) - 1
    $glyphSizes[0xE000 + $i] = [byte](($first -shl 4) -bor $last)
}
$g.Dispose(); $sprite.Dispose()
$pageStream = [System.IO.MemoryStream]::new()
$page.Save($pageStream, [System.Drawing.Imaging.ImageFormat]::Png); $page.Dispose()
$fontPage = $pageStream.ToArray()

# Modern totem sound: found through the 1.21 asset index (sounds are not in the client JAR).
$versionJson = Get-Content -Raw ([System.IO.Path]::ChangeExtension((Resolve-Path $ClientJar), '.json')) | ConvertFrom-Json
$assetIndex = Get-Content -Raw (Join-Path $AssetsDir "indexes\$($versionJson.assetIndex.id).json") | ConvertFrom-Json
$soundHash = $assetIndex.objects.'minecraft/sounds/item/totem/use_totem.ogg'.hash
if (-not $soundHash) { throw 'use_totem.ogg not in the asset index; launch 1.21 once so the launcher downloads it' }
$sound = [System.IO.File]::ReadAllBytes((Join-Path $AssetsDir "objects\$($soundHash.Substring(0, 2))\$soundHash"))
# Merged with vanilla sounds.json (no "replace"), so only the new event is added.
$soundsJson = Text "{`n  `"mandown.totem.use`": {`n    `"category`": `"player`",`n    `"sounds`": [ `"mandown/totem_use`" ]`n  }`n}`n"

$OutDir = [System.IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force $OutDir | Out-Null

Write-Pack (Join-Path $OutDir 'Mandown-pack.zip') @(
    @('pack.mcmeta', $mcmeta),
    @('pack.png', $icon),
    @("$cit/totem.properties", $totemRule),
    @("$cit/totem_name.properties", $nameRule),
    @("$cit/totem.png", $totem),
    @('assets/minecraft/textures/font/unicode_page_e0.png', $fontPage),
    @('assets/minecraft/font/glyph_sizes.bin', $glyphSizes),
    @('assets/minecraft/sounds.json', $soundsJson),
    @('assets/minecraft/sounds/mandown/totem_use.ogg', $sound)
)
