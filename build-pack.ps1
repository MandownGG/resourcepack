# Builds the Mandown legacy (1.7.10 / 1.8.9) resource pack.
# Mojang art is not committed: the totem and mace sprites come from a Java 1.21 client JAR.
# Usage: powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21\1.21.jar" [-OutDir build]
#   (also reads the 1.8.9 JAR for the vanilla glyph widths and the 1.21 sound from the launcher's assets folder)
#
# Mandown-pack.zip:
#   - Item texture: OptiFine / MCPatcher CIT only (Lunar and other OptiFine-compatible clients read the same rules).
#     Genuine totems (root NBT MandownCustomItem=TOTEM) show as the 1.21 totem; nothing else is retextured.
#     The mcpatcher/cit path is read by MCPatcher (1.7.10) and OptiFine (1.7.10-1.8.9, which also reads optifine/cit).
#   - Mace: textures/items/gold_axe.png = the 1.21 mace sprite, so every gold axe looks like a Mace with the pack loaded (plain textures path, no OptiFine).
#   - Rescue popup: private-use unicode page E0 (U+E000-U+E04F, no other pack has it), shipped as OptiFine's HD font
#     mcpatcher/font/unicode_page_e0.png: OptiFine drops mcpatcher textures on every resource reload, so the page never gets
#     stuck as the missing texture after the pack unloads (1.7/1.8 bug). A plain textures/font copy covers clients without OptiFine. Holds the 1.11+ totem animation (40 frames, rising and sinking variants)
#     plus spacers (any client). HCF sends one per tick as a title. No vanilla character changes.
#   - Rescue sound: the new sound event mandown.totem.use is the 1.21 totem sound. Vanilla sounds are untouched.
#   - Mace sounds: mandown.mace.smash / mandown.mace.smash_heavy = every variant of the 1.21 item.mace.smash_ground / smash_ground_heavy.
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
# Stock-client override: every gold axe shows the Mace sprite (1.7.10 / 1.8.9 read textures/items/gold_axe.png, no OptiFine needed).
$mace = Read-JarEntry $ClientJar 'assets/minecraft/textures/item/mace.png'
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

$guiItems = [ordered]@{
    back = 'wooden_door'
    previous = 'arrow'
    next = 'arrow'
    close = 'barrier'
    info = 'book'
    search = 'compass'
    edit_search = 'sign'
    clear_search = 'bucket'
    undo = 'slime_ball'
    favorite_on = 'nether_star'
    favorite_off = 'feather'
    all_recipes = 'bookshelf'
    favorites = 'nether_star'
    recent = 'clock'
    confirm = 'stained_hardened_clay'
    cancel = 'stained_hardened_clay'
    clear_list = 'lava_bucket'
    remove_one = 'shears'
    crafting_table = 'crafting_table'
    arrow_result = 'arrow'
    editor = 'anvil'
    save = 'stained_hardened_clay'
    delete = 'tnt'
    rename = 'name_tag'
    duplicate = 'paper'
    toggle_on = 'dye'
    toggle_off = 'dye'
    amount_plus = 'stained_glass_pane'
    amount_minus = 'stained_glass_pane'
    icon = 'item_frame'
    description = 'writable_book'
    category = 'chest'
    reorder = 'hopper'
    pick_item = 'ender_chest'
    reload = 'comparator'
    filler = 'stained_glass_pane'
    footer = 'stained_glass_pane'
}
$guiFiles = foreach ($key in $guiItems.Keys) {
    $name = "gui_$key"
    $rule = Text "type=item`nitems=minecraft:$($guiItems[$key])`ntexture=$name`nnbt.MandownGuiIcon=$key`nweight=20`n"
    , @("$cit/$name.properties", $rule)
    , @("$cit/$name.png", [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot "gui-icons/$name.png")))
}

# Popup animation: the 1.11+ totem animation (GameRenderer, 40 ticks), pre-rendered one frame per character on unicode page E0
# at 512x512 (32 px cells; 1.7/1.8 scale pages by texture size). Per tick t: f = t/40,
#   c = 10.25f^5 - 24.95f^4 + 25.5f^3 - 13.8f^2 + 4f, a = c*pi
#   size = 50 + 175 sin(a) (max 225 -> a full 32 px cell), spin = 900 * |sin(a)| degrees around Y (drawn as a coin flip:
#   width * |cos|, mirrored when the back faces), swoop = |sin(2a)| towards a random side.
# The sideways swoop is added by HCF with spacer characters; the small vertical swoop is baked in, frames U+E000-U+E027 rising
# and U+E028-U+E04F sinking. U+E0F1/3/5/7/F are empty spacers 2/3/4/5/9 font units wide.
# Keep in sync with TotemCustomItem (POP_*) in HCF.
$frameCount = 40
function Get-PopCurve([double]$f) { return 10.25 * [Math]::Pow($f, 5) - 24.95 * [Math]::Pow($f, 4) + 25.5 * [Math]::Pow($f, 3) - 13.8 * $f * $f + 4 * $f }
$sprite = [System.Drawing.Bitmap]::new([System.IO.MemoryStream]::new($totem))
$page = [System.Drawing.Bitmap]::new(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($page)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$glyphSizes = Read-JarEntry $LegacyJar 'assets/minecraft/font/glyph_sizes.bin'
for ($variant = 0; $variant -lt 2; $variant++) {
    $direction = if ($variant -eq 0) { -1 } else { 1 } # -1 = up on screen
    for ($t = 0; $t -lt $frameCount; $t++) {
        $a = (Get-PopCurve ($t / $frameCount)) * [Math]::PI
        $size = [int][Math]::Max(1.0, [Math]::Min(32.0, [Math]::Round(32.0 * (50 + 175 * [Math]::Sin($a)) / 225.0)))
        $spin = 900.0 * [Math]::Abs([Math]::Sin($a)) * [Math]::PI / 180.0
        $width = [int][Math]::Max(1.0, [Math]::Round($size * [Math]::Abs([Math]::Cos($spin))))
        # Modern moves up to height/4 (0.6x the largest totem) up or down; only the room left in the cell is available here.
        $room = (32 - $size) / 2.0
        $shift = [Math]::Min($room, 19.0 * [Math]::Abs([Math]::Sin(2 * $a)))
        $top = [int][Math]::Round($room + $direction * $shift)
        $index = $variant * $frameCount + $t
        $cellX = ($index % 16) * 32; $cellY = [int][Math]::Floor($index / 16) * 32
        $left = $cellX + [int][Math]::Floor((32 - $width) / 2)
        $y = $cellY + $top
        if ([Math]::Cos($spin) -ge 0) {
            $corners = @([System.Drawing.Point]::new($left, $y), [System.Drawing.Point]::new($left + $width, $y), [System.Drawing.Point]::new($left, $y + $size))
        } else { # back side: mirrored
            $corners = @([System.Drawing.Point]::new($left + $width, $y), [System.Drawing.Point]::new($left, $y), [System.Drawing.Point]::new($left + $width, $y + $size))
        }
        $g.DrawImage($sprite, [System.Drawing.Point[]]$corners)
        # Full cell width on every frame, so the sprite only moves where HCF's spacers put it.
        $glyphSizes[0xE000 + $index] = [byte]0x0F
    }
}
# Spacers (empty cells): low nibble k gives 1.8's renderer (k+1)/2+1 units and its width calculation the same whole number
# only for k = 1, 3, 5, 7 and 15, so only those are used.
foreach ($k in 1, 3, 5, 7, 15) { $glyphSizes[0xE0F0 + $k] = [byte]$k }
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
# Mace smash sounds: the variants of the 1.21 events item.mace.smash_ground / smash_ground_heavy, listed in the asset index's sounds.json.
# Plain-string variants only (the 1.21 entries carry no volume/pitch); anything else would need its attributes copied, so fail loudly.
$vanillaSounds = Get-Content -Raw (Join-Path $AssetsDir "objects\$($assetIndex.objects.'minecraft/sounds.json'.hash.Substring(0, 2))\$($assetIndex.objects.'minecraft/sounds.json'.hash)") | ConvertFrom-Json
$extraSounds = @() # @(path in pack, bytes)
$extraEvents = @()
foreach ($map in @(@('mandown.mace.smash', 'item.mace.smash_ground', 'mace_smash'), @('mandown.mace.smash_heavy', 'item.mace.smash_ground_heavy', 'mace_smash_heavy'))) {
    $variants = @($vanillaSounds.($map[1]).sounds)
    if ($variants.Count -eq 0) { throw "$($map[1]) not in the 1.21 sounds.json" }
    $names = @()
    for ($i = 0; $i -lt $variants.Count; $i++) {
        if ($variants[$i] -isnot [string]) { throw "$($map[1]) variant $i has attributes; copy them before adding" }
        $h = $assetIndex.objects."minecraft/sounds/$($variants[$i]).ogg".hash
        if (-not $h) { throw "$($variants[$i]).ogg not in the asset index" }
        $name = "mandown/$($map[2])$($i + 1)"
        $names += ('"' + $name + '"')
        $extraSounds += , @("assets/minecraft/sounds/$name.ogg", [System.IO.File]::ReadAllBytes((Join-Path $AssetsDir "objects\$($h.Substring(0, 2))\$h")))
    }
    $extraEvents += ",`n  `"$($map[0])`": {`n    `"category`": `"player`",`n    `"sounds`": [ $($names -join ', ') ]`n  }"
}
# Merged with vanilla sounds.json (no "replace"), so only the new events are added.
$soundsJson = Text "{`n  `"mandown.totem.use`": {`n    `"category`": `"player`",`n    `"sounds`": [ `"mandown/totem_use`" ]`n  }$($extraEvents -join '')`n}`n"

$OutDir = [System.IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force $OutDir | Out-Null

Write-Pack (Join-Path $OutDir 'Mandown-pack.zip') (@(
    @('pack.mcmeta', $mcmeta),
    @('pack.png', $icon),
    @("$cit/totem.properties", $totemRule),
    @("$cit/totem_name.properties", $nameRule),
    @("$cit/totem.png", $totem),
    @('assets/minecraft/textures/items/gold_axe.png', $mace),
    @('assets/minecraft/mcpatcher/font/unicode_page_e0.png', $fontPage),
    @('assets/minecraft/textures/font/unicode_page_e0.png', $fontPage),
    @('assets/minecraft/font/glyph_sizes.bin', $glyphSizes),
    @('assets/minecraft/sounds.json', $soundsJson),
    @('assets/minecraft/sounds/mandown/totem_use.ogg', $sound)
) + $extraSounds + $guiFiles)
