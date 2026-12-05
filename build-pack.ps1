# Builds the Mandown legacy (1.7.10 / 1.8.9) resource pack.
# Mojang art is read from a Java 1.21 client JAR.
# Usage: powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21.1\1.21.1.jar" [-OutDir build]
#   (also reads the 1.8.9 JAR for the vanilla glyph widths and the 1.21 sound from the launcher's assets folder)
#
# Mandown-pack.zip:
#   - Totem texture: OptiFine / MCPatcher CIT for genuine totems (root NBT MandownCustomItem=TOTEM), plus a vanilla
#     textures/items/record_11.png fallback so clients without OptiFine also see the totem (HCF keeps plain "11" discs out of the game).
#     The mcpatcher/cit path is read by MCPatcher (1.7.10) and OptiFine (1.7.10-1.8.9, which also reads optifine/cit).
#   - Mace: CIT shows the 1.21 mace sprite on golden axes tagged MandownCustomItem=MACE (or named exactly the Mace's name); plain gold axes stay vanilla.
#   - Giltwood Bard Staff: CIT models on golden hoes tagged MandownCustomItem=BARD_STAFF, one per MandownStaffGem (files in bard-staff\, made by tools/build_giltwood.py).
#   - Rescue popup: private-use unicode page E0 (U+E000-U+E04F, no other pack has it), shipped as OptiFine's HD font
#     mcpatcher/font/unicode_page_e0.png: OptiFine drops mcpatcher textures on every resource reload, so the page never gets
#     stuck as the missing texture after the pack unloads (1.7/1.8 bug). A plain textures/font copy covers clients without OptiFine. Holds the 1.11+ totem animation (40 frames, rising and sinking variants)
#     plus spacers (any client). HCF sends one per tick as a title. No vanilla character changes.
#   - Rescue sound: the new sound event mandown.totem.use is the 1.21 totem sound. Vanilla sounds are untouched.
#   - Mace sounds: mandown.mace.smash / mandown.mace.smash_heavy = every variant of the 1.21 item.mace.smash_ground / smash_ground_heavy, +8 dB with a limiter.
param(
    [Parameter(Mandatory = $true)][string]$ClientJar,
    [string]$LegacyJar,
    [string]$AssetsDir,
    [string]$OutDir,
    [string]$Ffmpeg = 'ffmpeg',
    [string]$AssetIndexId # asset index id (e.g. 17 for 1.21.1); only needed when the launcher's <version>.json is missing
)
$ErrorActionPreference = 'Stop'
$ffmpegCommand = Get-Command $Ffmpeg -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $ffmpegCommand) { throw "FFmpeg executable '$Ffmpeg' not found. Install ffmpeg on PATH or pass -Ffmpeg with its executable path." }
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

function Get-PngBytes([System.Drawing.Bitmap]$bitmap) {
    $stream = [System.IO.MemoryStream]::new()
    try {
        $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
        return , $stream.ToArray()
    } finally { $stream.Dispose() }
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
$mace = Read-JarEntry $ClientJar 'assets/minecraft/textures/item/mace.png'
$mcmeta = [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'pack.mcmeta'))
# Mandown dragon logo (Mandown_logos\4.png, cropped onto the logo set's dark background), shown in the pack list.
$icon = [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'pack.png'))

$cit = 'assets/minecraft/mcpatcher/cit/mandown'
# Legacy grindstones crafted before vHCF 1.6.1 are cobblestone walls; OptiFine still gives them the icon.
$grindstoneRule = Text "type=item`nitems=minecraft:cobblestone_wall`nnbt.MandownCustomItem=GRINDSTONE`ntexture=diamond_grindstone`nweight=10`n"
$grindstoneIcon = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'diamond-grindstone.png'))
# Placed station: the unobtainable petrified oak bottom slab (step:2). A slab is see-through to the 1.8 client,
# so the floor and neighbours under the open model still render (a full block would cull them into holes).
$grindstoneBlockStatesPath = 'assets/minecraft/blockstates/wood_old_slab.json'
$grindstoneStates = [Text.Encoding]::UTF8.GetString((Read-JarEntry $LegacyJar $grindstoneBlockStatesPath)) | ConvertFrom-Json
$grindstoneStates.variants.'half=bottom'.model = 'mandown/diamond_grindstone'
$grindstoneModelPath = 'assets/minecraft/models/block/mandown/diamond_grindstone.json'
$grindstoneModel = [Text.Encoding]::UTF8.GetString((Read-JarEntry $ClientJar 'assets/minecraft/models/block/grindstone.json')) | ConvertFrom-Json
# 1.8.9 has no block/block model; a missing parent fails the whole model (the purple and black cube).
$grindstoneModel.PSObject.Properties.Remove('parent')
$grindstoneModel.textures.pivot = 'blocks/mandown/grindstone_pivot'
$grindstoneModel.textures.round = 'blocks/mandown/grindstone_round'
$grindstoneModel.textures.side = 'blocks/mandown/grindstone_side'
# Direct path: 1.8.9 resolves a '#' particle that points into its own model's textures to missingno.
$grindstoneModel.textures.particle = 'blocks/mandown/grindstone_side'
$grindstoneModel.textures.leg = 'blocks/mandown/grindstone_leg'
$grindstoneTextures = 'assets/minecraft/textures/blocks/mandown'
$grindstoneFiles = @(
    @($grindstoneBlockStatesPath, (Text (ConvertTo-Json -Depth 12 $grindstoneStates))),
    @($grindstoneModelPath, (Text (ConvertTo-Json -Depth 12 $grindstoneModel))),
    # Held item: monster_egg:1 (cobblestone silverfish block) shows the 3D grindstone, like 1.21. No CIT needed.
    @('assets/minecraft/models/item/cobblestone_monster_egg.json', (Text '{"parent":"block/mandown/diamond_grindstone","display":{"thirdperson":{"rotation":[10,-45,170],"translation":[0,1.5,-2.75],"scale":[0.375,0.375,0.375]}}}')),
    @("$grindstoneTextures/grindstone_pivot.png", (Read-JarEntry $ClientJar 'assets/minecraft/textures/block/grindstone_pivot.png')),
    @("$grindstoneTextures/grindstone_leg.png", (Read-JarEntry $ClientJar 'assets/minecraft/textures/block/dark_oak_log.png')),
    @("$cit/diamond_grindstone.properties", $grindstoneRule),
    @("$cit/diamond_grindstone.png", $grindstoneIcon)
)
# Match the seven stone shades in both wheel sheets to pixels from the 1.8.9 diamond block.
$diamondStream = [IO.MemoryStream]::new((Read-JarEntry $LegacyJar 'assets/minecraft/textures/blocks/diamond_block.png'))
$diamond = [Drawing.Bitmap]::new($diamondStream)
try {
    $wheelColors = @{
        104 = $diamond.GetPixel(0, 0); 116 = $diamond.GetPixel(15, 6); 127 = $diamond.GetPixel(13, 13)
        143 = $diamond.GetPixel(11, 13); 154 = $diamond.GetPixel(13, 2); 167 = $diamond.GetPixel(4, 2)
        180 = $diamond.GetPixel(2, 10)
    }
} finally { $diamond.Dispose(); $diamondStream.Dispose() }
foreach ($part in 'round', 'side') {
    $sheet = [IO.MemoryStream]::new((Read-JarEntry $ClientJar "assets/minecraft/textures/block/grindstone_$part.png"))
    $source = [Drawing.Bitmap]::new($sheet)
    $wheel = [Drawing.Bitmap]::new($source.Width, $source.Height)
    try {
        for ($y = 0; $y -lt $source.Height; $y++) {
            for ($x = 0; $x -lt $source.Width; $x++) {
                $pixel = $source.GetPixel($x, $y)
                if ($pixel.A -eq 0) { continue }
                if (-not $wheelColors.ContainsKey([int]$pixel.R)) { throw "Unexpected grindstone $part shade: $pixel" }
                $wheel.SetPixel($x, $y, $wheelColors[[int]$pixel.R])
            }
        }
        $grindstoneFiles += , @("$grindstoneTextures/grindstone_$part.png", (Get-PngBytes $wheel))
    } finally { $wheel.Dispose(); $source.Dispose(); $sheet.Dispose() }
}

$windItem = Read-JarEntry $ClientJar 'assets/minecraft/textures/item/wind_charge.png'
$windRule = Text "type=item`nitems=minecraft:snowball`nnbt.MandownCustomItem=WIND_CHARGE`ntexture=wind_charge`nweight=10`n"
$breezeRod = Read-JarEntry $ClientJar 'assets/minecraft/textures/item/breeze_rod.png'
$breezeRodRule = Text "type=item`nitems=minecraft:blaze_rod`nnbt.MandownCustomItem=BREEZE_ROD`ntexture=breeze_rod`nweight=10`n"
# M5 builds a single layer for spawn egg CIT. MCPatcher can use the individual icon overrides.
$breezeEggRule = Text @'
type=item
items=minecraft:spawn_egg
damage=0
nbt.MandownCustomItem=BREEZE_SPAWN_EGG
texture=breeze_spawn_egg
texture.spawn_egg=breeze_spawn_egg_base
texture.spawn_egg_overlay=breeze_spawn_egg_overlay
weight=10
'@
$eggComposite = [System.Drawing.Bitmap]::new(16, 16)
$eggGraphics = [System.Drawing.Graphics]::FromImage($eggComposite)
try {
    $breezeEggLayers = foreach ($layer in @(
        @('spawn_egg', 'base', 11506911),
        @('spawn_egg_overlay', 'overlay', 9529055)
    )) {
        $source = Read-JarEntry $ClientJar "assets/minecraft/textures/item/$($layer[0]).png"
        $sourceStream = [System.IO.MemoryStream]::new($source)
        $sprite = [System.Drawing.Bitmap]::new($sourceStream)
        $tinted = [System.Drawing.Bitmap]::new(16, 16)
        try {
            if ($sprite.Width -ne 16 -or $sprite.Height -ne 16) {
                throw "$($layer[0]).png must be 16x16 to match the legacy egg icon"
            }
            $color = [System.Drawing.Color]::FromArgb($layer[2])
            for ($y = 0; $y -lt 16; $y++) {
                for ($x = 0; $x -lt 16; $x++) {
                    $pixel = $sprite.GetPixel($x, $y)
                    $tinted.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($pixel.A,
                        [Math]::Floor($pixel.R * $color.R / 255),
                        [Math]::Floor($pixel.G * $color.G / 255),
                        [Math]::Floor($pixel.B * $color.B / 255)))
                }
            }
            $eggGraphics.DrawImageUnscaled($tinted, 0, 0)
            , @("$cit/breeze_spawn_egg_$($layer[1]).png", (Get-PngBytes $tinted))
        } finally { $tinted.Dispose(); $sprite.Dispose(); $sourceStream.Dispose() }
    }
    $breezeEgg = Get-PngBytes $eggComposite
} finally { $eggGraphics.Dispose(); $eggComposite.Dispose() }

$randomEntity = 'assets/minecraft/optifine/random/entity'
$breezeSkinRule = Text "skins.1=2`nname.1=$([char]0xA7)r$([char]0xE7B0)`nskins.2=2`nname.2=$([char]0xA7)b$([char]0xA7)lBreeze`nskins.3=2`nname.3=pattern:$([char]0xA7)r$([char]0xE7B0)*`n" # rule 3: stacked Breezes (hidden glyph + count)
$breezeSkinSource = Read-JarEntry $ClientJar 'assets/minecraft/textures/entity/breeze/breeze.png'
$breezeSkinStream = [System.IO.MemoryStream]::new($breezeSkinSource)
$breezeSprite = [System.Drawing.Bitmap]::new($breezeSkinStream)
$blazeSkin = [System.Drawing.Bitmap]::new(64, 32)
try {
    if ($breezeSprite.Width -ne 32 -or $breezeSprite.Height -ne 32) {
        throw 'Breeze entity texture must be 32x32 to match the model UVs'
    }
    # BreezeModel (fut, 1.21.1) and ModelBlaze (baw, 1.8.9) share the same box UV layout.
    # Copy strips as (source V, destination V, width, height), with U=0 for both.
    foreach ($rect in @(@(0, 0, 32, 16), @(17, 16, 8, 10))) {
        for ($y = 0; $y -lt $rect[3]; $y++) {
            for ($x = 0; $x -lt $rect[2]; $x++) {
                $blazeSkin.SetPixel($x, ($rect[1] + $y), $breezeSprite.GetPixel($x, ($rect[0] + $y)))
            }
        }
    }
    $breezeSkin = Get-PngBytes $blazeSkin
} finally { $blazeSkin.Dispose(); $breezeSprite.Dispose(); $breezeSkinStream.Dispose() }

# Warden sonic boom: monster_egg:3 on the head of an invisible, full-size marker armor stand (server side).
# One flat 48 x 48 pixel plane (3 blocks, like the 1.21 SonicBoomParticle at quadSize 1.5) in the head's X/Y plane,
# centred on the head-pose pivot 1.5078125 blocks above the stand's feet, so the head pose turns it in place.
$sonicBoomPath = 'blocks/mandown/sonic_boom'
$sonicBoomFrames = 16
$sonicBoomStrip = $null
try {
    for ($frame = 0; $frame -lt $sonicBoomFrames; $frame++) {
        $stream = [System.IO.MemoryStream]::new((Read-JarEntry $ClientJar "assets/minecraft/textures/particle/sonic_boom_$frame.png"))
        try {
            $sprite = [System.Drawing.Bitmap]::new($stream)
            try {
                if (-not $sonicBoomStrip) {
                    $sonicBoomSize = $sprite.Width
                    $sonicBoomStrip = [System.Drawing.Bitmap]::new($sonicBoomSize, ($sonicBoomSize * $sonicBoomFrames))
                }
                if ($sprite.Width -ne $sonicBoomSize -or $sprite.Height -ne $sonicBoomSize) { throw "sonic_boom_$frame.png must be $sonicBoomSize pixels square" }
                # SetPixel keeps the source RGBA (drawing would premultiply and blend).
                for ($y = 0; $y -lt $sonicBoomSize; $y++) {
                    for ($x = 0; $x -lt $sonicBoomSize; $x++) {
                        $sonicBoomStrip.SetPixel($x, ($frame * $sonicBoomSize + $y), $sprite.GetPixel($x, $y))
                    }
                }
            } finally { $sprite.Dispose() }
        } finally { $stream.Dispose() }
    }
    $sonicBoomTexture = Get-PngBytes $sonicBoomStrip
} finally { if ($sonicBoomStrip) { $sonicBoomStrip.Dispose() } }
$sonicBoomFace = [ordered]@{ uv = @(0, 0, 16, 16); texture = '#boom' }
$sonicBoomModel = Text (ConvertTo-Json -Depth 9 -Compress -InputObject ([ordered]@{
    ambientocclusion = $false
    textures = [ordered]@{ particle = $sonicBoomPath; boom = $sonicBoomPath }
    elements = @(, [ordered]@{
        from = @(-16, -16, 8); to = @(32, 32, 8); shade = $false
        faces = [ordered]@{ north = $sonicBoomFace; south = $sonicBoomFace }
    })
    display = [ordered]@{
        # Height above the stand's feet of model Y m: 1.7578125 + (1.25/16) * (translation + scale * 0.5 * (m - 8)).
        # RenderItem halves the model, so 48 pixels at scale 1.6 are 3 blocks (measured in game). See README.
        head = [ordered]@{ translation = @(0, -3.2, 0); scale = @(1.6, 1.6, 1.6) }
        gui = [ordered]@{ scale = @(0.33, 0.33, 0.33) }
        thirdperson = [ordered]@{ rotation = @(10, -45, 170); translation = @(0, -1, -3); scale = @(0.1, 0.1, 0.1) }
        firstperson = [ordered]@{ rotation = @(0, -45, 0); translation = @(0, 4, 0); scale = @(0.15, 0.15, 0.15) }
    }
}))

# OptiFine Custom Entity Models (1.8.9 HD U M5): WardenModel (fxw, 1.21.1) attached to the six ModelIronGolem parts.
# M5 cannot pick a model by entity name, so this applies to every iron golem.
# Each custom part hangs off the golem part it replaces, so the golem's own walk, look and attack-raise animations drive it.
# The animations move the golem pivots to the Warden's. Zero-depth planes use one face (the 1.8 renderer does not cull).
# Golem left_leg/right_leg are the negative-X/positive-X legs, i.e. the Warden's right/left legs.
# No is_sneaking arm pose: since v18 it turned the whole Warden into the missing texture on Lunar 1.8.
$wardenTexturePath = 'textures/entity/mandown/warden'
$wardenTendril = 'if(hurt_time > 0, 0.314 * cos(age * 2.25), 0.08 * sin(age * 0.12))'
$wardenModel = Text (ConvertTo-Json -Depth 9 -Compress -InputObject ([ordered]@{
    texture = "$wardenTexturePath.png"; textureSize = @(128, 128); shadowSize = 0.9
    models = @(
        [ordered]@{
            part = 'head'; id = 'warden_head'; attach = $false
            boxes = @(, [ordered]@{ textureOffset = @(0, 32); coordinates = @(-8, -16, -5, 16, 16, 10) })
            submodels = @(
                [ordered]@{ id = 'right_tendril'; translate = @(-8, -12, 0); boxes = @(, [ordered]@{ uvNorth = @(52, 32, 68, 48); coordinates = @(-16, -13, 0, 16, 16, 0) }) },
                [ordered]@{ id = 'left_tendril'; translate = @(8, -12, 0); boxes = @(, [ordered]@{ uvNorth = @(58, 0, 74, 16); coordinates = @(0, -13, 0, 16, 16, 0) }) }
            )
            animations = @(, [ordered]@{
                'head.ty' = '-10'; 'head.tz' = '0'
                'this.rx' = '0.06 * sin(age * 0.1)'; 'this.rz' = '0.06 * cos(age * 0.1)'
                'right_tendril.rx' = "0 - $wardenTendril"; 'left_tendril.rx' = $wardenTendril
            })
        },
        [ordered]@{
            part = 'body'; id = 'warden_body'; attach = $false
            boxes = @(, [ordered]@{ textureOffset = @(0, 0); coordinates = @(-9, -13, -4, 18, 21, 11) })
            submodels = @(
                [ordered]@{ id = 'right_ribcage'; translate = @(-7, -2, -4); boxes = @(, [ordered]@{ uvNorth = @(90, 11, 99, 32); coordinates = @(-2, -11, -0.1, 9, 21, 0) }) },
                [ordered]@{ id = 'left_ribcage'; translate = @(7, -2, -4); boxes = @(, [ordered]@{ uvNorth = @(99, 11, 90, 32); coordinates = @(-7, -11, -0.1, 9, 21, 0) }) }
            )
            animations = @(, [ordered]@{ 'body.ty' = '3' })
        },
        [ordered]@{
            part = 'right_arm'; id = 'warden_right_arm'; attach = $false
            boxes = @(, [ordered]@{ textureOffset = @(44, 50); coordinates = @(-4, 0, -4, 8, 28, 8) })
            animations = @(, [ordered]@{
                'right_arm.tx' = '-13'; 'right_arm.ty' = '-10'; 'right_arm.tz' = '1'
            })
        },
        [ordered]@{
            part = 'left_arm'; id = 'warden_left_arm'; attach = $false
            boxes = @(, [ordered]@{ textureOffset = @(0, 58); coordinates = @(-4, 0, -4, 8, 28, 8) })
            animations = @(, [ordered]@{
                'left_arm.tx' = '13'; 'left_arm.ty' = '-10'; 'left_arm.tz' = '1'
            })
        },
        [ordered]@{
            part = 'left_leg'; id = 'warden_right_leg'; attach = $false
            boxes = @(, [ordered]@{ textureOffset = @(76, 48); coordinates = @(-3.1, 0, -3, 6, 13, 6) })
            animations = @(, [ordered]@{ 'left_leg.tx' = '-5.9' })
        },
        [ordered]@{
            part = 'right_leg'; id = 'warden_left_leg'; attach = $false
            boxes = @(, [ordered]@{ textureOffset = @(76, 76); coordinates = @(-2.9, 0, -3, 6, 13, 6) })
            animations = @(, [ordered]@{ 'right_leg.tx' = '5.9' })
        }
    )
}))

# ModelBox UV rectangles in right, front, left, back, top, bottom order.
function Get-WardenBoxFaces($box) {
    $u, $v, $w, $h, $d = $box
    $sideV = $v + $d
    @(($u), $sideV, $d, $h),
    @(($u + $d), $sideV, $w, $h),
    @(($u + $d + $w), $sideV, $d, $h),
    @(($u + 2 * $d + $w), $sideV, $w, $h),
    @(($u + $d), $v, $w, $d),
    @(($u + $d + $w), $v, $w, $d)
}

$wardenSheet = [System.Drawing.Bitmap]::new(128, 128)
$golemSheet = [System.Drawing.Bitmap]::new(128, 128)
$wardenGlowSheet = [System.Drawing.Bitmap]::new(128, 128)
$wardenGlowGraphics = [System.Drawing.Graphics]::FromImage($wardenGlowSheet)
try {
    $wardenGraphics = [System.Drawing.Graphics]::FromImage($wardenSheet)
    try {
        foreach ($layer in 'warden', 'warden_bioluminescent_layer', 'warden_heart') {
            $stream = [System.IO.MemoryStream]::new((Read-JarEntry $ClientJar "assets/minecraft/textures/entity/warden/$layer.png"))
            try {
                $sprite = [System.Drawing.Bitmap]::new($stream)
                try {
                    if ($sprite.Width -ne 128 -or $sprite.Height -ne 128) { throw "$layer.png must be 128x128 to match the model UVs" }
                    $wardenGraphics.DrawImageUnscaled($sprite, 0, 0)
                    if ($layer -ne 'warden') { $wardenGlowGraphics.DrawImageUnscaled($sprite, 0, 0) }
                } finally { $sprite.Dispose() }
            } finally { $stream.Dispose() }
        }

        $wardenTexture = Get-PngBytes $wardenSheet
        # OptiFine emissive overlay (warden_e.png): only the two layers 1.21 renders emissive.
        $wardenGlowTexture = Get-PngBytes $wardenGlowSheet

        # Golem sheet only: flatten both rib planes onto the body front. The left plane shares the right plane's UVs, mirrored.
        $rib = $wardenSheet.Clone([System.Drawing.Rectangle]::new(90, 11, 9, 21), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $wardenGraphics.DrawImageUnscaled($rib, 11, 11)
            $rib.RotateFlip([System.Drawing.RotateFlipType]::RotateNoneFlipX)
            $wardenGraphics.DrawImageUnscaled($rib, 20, 11)
        } finally { $rib.Dispose() }
    } finally { $wardenGraphics.Dispose() }

    # WardenModel (fxw, 1.21.1) to ModelIronGolem (bch, 1.8.9). Box values are U, V, width, height, depth.
    foreach ($map in @(
        @(@(0, 32, 16, 16, 10), @(0, 0, 8, 10, 8)),                # head
        @(@(0, 0, 18, 21, 11), @(0, 40, 18, 12, 11), 0, 17),       # upper body
        @(@(0, 0, 18, 21, 11), @(0, 70, 9, 5, 6), 17, 4),          # waist
        @(@(44, 50, 8, 28, 8), @(60, 21, 4, 30, 6)),               # right arm
        @(@(0, 58, 8, 28, 8), @(60, 58, 4, 30, 6)),                # left arm
        @(@(76, 48, 6, 13, 6), @(37, 0, 6, 16, 5)),                # negative X leg
        @(@(76, 76, 6, 13, 6), @(60, 0, 6, 16, 5), 0, 0, $true)    # positive X leg, mirrored
    )) {
        $from, $to, $sideStart, $sideRows, $mirror = $map
        $sourceFaces = Get-WardenBoxFaces $from
        $targetFaces = Get-WardenBoxFaces $to
        for ($face = 0; $face -lt 6; $face++) {
            $sourceFace = $face
            if ($mirror -and ($face -eq 0 -or $face -eq 2)) { $sourceFace = 2 - $face }
            $sx, $sy, $sw, $sh = $sourceFaces[$sourceFace]
            $dx, $dy, $dw, $dh = $targetFaces[$face]
            if ($sideRows -and $face -lt 4) { $sy += $sideStart; $sh = $sideRows }
            for ($y = 0; $y -lt $dh; $y++) {
                $py = $sy + [int][Math]::Floor(($y + 0.5) * $sh / $dh)
                for ($x = 0; $x -lt $dw; $x++) {
                    $px = [int][Math]::Floor(($x + 0.5) * $sw / $dw)
                    if ($mirror) { $px = $sw - 1 - $px }
                    $golemSheet.SetPixel(($dx + $x), ($dy + $y), $wardenSheet.GetPixel(($sx + $px), $py))
                }
            }
        }
    }

    # The legacy nose protrudes over the lower centre of the face. Match its surrounding colour.
    $noseColor = $golemSheet.GetPixel(11, 16)
    foreach ($rect in (Get-WardenBoxFaces @(24, 0, 2, 4, 2))) {
        $dx, $dy, $dw, $dh = $rect
        for ($y = $dy; $y -lt ($dy + $dh); $y++) {
            for ($x = $dx; $x -lt ($dx + $dw); $x++) { $golemSheet.SetPixel($x, $y, $noseColor) }
        }
    }
    $wardenSkin = Get-PngBytes $golemSheet
} finally { $wardenGlowGraphics.Dispose(); $wardenGlowSheet.Dispose(); $golemSheet.Dispose(); $wardenSheet.Dispose() }

$breezeWindPath = 'blocks/mandown/breeze_wind'
$breezeWindSource = Read-JarEntry $ClientJar 'assets/minecraft/textures/entity/breeze/breeze_wind.png'
$windStream = [System.IO.MemoryStream]::new($breezeWindSource)
$windSprite = [System.Drawing.Bitmap]::new($windStream)
try {
    $windSize = 128
    if ($windSprite.Width -ne $windSize -or $windSprite.Height -ne $windSize) {
        throw 'Breeze wind texture must be 128x128 to match the model UVs'
    }
    $windFrameCount = 50
    $windStrip = [System.Drawing.Bitmap]::new($windSize, ($windSize * $windFrameCount))
    try {
        # Positive U sampling moves the image to the left. Round to whole texels to keep the original RGBA.
        for ($frame = 0; $frame -lt $windFrameCount; $frame++) {
            $shift = [int][Math]::Round($frame * $windSize / $windFrameCount)
            for ($y = 0; $y -lt $windSize; $y++) {
                for ($x = 0; $x -lt $windSize; $x++) {
                    $windStrip.SetPixel($x, ($frame * $windSize + $y), $windSprite.GetPixel((($x + $shift) % $windSize), $y))
                }
            }
        }
        $breezeWindTexture = Get-PngBytes $windStrip
    } finally { $windStrip.Dispose() }
} finally { $windSprite.Dispose(); $windStream.Dispose() }
$breezeWindAnimation = Text '{"animation":{"frametime":1,"interpolate":false}}'

# BreezeModel (fut): width/depth, height, cumulative Y pivot, texture U, texture V.
# shortcut: fixed rest pose, use an entity renderer if individual parts need to move.
$breezeWindElements = foreach ($box in @(
    @(5, 7, 24, 1, 83),
    @(12, 6, 17, 74, 28),
    @(8, 6, 17, 78, 32),
    @(5, 6, 17, 49, 71),
    @(18, 8, 11, 0, 0),
    @(12, 8, 11, 6, 6),
    @(5, 8, 11, 105, 57)
)) {
    $width, $height, $pivotY, $u0, $v0 = $box
    $radius = $width / 2
    $baseY = 11.5 - $pivotY
    $u1 = $u0 + $width
    $u2 = $u1 + $width
    $u3 = $u2 + $width
    $u4 = $u3 + $width
    $v1 = $v0 + $width
    $v2 = $v1 + $height
    # Entity-to-item coordinates flip Y and Z, exchanging up/down and north/south.
    $boxUvs = [ordered]@{
        west  = @($u0, $v1, $u1, $v2)
        south = @($u1, $v1, $u2, $v2)
        east  = @($u2, $v1, $u3, $v2)
        north = @($u3, $v1, $u4, $v2)
        up    = @($u1, $v0, $u2, $v1)
        down  = @($u2, $v1, $u3, $v0)
    }
    $faces = [ordered]@{}
    foreach ($face in $boxUvs.Keys) {
        $faces[$face] = [ordered]@{ uv = @($boxUvs[$face] | ForEach-Object { $_ * 16 / $windSize }); texture = '#wind' }
    }
    [ordered]@{
        from = @((8 - $radius), $baseY, (8 - $radius))
        to = @((8 + $radius), ($baseY + $height), (8 + $radius))
        shade = $false
        faces = $faces
    }
}
$breezeWindModel = Text (ConvertTo-Json -Depth 9 -Compress -InputObject ([ordered]@{
    ambientocclusion = $false
    textures = [ordered]@{ particle = $breezeWindPath; wind = $breezeWindPath }
    elements = $breezeWindElements
    display = [ordered]@{
        # 1.25 * head scale 0.8 gives one block per 16 model pixels. See README for the Y offset.
        head = [ordered]@{ translation = @(0, -23.3672, 0); scale = @(0.8, 0.8, 0.8) }
        gui = [ordered]@{ rotation = @(20, 30, 0); translation = @(1.1, 6, 1.9); scale = @(0.64, 0.64, 0.64) }
        thirdperson = [ordered]@{ rotation = @(10, -45, 170); translation = @(0, -2.1, -3.7); scale = @(0.375, 0.375, 0.375) }
        firstperson = [ordered]@{ rotation = @(0, -45, 0); translation = @(0, 6, 0); scale = @(0.6, 0.6, 0.6) }
    }
}))

# Breeze spawner cage figure: VibeSpigot hides the 1.8 cage mob for wind-model viewers and puts a client-only,
# full-size marker armor stand (feet 0.02 above the spawner floor) wearing monster_egg:4 in the cage.
# Texture: the 1.21.1 Breeze sheet with its eye layer baked in (no emissive pass on items).
$breezeFigurePath = 'blocks/mandown/breeze_figure'
$figureStream = [System.IO.MemoryStream]::new($breezeSkinSource)
$figureEyesStream = [System.IO.MemoryStream]::new((Read-JarEntry $ClientJar 'assets/minecraft/textures/entity/breeze/breeze_eyes.png'))
$figureSheet = [System.Drawing.Bitmap]::new($figureStream)
$figureEyes = [System.Drawing.Bitmap]::new($figureEyesStream)
$figureTexture = [System.Drawing.Bitmap]::new(32, 32, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
    if ($figureEyes.Width -ne 32 -or $figureEyes.Height -ne 32) { throw 'Breeze eyes texture must be 32x32 to match the model UVs' }
    for ($y = 0; $y -lt 32; $y++) {
        for ($x = 0; $x -lt 32; $x++) {
            $base = $figureSheet.GetPixel($x, $y)
            $eye = $figureEyes.GetPixel($x, $y)
            $figureTexture.SetPixel($x, $y, $(if ($eye.A -gt 0) { $eye } else { $base }))
        }
    }
    $breezeFigureTexture = Get-PngBytes $figureTexture
} finally { $figureTexture.Dispose(); $figureEyes.Dispose(); $figureSheet.Dispose(); $figureEyesStream.Dispose(); $figureStream.Dispose() }

# Figure wind: the animated strip, tinted Breeze blue and about twice as opaque so it reads at cage size.
$breezeFigureWindPath = 'blocks/mandown/breeze_figure_wind'
$figureWindStream = [System.IO.MemoryStream]::new($breezeWindTexture)
$figureWindSource = [System.Drawing.Bitmap]::new($figureWindStream)
$figureWind = [System.Drawing.Bitmap]::new($figureWindSource.Width, $figureWindSource.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
try {
    for ($y = 0; $y -lt $figureWindSource.Height; $y++) {
        for ($x = 0; $x -lt $figureWindSource.Width; $x++) {
            $c = $figureWindSource.GetPixel($x, $y)
            if ($c.A -gt 0) {
                $figureWind.SetPixel($x, $y, [System.Drawing.Color]::FromArgb([Math]::Min(255, $c.A * 2), [int]($c.R * 0.78), [int]($c.G * 0.86), $c.B))
            }
        }
    }
    $breezeFigureWindTexture = Get-PngBytes $figureWind
} finally { $figureWind.Dispose(); $figureWindSource.Dispose(); $figureWindStream.Dispose() }

# Entity box (min corner x, y, z with Y down and the feet at y=24; size w, h, d; texture U, V) to an item cuboid.
# Item = (8 + x, 16 - y, 8 - z), the same flip as the wind model above, and ModelBox face UVs.
# Optional rotation: @(axis, angle, entity pivot x, y, z). The Y/Z flip keeps X angles and negates Z angles.
function Get-FigureBox($x, $y, $z, $w, $h, $d, $u, $v, [string]$texture, [int]$sheetSize, [bool]$shade = $true, $rotation = $null) {
    $boxUvs = [ordered]@{
        west  = @($u, ($v + $d), ($u + $d), ($v + $d + $h))
        south = @(($u + $d), ($v + $d), ($u + $d + $w), ($v + $d + $h))
        east  = @(($u + $d + $w), ($v + $d), ($u + 2 * $d + $w), ($v + $d + $h))
        north = @(($u + 2 * $d + $w), ($v + $d), ($u + 2 * $d + 2 * $w), ($v + $d + $h))
        up    = @(($u + $d), $v, ($u + $d + $w), ($v + $d))
        down  = @(($u + $d + $w), ($v + $d), ($u + $d + 2 * $w), $v)
    }
    $faces = [ordered]@{}
    foreach ($face in $boxUvs.Keys) {
        $faces[$face] = [ordered]@{ uv = @($boxUvs[$face] | ForEach-Object { $_ * 16 / $sheetSize }); texture = "#$texture" }
    }
    $element = [ordered]@{
        from = @((8 + $x), (16 - $y - $h), (8 - $z - $d))
        to = @((8 + $x + $w), (16 - $y), (8 - $z))
        shade = $shade
    }
    if ($rotation) {
        $axis, $angle, $px, $py, $pz = $rotation
        $element.rotation = [ordered]@{ origin = @((8 + $px), (16 - $py), (8 - $pz)); axis = $axis; angle = $(if ($axis -eq 'z') { -$angle } else { $angle }) }
    }
    $element.faces = $faces
    $element
}
# BreezeModel (fut, 1.21.1): head and brow at pivot y=4, shaded like an entity. Rod 3 keeps its real 22.5 degree
# lean (pivot (0, 5, -3)); rods 1 and 2 copy that inward lean on Z, since item elements rotate on one axis only.
$breezeFigureElements = @(
    (Get-FigureBox -4 -4 -4 8 8 8 0 0 'breeze' 32),
    (Get-FigureBox -5 -1 -4.2 10 3 4 4 24 'breeze' 32),
    (Get-FigureBox -1 5 -6 2 8 2 0 17 'breeze' 32 $true @('x', 22.5, 0, 5, -3)),
    (Get-FigureBox 3.2 5 1.5 2 8 2 0 17 'breeze' 32 $true @('z', 22.5, 4.2, 5, 2.5)),
    (Get-FigureBox -5.2 5 1.5 2 8 2 0 17 'breeze' 32 $true @('z', -22.5, -4.2, 5, 2.5))
) + @(foreach ($box in @(
    @(5, 7, 24, 1, 83), @(12, 6, 17, 74, 28), @(8, 6, 17, 78, 32), @(5, 6, 17, 49, 71),
    @(18, 8, 11, 0, 0), @(12, 8, 11, 6, 6), @(5, 8, 11, 105, 57)
)) {
    $width, $height, $pivotY, $u0, $v0 = $box
    Get-FigureBox (-$width / 2) ($pivotY - $height) (-$width / 2) $width $height $width $u0 $v0 'wind' $windSize $false
})
$breezeFigureModel = Text (ConvertTo-Json -Depth 9 -Compress -InputObject ([ordered]@{
    ambientocclusion = $false
    textures = [ordered]@{ particle = $breezeFigurePath; breeze = $breezeFigurePath; wind = $breezeFigureWindPath }
    elements = $breezeFigureElements
    display = [ordered]@{
        # Like TileEntityMobSpawnerRenderer: lean back 30 degrees about a pivot 0.48 above the stand's feet (the model
        # centre, 1.7578125 + (1.25/16) * -16.356), scale 0.4 (1 model pixel = 1/32 block, 0.875 blocks tall).
        # The feet (m=-8) end 0.07 and the head top (m=20) 0.81 above the spawner floor.
        head = [ordered]@{ rotation = @(-30, 0, 0); translation = @(0, -16.356, 0); scale = @(0.4, 0.4, 0.4) }
        gui = [ordered]@{ rotation = @(20, 30, 0); translation = @(0, 0.5, 0); scale = @(0.5, 0.5, 0.5) }
        thirdperson = [ordered]@{ rotation = @(10, -45, 170); translation = @(0, -1, -3); scale = @(0.3, 0.3, 0.3) }
        firstperson = [ordered]@{ rotation = @(0, -45, 0); translation = @(0, 4, 0); scale = @(0.5, 0.5, 0.5) }
    }
}))

$windEntityRule = Text "type=item`nitems=skull`ndamage=3`nnbt.MandownVisual=WIND_CHARGE`nmodel=mandown_wind_charge_entity`n"
# ModelBox face rectangles in a 64x64 frame, expressed in JSON UV units (pixels / 4).
# Ground scale cancels the two legacy 0.5 scales. The center is 16 model units below the pivot.
# At mean bob, 0.1 + 0.25 * 4 - 1 + 0.5 * (8 / 16) = 0.35 blocks, matching the server's head offset.
$windEntityModel = Text @'
{
  "textures": {
    "wind": "items/mandown_wind_charge_entity",
    "particle": "items/mandown_wind_charge_entity"
  },
  "elements": [
    {
      "from": [4, -9, 4],
      "to": [12, -7, 12],
      "rotation": {"origin": [8, -8, 8], "axis": "y", "angle": 45},
      "faces": {
        "up":    {"uv": [5.75, 5, 7.75, 7], "texture": "#wind"},
        "down":  {"uv": [7.75, 5, 9.75, 7], "texture": "#wind"},
        "north": {"uv": [5.75, 7, 7.75, 7.5], "texture": "#wind"},
        "south": {"uv": [9.75, 7, 11.75, 7.5], "texture": "#wind"},
        "west":  {"uv": [3.75, 7, 5.75, 7.5], "texture": "#wind"},
        "east":  {"uv": [7.75, 7, 9.75, 7.5], "texture": "#wind"}
      }
    },
    {
      "from": [5, -10, 5],
      "to": [11, -6, 11],
      "rotation": {"origin": [8, -8, 8], "axis": "y", "angle": 45},
      "faces": {
        "up":    {"uv": [1.5, 2.25, 3, 3.75], "texture": "#wind"},
        "down":  {"uv": [3, 2.25, 4.5, 3.75], "texture": "#wind"},
        "north": {"uv": [1.5, 3.75, 3, 4.75], "texture": "#wind"},
        "south": {"uv": [4.5, 3.75, 6, 4.75], "texture": "#wind"},
        "west":  {"uv": [0, 3.75, 1.5, 4.75], "texture": "#wind"},
        "east":  {"uv": [3, 3.75, 4.5, 4.75], "texture": "#wind"}
      }
    },
    {
      "from": [6, -10, 6],
      "to": [10, -6, 10],
      "faces": {
        "up":    {"uv": [1, 0, 2, 1], "texture": "#wind"},
        "down":  {"uv": [2, 0, 3, 1], "texture": "#wind"},
        "north": {"uv": [1, 1, 2, 2], "texture": "#wind"},
        "south": {"uv": [3, 1, 4, 2], "texture": "#wind"},
        "west":  {"uv": [0, 1, 1, 2], "texture": "#wind"},
        "east":  {"uv": [2, 1, 3, 2], "texture": "#wind"}
      }
    }
  ],
  "display": {
    "ground": {"translation": [0, 8, 0], "scale": [4, 4, 4]}
  }
}
'@

$windEntityPng = Read-JarEntry $ClientJar 'assets/minecraft/textures/entity/projectiles/wind_charge.png'
$windSourceStream = [System.IO.MemoryStream]::new($windEntityPng)
$windSource = [System.Drawing.Bitmap]::new($windSourceStream)
$windStrip = [System.Drawing.Bitmap]::new(64, 64 * 64, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$windStripStream = [System.IO.MemoryStream]::new()
try {
    if ($windSource.Width -ne 64 -or $windSource.Height -ne 32) {
        throw 'Wind Charge entity texture must be 64x32 to match the model UVs'
    }
    # Positive U samples pixels to the right, so roll the image left and preserve its alpha.
    for ($y = 0; $y -lt 32; $y++) {
        for ($x = 0; $x -lt 64; $x++) {
            $pixel = $windSource.GetPixel($x, $y)
            for ($shift = 0; $shift -lt 64; $shift++) {
                $windStrip.SetPixel(($x - $shift + 64) % 64, $y + 64 * $shift, $pixel)
            }
        }
    }
    $windStrip.Save($windStripStream, [System.Drawing.Imaging.ImageFormat]::Png)
    $windEntityTexture = $windStripStream.ToArray()
} finally {
    $windStripStream.Dispose(); $windStrip.Dispose(); $windSource.Dispose(); $windSourceStream.Dispose()
}
# At 0.03 widths/tick, 100 ticks cover exactly three wraps. Round to the nearest texel each tick.
$windFrames = for ($tick = 0; $tick -lt 100; $tick++) { [int][Math]::Round(64 * 3 * $tick / 100) % 64 }
$windEntityAnimation = Text ('{"animation":{"frametime":1,"frames":[' + ($windFrames -join ',') + ']}}')

# Every rule also requires the totem's lore line (players can't add lore without commands), so no other item is retextured.
# Keep in sync with customitems.yml TOTEM.LORE ('&7to survive one fatal hit.').
$lore = "nbt.display.Lore=ipattern:*to survive one fatal hit*`n"
# Genuine totems only: the server puts this root NBT tag on every issued totem. nether_star covers totems issued before the disc change.
$totemRule = Text "type=item`nitems=minecraft:record_11 minecraft:nether_star`ntexture=totem`nnbt.MandownCustomItem=TOTEM`n$($lore)weight=10`n"
# Fallback for CIT versions that only match display tags: the exact colored name. Anvils strip section signs,
# so players cannot forge it by renaming a disc. Keep in sync with customitems.yml TOTEM.DISPLAY_NAME ('&6&lTotem of Undying').
$nameRule = Text "type=item`nitems=minecraft:record_11 minecraft:nether_star`ntexture=totem`nnbt.display.Name=$([char]0xA7)6$([char]0xA7)lTotem of Undying`n$($lore)weight=10`n"
# Mace: only golden axes the server tagged, or named exactly like the Mace (customitems.yml MACE.DISPLAY_NAME '&bMace';
# anvils strip section signs, so a renamed axe cannot match). Plain golden axes keep the vanilla sprite.
$maceRule = Text "type=item`nitems=minecraft:golden_axe`ntexture=mace`nnbt.MandownCustomItem=MACE`nweight=10`n"
$maceNameRule = Text "type=item`nitems=minecraft:golden_axe`ntexture=mace`nnbt.display.Name=$([char]0xA7)bMace`nweight=10`n"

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
$glyphSizes[0xE7B0] = [byte]0
$breezeNamePage = [System.Drawing.Bitmap]::new(256, 256, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
try { $breezeNameGlyph = Get-PngBytes $breezeNamePage } finally { $breezeNamePage.Dispose() }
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
if (-not $AssetIndexId) { $AssetIndexId = (Get-Content -Raw ([System.IO.Path]::ChangeExtension((Resolve-Path $ClientJar), '.json')) | ConvertFrom-Json).assetIndex.id }
$assetIndex = Get-Content -Raw (Join-Path $AssetsDir "indexes\$AssetIndexId.json") | ConvertFrom-Json
$soundHash = $assetIndex.objects.'minecraft/sounds/item/totem/use_totem.ogg'.hash
if (-not $soundHash) { throw 'use_totem.ogg not in the asset index; launch 1.21 once so the launcher downloads it' }
$sound = [System.IO.File]::ReadAllBytes((Join-Path $AssetsDir "objects\$($soundHash.Substring(0, 2))\$soundHash"))
# Mace, Wind Charge and Breeze variants are listed in the asset index's 1.21 sounds.json.
$vanillaSounds = Get-Content -Raw (Join-Path $AssetsDir "objects\$($assetIndex.objects.'minecraft/sounds.json'.hash.Substring(0, 2))\$($assetIndex.objects.'minecraft/sounds.json'.hash)") | ConvertFrom-Json
$extraSounds = @() # @(path in pack, bytes)
$extraEvents = @()
$wardenSounds = foreach ($event in 'emerge', 'dig', 'listening', 'listening_angry', 'sniff', 'heartbeat', 'angry', 'roar', 'step', 'attack_impact', 'hurt', 'death', 'sonic_charge', 'sonic_boom') {
    , @("mandown.warden.$event", "entity.warden.$event", "warden/$event", 'hostile')
}
foreach ($map in (@(
    @('mandown.mace.smash', 'item.mace.smash_ground', 'mace_smash', 'player'),
    @('mandown.mace.smash_heavy', 'item.mace.smash_ground_heavy', 'mace_smash_heavy', 'player'),
    @('mandown.wind_charge.burst', 'entity.wind_charge.wind_burst', 'wind_charge_burst', 'block'),
    @('mandown.wind_charge.throw', 'entity.wind_charge.throw', 'wind_charge_throw', 'neutral'),
    @('mandown.breeze.shoot', 'entity.breeze.shoot', 'breeze_shoot', 'hostile'),
    @('mandown.breeze.charge', 'entity.breeze.charge', 'breeze_charge', 'hostile'),
    @('mandown.breeze.idle', @('entity.breeze.idle_ground', 'entity.breeze.idle_air'), 'breeze_idle', 'hostile'),
    @('mandown.breeze.hurt', 'entity.breeze.hurt', 'breeze_hurt', 'hostile'),
    @('mandown.breeze.death', 'entity.breeze.death', 'breeze_death', 'hostile'),
    @('mandown.breeze.deflect', 'entity.breeze.deflect', 'breeze_deflect', 'hostile'),
    @('mandown.breeze.wind_burst', 'entity.breeze.wind_burst', 'breeze_wind_burst', 'hostile')
) + $wardenSounds)) {
    $variants = @(foreach ($event in $map[1]) {
        $sounds = $vanillaSounds.$event.sounds
        if (-not $sounds) { throw "$event not in the 1.21 sounds.json" }
        $sounds
    })
    $names = @()
    for ($i = 0; $i -lt $variants.Count; $i++) {
        $variant = $variants[$i]
        $name = "mandown/$($map[2])$($i + 1)"
        $sourceName = $variant
        $entry = $name
        if ($variant -isnot [string]) {
            if ($map[0] -ne 'mandown.wind_charge.burst' -and $map[0] -notlike 'mandown.breeze.*' -and $map[0] -notlike 'mandown.warden.*') {
                throw "$($map[1]) variant $i has attributes; copy them before adding"
            }
            $sourceName = $variant.name
            $entry = [ordered]@{ name = $name }
            # Legacy sound entries have no attenuation_distance field.
            foreach ($attribute in 'volume', 'pitch', 'weight') {
                if ($null -ne $variant.$attribute) { $entry[$attribute] = $variant.$attribute }
            }
        }
        $h = $assetIndex.objects."minecraft/sounds/$sourceName.ogg".hash
        if (-not $h) { throw "$sourceName.ogg not in the asset index" }
        $sourcePath = Join-Path $AssetsDir "objects\$($h.Substring(0, 2))\$h"
        $filter = $null
        if ($map[0] -eq 'mandown.wind_charge.throw') {
            # Keep the 1.21 bow's 20,070 samples at 44.1 kHz. FFmpeg can decode past its final Ogg granule.
            $filter = 'atrim=end_sample=20070,asetrate=44100*2/3,aresample=44100'
        } elseif ($map[0] -like 'mandown.mace.*') {
            # Cody (2026-12-03): the smash must be the loudest thing in a fight. The 1.8 client caps volume at 1.0,
            # so the files themselves get +8 dB with a limiter (the 1.21 originals already peak near 0 dB).
            $filter = 'volume=8dB,alimiter=limit=0.95:attack=1:release=50:level=disabled'
        } elseif ($map[0] -like 'mandown.warden.*') {
            # Cody (2026-12-03): same 1.21.1 sounds, a bit louder and more ominous. Dry signal plus a short, quiet,
            # low-passed echo tail (starts 70 ms late so attacks stay punchy), +4 dB, limited to -2.5 dBFS (Vorbis overshoots about 1 dB; decoded peaks stay under -1 dBFS). No pitch change.
            $filter = 'asplit[dry][w];[w]adelay=70,lowpass=f=900,aecho=1:0.6:90:0.4,volume=-12dB[wet];' +
                '[dry][wet]amix=inputs=2:duration=longest:normalize=0,volume=4dB,alimiter=limit=0.75:attack=1:release=50:level=disabled'
        }
        if ($filter) {
            $encoded = Join-Path $PSScriptRoot ([System.IO.Path]::GetRandomFileName())
            try {
                & $ffmpegCommand.Source -nostdin -loglevel error -fflags +bitexact -i $sourcePath `
                    -af $filter -ac 1 -c:a libvorbis -flags:a +bitexact `
                    -fflags +bitexact -serial_offset 1 -f ogg $encoded
                if ($LASTEXITCODE -ne 0) { throw "FFmpeg failed to encode $sourceName.ogg (exit $LASTEXITCODE)" }
                $bytes = [System.IO.File]::ReadAllBytes($encoded)
            } finally {
                if (Test-Path -LiteralPath $encoded) { Remove-Item -LiteralPath $encoded }
            }
        } else {
            $bytes = [System.IO.File]::ReadAllBytes($sourcePath)
        }
        $names += ConvertTo-Json -Compress -InputObject $entry
        $extraSounds += , @("assets/minecraft/sounds/$name.ogg", $bytes)
    }
    $extraEvents += ",`n  `"$($map[0])`": {`n    `"category`": `"$($map[3])`",`n    `"sounds`": [ $($names -join ', ') ]`n  }"
}
# Merged with vanilla sounds.json (no "replace"), so only the new events are added.
$soundsJson = Text "{`n  `"mandown.totem.use`": {`n    `"category`": `"player`",`n    `"sounds`": [ `"mandown/totem_use`" ]`n  }$($extraEvents -join '')`n}`n"

# Giltwood Staff: shared geometry, animated effect palettes and OptiFine CIT rules, copied unchanged from bard-staff\ (see README).
$bardStaffRoot = Join-Path $PSScriptRoot 'bard-staff'
$bardStaffFiles = @(Get-ChildItem $bardStaffRoot -Recurse -File | Sort-Object FullName | ForEach-Object {
    , @($_.FullName.Substring($bardStaffRoot.Length + 1).Replace('\', '/'), [IO.File]::ReadAllBytes($_.FullName))
})

$OutDir = [System.IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force $OutDir | Out-Null

Write-Pack (Join-Path $OutDir 'Mandown-pack.zip') (@(
    @('pack.mcmeta', $mcmeta),
    @('pack.png', $icon),
    @("$cit/totem.properties", $totemRule),
    @("$cit/totem_name.properties", $nameRule),
    @("$cit/totem.png", $totem),
    # Vanilla fallback (no OptiFine): every record_11 looks like the totem. HCF removes plain "11" discs from loot, chests and drops.
    @('assets/minecraft/textures/items/record_11.png', $totem),
    @("$cit/mace.properties", $maceRule),
    @("$cit/mace_name.properties", $maceNameRule),
    @("$cit/mace.png", $mace),
    @('assets/minecraft/mcpatcher/font/unicode_page_e0.png', $fontPage),
    @('assets/minecraft/textures/font/unicode_page_e0.png', $fontPage),
    @('assets/minecraft/font/glyph_sizes.bin', $glyphSizes),
    @('assets/minecraft/font/glyph_E7.png', $breezeNameGlyph),
    # Both legacy clients look up Unicode pages under textures/font.
    @('assets/minecraft/textures/font/unicode_page_e7.png', $breezeNameGlyph),
    @('assets/minecraft/sounds.json', $soundsJson),
    @('assets/minecraft/sounds/mandown/totem_use.ogg', $sound)
) + $extraSounds + $breezeEggLayers + $grindstoneFiles + @(
    @("$cit/breeze_rod.properties", $breezeRodRule),
    @("$cit/breeze_rod.png", $breezeRod),
    @("$cit/breeze_spawn_egg.properties", $breezeEggRule),
    @("$cit/breeze_spawn_egg.png", $breezeEgg),
    @("$randomEntity/blaze.properties", $breezeSkinRule),
    @("$randomEntity/blaze2.png", $breezeSkin),
    @("$cit/wind_charge.properties", $windRule),
    @("$cit/wind_charge.png", $windItem),
    @("$cit/wind_charge_entity.properties", $windEntityRule),
    @("$cit/mandown_wind_charge_entity.json", $windEntityModel),
    @('assets/minecraft/textures/items/mandown_wind_charge_entity.png', $windEntityTexture),
    @('assets/minecraft/textures/items/mandown_wind_charge_entity.png.mcmeta', $windEntityAnimation),
    @('assets/minecraft/models/item/chiseled_brick_monster_egg.json', $breezeWindModel),
    @("assets/minecraft/textures/$breezeWindPath.png", $breezeWindTexture),
    @("assets/minecraft/textures/$breezeWindPath.png.mcmeta", $breezeWindAnimation),
    @('assets/minecraft/models/item/cracked_brick_monster_egg.json', $breezeFigureModel),
    @("assets/minecraft/textures/$breezeFigurePath.png", $breezeFigureTexture),
    @("assets/minecraft/textures/$breezeFigureWindPath.png", $breezeFigureWindTexture),
    @("assets/minecraft/textures/$breezeFigureWindPath.png.mcmeta", $breezeWindAnimation),
    @('assets/minecraft/models/item/mossy_brick_monster_egg.json', $sonicBoomModel),
    @("assets/minecraft/textures/$sonicBoomPath.png", $sonicBoomTexture),
    @("assets/minecraft/textures/$sonicBoomPath.png.mcmeta", $breezeWindAnimation),
    # OptiFine Emissive Textures: <name>_e.png is drawn again at full brightness. Only the Warden has one; no other pack
    # or vanilla 1.8.9 texture name ends in _e. There is no sonic_boom_e: M5 never draws emissive overlays on item models
    # (RenderItem asks a quad for its emissive copy before the quad's sprite is resolved, and caches the null).
    @('assets/minecraft/optifine/emissive.properties', (Text "suffix.emissive=_e`n")),
    @("assets/minecraft/${wardenTexturePath}_e.png", $wardenGlowTexture),
    @('assets/minecraft/optifine/cem/iron_golem.jem', $wardenModel),
    @("assets/minecraft/$wardenTexturePath.png", $wardenTexture),
    # Plain texture path: stock 1.7.10/1.8.9 clients, and OptiFine with Custom Entity Models turned off.
    @('assets/minecraft/textures/entity/iron_golem.png', $wardenSkin)
) + $bardStaffFiles)
