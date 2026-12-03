# Mandown resource pack

Legacy pack (pack_format 1) for 1.7.10 and 1.8.9 clients. The pack icon is the Mandown dragon.

OptiFine / MCPatcher Custom Item Textures (CIT) make a genuine Totem of Undying (the server's "11" music disc, tagged with NBT `MandownCustomItem=TOTEM`) show as the Java totem. Totems issued as nether stars before the disc change are matched too (same NBT tag):
- Clients with CIT (OptiFine, MCPatcher, Lunar and other OptiFine-compatible clients): totems look like totems; ordinary "11" discs keep their normal look.
- Clients without CIT: the totem is a disc named Totem of Undying.

### Mace (stock clients, no OptiFine needed)
The pack also replaces `textures/items/gold_axe.png` with the 1.21 Mace sprite (read from the same 1.21 client JAR), so every gold axe shows the Mace on 1.7.10 and 1.8.9. This is a plain texture override, accepted tradeoff: any gold axe looks like a Mace. If a player declines the pack, the Mace still works, it just looks like a plain gold axe with its name and Uses lore.

**Smash sounds:** two new sound events (added through `sounds.json`, merged with vanilla) carry the Java 1.21 Mace sounds: `mandown.mace.smash` (all four variants of `item.mace.smash_ground`) and `mandown.mace.smash_heavy` (`item.mace.smash_ground_heavy`). The `.ogg` files are copied unchanged from the launcher's 1.21 assets. HCF plays them to players who loaded the pack; players without the pack hear the vanilla fallback sound instead.

The totem rules live in `assets/minecraft/mcpatcher/cit/mandown/`. A second rule matches the exact colored name `§6§lTotem of Undying` as a fallback for CIT versions that only read display tags; keep it in sync with `TOTEM.DISPLAY_NAME` in HCF's `customitems.yml`.

Both rules also require the lore line `to survive one fatal hit` (players can't add lore without commands), so no other item is ever retextured. If you change `TOTEM.LORE`, keep that line or update the rules.

### Totem pop (any client with the pack, OptiFine not needed)
- **Popup:** private-use characters on unicode page E0 (`textures/font/unicode_page_e0.png` plus their widths in `font/glyph_sizes.bin`) hold vanilla 1.11+'s totem animation pre-rendered: 40 frames rising (U+E000–U+E027) and 40 sinking (U+E028–U+E04F), plus empty spacers (U+E0F1/3/5/7/F). HCF sends one frame per tick as a title and pads it with spacers for the random sideways swoop. No normal character changes. 1.7 clients have no titles.
- **Sound:** a new sound event `mandown.totem.use` (added through `sounds.json`, merged with vanilla) is the 1.21 totem sound. HCF plays it to nearby players who loaded the pack; others hear the old fallback sound.

### Wind Charge

OptiFine and MCPatcher CIT show the exact Java 1.21 Wind Charge sprite in inventory and in hand. Vanilla clients see a stock snowball icon with the name "Wind Charge".

In flight:

- **OptiFine 1.8.9 HD U M5 with the pack:** the Java 1.21 three-box model with scrolling translucent wind. The CIT rule matches only player-skull items with the server's root `MandownVisual=WIND_CHARGE` tag.
- **Stock 1.8.9 and other clients without OptiFine:** a textured wind head.
- **1.7.10:** a textured wind head worn on a marker stand.

The server lowers the dropped-item visual by 0.35 blocks to centre the stock head at mean bob. The OptiFine model adds the same lift through its ground translation, so it also follows the projectile path at mean bob. The OptiFine model spins as one dropped item and retains item bob. The static model cannot counter-rotate the core and wind layers. The texture scroll loops every 100 ticks and is shared by flying charges.

- `mandown.wind_charge.burst` (Blocks) uses all three Oggs from the Java 1.21 `entity.wind_charge.wind_burst` event unchanged, with each variant's 1.25 pitch multiplier.
- `mandown.wind_charge.throw` (Neutral) uses `random/bow.ogg` from the Java 1.21 `entity.wind_charge.throw` event. The build resamples it to 2/3 playback rate, lowering pitch and stretching duration by 1.5×. This lets the pack reproduce pitches down to about 0.333, the low end of the 1.21 throw, despite the 1.8 client's 0.5 pitch floor.

### Breeze

CIT rules in `assets/minecraft/mcpatcher/cit/mandown/` give a blaze rod tagged `MandownCustomItem=BREEZE_ROD` the 1.21.1 Breeze Rod sprite. A damage-0 spawn egg tagged `MandownCustomItem=BREEZE_SPAWN_EGG` uses the 1.21.1 egg layers tinted with the Breeze colours `#AF94DF` (base) and `#9166DF` (overlay). The pack includes a combined sprite for OptiFine M5's single-layer egg model. Ordinary rods and eggs keep their vanilla textures. The Breeze spawner uses the vanilla cage icon.

| Client | Breeze mob | Rod and egg | Sound |
| --- | --- | --- | --- |
| OptiFine 1.8.9 HD U M5 with the pack | Blaze model with Breeze textures, matched by the hidden name or the legacy colored name | Breeze sprites via CIT | Breeze pack sounds |
| Stock 1.8.9 with the pack | Blaze with invisible name text on updated servers | Named blaze rod and white spawn egg | Breeze pack sounds |
| 1.7.10 via ViaRewind with the pack | Blaze with invisible name text on updated servers | Breeze sprites where the client supports CIT root NBT, otherwise stock icons | Breeze pack sounds when the client loads the pack |
| Without the pack | Blaze with the server-provided name | Named blaze rod and white spawn egg | Server's vanilla fallback sounds |

The mob skin is under `optifine/random/entity/`. OptiFine matches the exact custom name `§r\uE7B0` or the older `§b§lBreeze`. The pack gives U+E7B0 a transparent Unicode page and zero width. The skin maps the 1.21.1 Breeze head and rods onto the 1.8.9 Blaze UVs. The Blaze model has no separate brow or wind geometry.

`sounds.json` adds `shoot`, `charge`, `idle`, `hurt`, `death`, `deflect` and `wind_burst` under `mandown.breeze.`, all in the Hostile Creatures category. Idle includes both ground and air variants. The burst uses the 1.21.1 Breeze wind-charge projectile's `entity.breeze.wind_burst` event. The source Oggs are already mono.

### Breeze wind (prototype)

A client-only invisible, full-size marker armor stand rides the 1.8 Blaze with a zero head pose and wears `minecraft:monster_egg` damage 5 in its head slot. The vanilla 1.8.9 item model is `models/item/chiseled_brick_monster_egg.json`. It uses `textures/blocks/mandown/breeze_wind.png` and its `.png.mcmeta` from the block atlas. The override also applies when staff hold or inspect that metadata variant and requires no CIT.

The seven cuboids come from the 1.21.1 `BreezeModel` (`fut`). `wind_body` has no cubes and starts at `(0, 0, 0)`. The child pivots are relative to their parents. The item keeps the rest geometry at one model unit per source pixel.

| Part | Local pivot | Cube origin in part | Cube size | Texture offset (U, V) |
| --- | --- | --- | --- | --- |
| wind_bottom | (0, 24, 0) | (-2.5, -7, -2.5) | 5 x 7 x 5 | (1, 83) |
| wind_mid | (0, -7, 0) | (-6, -6, -6) | 12 x 6 x 12 | (74, 28) |
| wind_mid | (0, -7, 0) | (-4, -6, -4) | 8 x 6 x 8 | (78, 32) |
| wind_mid | (0, -7, 0) | (-2.5, -6, -2.5) | 5 x 6 x 5 | (49, 71) |
| wind_top | (0, -6, 0) | (-9, -8, -9) | 18 x 8 x 18 | (0, 0) |
| wind_top | (0, -6, 0) | (-6, -8, -6) | 12 x 8 x 12 | (6, 6) |
| wind_top | (0, -6, 0) | (-2.5, -8, -2.5) | 5 x 8 x 5 | (105, 57) |

After adding the parent pivots, a source vertex `(x, y, z)` becomes `(8+x, 11.5-y, 8-z)` in the item. For each square footprint of width `w` and height `h`, let `u0..u4 = U + (0,w,2w,3w,4w)` and `v0..v2 = V + (0,w,w+h)`. The item faces west, south, east and north use successive U intervals with V from `v1` to `v2`. Up uses `[u1,v0,u2,v1]` and down uses `[u2,v1,u3,v0]`. Divide all four coordinates by 8 to convert the 128-pixel sheet to Minecraft's 0..16 UV units.

The 1.21.1 wind layer (`gnu`) adds `((tickCount + partialTick) * 0.02) % 1` to U and zero to V. The original texture is 128 x 128. The atlas strip stores 50 square frames at one tick each, preserving source RGBA with wraparound sampling from `(x + round(128 * frame / 50)) % 128`. The loop is 50 ticks (2.5 s at 20 TPS), with crisp 2- or 3-pixel steps. Instances share the atlas animation phase and use a fixed pose.

For 1.8.9, the mount adds `1.8 * 0.75 = 1.35` blocks above the Blaze's feet. The living renderer adds `1.5078125` and the full-size stand's head pivot is `(0, 0, 0)`. LayerCustomHead's ItemBlock translation is `-0.25` in model Y, which adds `0.25` in world Y. Its signed 0.625 scale makes item Y point up after the living renderer's inversion. The held-item renderer scales 3D models by 2 before applying the display transform, and RenderItem centers the baked geometry at `(8, 8, 8)`. Thus model Y `m` renders at `3.1078125 + (1.25/16) * (-23.3672 + 0.8 * (m - 8))` blocks above the Blaze's feet. The bottom at `m = -12.5` is 0.001 blocks up and the top at `m = 8.5` is 1.3135 blocks up, matching the native resting wind height. Lowering the baked cuboids within the allowed -16..32 element range keeps the head translation within the 1.8.9 parser's +/-24-pixel clamp and the head scale within its +/-4 clamp.

### Breeze spawner cage (pack-v14)

For the same viewers as the wind swirl (1.8 with the pack), VibeSpigot sends Breeze spawners with `EntityId` `MandownBreezeCage`. The 1.8.9 client knows no such entity, so the cage renders no mob (flames and smoke stay). A client-only invisible, full-size marker armor stand at the spawner's centre, feet 0.02 above the spawner floor, wears `minecraft:monster_egg` damage 4 in its head slot. While the viewer is within 16 blocks it turns at the vanilla cage speed, `1000 / (spawnDelay + 200)` degrees a tick, with a look update every 2 ticks. The vanilla 1.8.9 item model is `models/item/cracked_brick_monster_egg.json`. It uses `textures/blocks/mandown/breeze_figure.png` (the 1.21.1 Breeze sheet with its eye layer baked in) and `textures/blocks/mandown/breeze_figure_wind.png`, the animated wind strip tinted Breeze blue at twice the opacity. Vanilla resource-pack feature, so stock, Lunar and OptiFine clients all get it. The override also applies when staff hold that metadata variant. Everyone else sees the stock Blaze cage.

The figure uses the 1.21.1 `BreezeModel` head (8 x 8 x 8 at U, V 0, 0) and brow (10 x 3 x 4 at 4, 24), both shaded, and the seven wind cuboids above, unshaded. Rod 3 (2 x 8 x 2 at 0, 17) keeps its real 22.5 degree lean about the pivot `(0, 5, -3)`. Rods 1 and 2 copy that inward lean about Z, because item elements only rotate on one axis in 22.5 degree steps. An entity box with minimum corner `(x, y, z)` (Y down, feet at 24) becomes `(8+x, 16-y-h, 8-z-d)` to `(8+x+w, 16-y, 8-z)`. X angles carry over and Z angles flip sign. Face UVs follow ModelBox: west `[U, V+d, U+d, V+d+h]`, south `[U+d, ..., U+d+w, ...]`, east `[U+d+w, ..., U+2d+w, ...]`, north `[U+2d+w, ..., U+2d+2w, ...]`, up `[U+d, V, U+d+w, V+d]`, down `[U+d+w, V+d, U+d+2w, V]`.

The head transform copies the 1.8.9 `TileEntityMobSpawnerRenderer`: the model leans back 30 degrees (`rotation [-30, 0, 0]`) about its centre, which sits `1.7578125 + (1.25/16) * -16.356 = 0.48` blocks above the stand's feet (vanilla pivots 0.4 above the cage floor). At scale 0.4 one model pixel is 1/32 block, so the 28-pixel figure is 0.875 blocks tall. Leaning, its feet end 0.07 and its head top 0.81 blocks above the spawner floor. The stand's feet stay inside the spawner block so the figure takes the cage's light, not the floor's.

### Warden

| Client | Warden mob | Sound and sonic effect |
| --- | --- | --- |
| OptiFine 1.8.9 HD U M5 with the pack | Iron golem model with the Warden skin | Warden pack sounds and particle rings |
| Stock 1.8.9 with the pack | Vanilla iron golem | Warden pack sounds and particle rings |
| 1.7.10 | Vanilla iron golem | Server's legacy fallback sounds and vanilla particle rings |
| Without the pack | Vanilla iron golem | Server's legacy fallback sounds and vanilla particle rings |

`assets/minecraft/optifine/random/entity/iron_golem.properties` selects `iron_golem2.png` (`skins.1=2`) only for `name.1=\u00a73\u00a7lWarden`. The server gives the boss the fixed custom name `§3§lWarden` with name visibility disabled. Ordinary golems and player name tags keep the vanilla texture because an anvil strips section signs.

The build composites the 1.21.1 bioluminescent and heart layers over the Warden sheet and samples each 1.8.9 golem face with nearest-neighbour filtering. The chest includes both flattened rib planes. The heart is bright in the texture and still takes the golem's normal lighting.

| Warden box face (U, V) | Iron golem box face (U, V) |
| --- | --- |
| Head (0, 32), all six faces | Head (0, 0), corresponding faces with the eyeless face at the front |
| Head front, colour under the legacy nose | Nose (24, 0), all six faces in that colour |
| Body (0, 0), top 17 rows of each side and both caps. The front includes the ribs from (90, 11), mirrored on the positive-X half | Main torso (0, 40), corresponding faces |
| Body (0, 0), bottom four rows of each side and both caps | Waist (0, 70), corresponding faces |
| Right and left arms (44, 50) and (0, 58), all six faces | Negative-X and positive-X arms (60, 21) and (60, 58), corresponding faces with hands at the lower ends |
| Right and left legs (76, 48) and (76, 76), all six faces | Negative-X and positive-X legs (37, 0) and (60, 0), with U reversed and the side faces swapped for the mirrored positive-X leg |

`sounds.json` adds these events under `mandown.warden.` in the Hostile Creatures category. Each uses all variants of the corresponding `entity.warden.*` event in 1.21.1, preserving variant volume, pitch and weight where present.

| | | |
| --- | --- | --- |
| `emerge` | `dig` | `listening` |
| `listening_angry` | `sniff` | `heartbeat` |
| `angry` | `roar` | `step` |
| `attack_impact` | `hurt` | `death` |
| `sonic_charge` | `sonic_boom` | |

### GUI icons

The `/crafts` menus use 37 original 16×16 icons. Each CIT rule matches the vanilla fallback item and its hidden `MandownGuiIcon` tag. Clients without CIT see the fallback items.

The build packages the checked-in icon PNGs. From `resourcepack`, run `powershell -File gui-icons/draw-icons.ps1` to regenerate them and the [labeled 4× contact sheet](gui-icons/contact-sheet.png).

## Download (for server.properties)
Each version is a GitHub release. Point the server at the release asset and set its SHA-1:

```
resource-pack=https://github.com/MandownGG/resourcepack/releases/download/pack-v15/Mandown-pack.zip
resource-pack-hash=7772ee61462d6c412b5a2ee4eac6c3011354053c
```

Players can also drop the ZIP into their `resourcepacks` folder by hand (useful on 1.7 clients that don't accept server packs).

## Building
The build reads the Mojang item sprites and entity textures from the Java 1.21.1 client JAR.

```powershell
.\build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21.1\1.21.1.jar"
```

This writes `build\Mandown-pack.zip` and prints its SHA-1. The build is reproducible: the same inputs always give the same hash.

The sound build uses the launcher's 1.21 asset index and requires FFmpeg on PATH. Use `-Ffmpeg` to specify an executable path. The asset index id is read from the launcher's `versions\1.21.1\1.21.1.json`; if that file is missing, pass it directly with `-AssetIndexId 17` (17 is the 1.21.1 index).

## Releasing a new version
1. Change `pack.png` or the build, then rebuild.
2. Create a new release with the next tag (`pack-v2`, `pack-v3`, ...) and attach `Mandown-pack.zip`. Always use a new tag: clients cache packs by URL, so a reused link keeps the old pack.
3. On the server, update `resource-pack=` with the new tag and `resource-pack-hash=` with the printed SHA-1, then restart.
