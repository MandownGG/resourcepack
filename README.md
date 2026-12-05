# Mandown resource pack

Legacy pack (pack_format 1) for 1.7.10 and 1.8.9 clients. The pack icon is the Mandown dragon.

OptiFine / MCPatcher Custom Item Textures (CIT) make a genuine Totem of Undying (the server's "11" music disc, tagged with NBT `MandownCustomItem=TOTEM`) show as the Java totem. Totems issued as nether stars before the disc change are matched too (same NBT tag):
- Clients with CIT (OptiFine, MCPatcher, Lunar and other OptiFine-compatible clients): totems look like totems.
- Clients without CIT: `textures/items/record_11.png` is the totem too, so every "11" disc looks like a totem. HCF removes plain "11" discs from mob drops, containers and ground drops, so in practice only genuine totems show it. Old nether-star totems still look like nether stars without CIT.

### Mace (CIT)
The Mace is a golden axe. Two CIT rules in `mcpatcher/cit/mandown/` give it the 1.21 Mace sprite (read from the same 1.21 client JAR): `mace.properties` matches the server's root NBT `MandownCustomItem=MACE`, and `mace_name.properties` matches the exact name `§bMace` (keep in sync with `MACE.DISPLAY_NAME` in HCF's `customitems.yml`; anvils strip section signs, so a renamed axe cannot match). Plain golden axes keep the vanilla sprite. Clients without CIT (stock 1.8.9) and players who decline the pack see a golden axe with the Mace's name and Uses lore.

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
| OptiFine 1.8.9 HD U M5 with the pack (Custom Entity Models on, the default) | Real Warden model: 1.21.1 geometry with tendrils and ribs, animated | Warden pack sounds, sonic boom quad |
| Stock 1.8.9 with the pack, or OptiFine with Custom Entity Models off | Iron golem model with the Warden skin | Warden pack sounds, sonic boom quad |
| 1.7.10 with the pack | Iron golem model with the Warden skin (same texture path, not tested on v16) | Server's legacy fallback sounds and vanilla particle rings |
| Without the pack | Vanilla iron golem | Server's legacy fallback sounds and vanilla particle rings |

Nothing depends on the mob's name. M5 has no per-name model selection, so **every iron golem** gets the model and the skin. Server-side golem spawning is off for that reason.

**Model (OptiFine).** `assets/minecraft/optifine/cem/iron_golem.jem` replaces the six `ModelIronGolem` parts with the `WardenModel` (`fxw`, 1.21.1) boxes, textured from `textures/entity/mandown/warden.png` (the 128 x 128 Warden sheet with the bioluminescent and heart layers composited). Coordinates are copied unchanged (no `invertAxis`). The model is 3.1 blocks to the head top and 3.7 to the tendril tips, feet on the ground, shadow 0.9.

| Golem part | Warden part | Box (U, V) | Pivot set by the animations |
| --- | --- | --- | --- |
| `head` | head, plus `right_tendril` and `left_tendril` submodels at (52, 32) and (58, 0) | (0, 32) | (0, -10, 0) |
| `body` | body, plus `right_ribcage` and `left_ribcage` submodels at (90, 11), left mirrored | (0, 0) | (0, 3, 0) |
| `right_arm`, `left_arm` | right and left arm | (44, 50), (0, 58) | (-13, -10, 1), (13, -10, 1) |
| `left_leg`, `right_leg` (the golem's negative-X and positive-X legs) | right and left leg | (76, 48), (76, 76) | (-5.9, 11, 0), (5.9, 11, 0) |

Each custom part is a child of the golem part it replaces, so the golem's own animation drives it: legs and arms swing with the walk, the head follows the look direction, and both arms rise and slam on the golem attack (entity status 4). The jem adds a slow head sway and tendril sway from `age`, and a fast tendril flutter while `hurt_time > 0`. Tendrils and ribs are single faces (`uvNorth`) because the 1.8 entity renderer does not cull.

**Glow (OptiFine).** `optifine/emissive.properties` sets `suffix.emissive=_e`, and `textures/entity/mandown/warden_e.png` holds only the 1.21.1 bioluminescent and heart layers, so the spots and heart render at full brightness in the dark. It is the only `_e` texture: no other pack texture and no vanilla 1.8.9 texture name ends in `_e`, so nothing else gains glow. Stock clients and the golem-mapped skin have no glow.

Limits: no 1.21 keyframe animations (roar, sniff, emerge, dig, sonic charge), no body sway, a steady glow (no heartbeat pulse, no pulsating-spot layers), and tendrils that only glow as far as the base texture. The vibration-driven tendril animation is replaced by the idle sway.

**Skin (stock clients).** `assets/minecraft/textures/entity/iron_golem.png` is the Warden sheet remapped to the golem's UVs.

The build samples each 1.8.9 golem face from the composited Warden sheet with nearest-neighbour filtering. The chest includes both flattened rib planes. The heart is bright in the texture and still takes the golem's normal lighting.

| Warden box face (U, V) | Iron golem box face (U, V) |
| --- | --- |
| Head (0, 32), all six faces | Head (0, 0), corresponding faces with the eyeless face at the front |
| Head front, colour under the legacy nose | Nose (24, 0), all six faces in that colour |
| Body (0, 0), top 17 rows of each side and both caps. The front includes the ribs from (90, 11), mirrored on the positive-X half | Main torso (0, 40), corresponding faces |
| Body (0, 0), bottom four rows of each side and both caps | Waist (0, 70), corresponding faces |
| Right and left arms (44, 50) and (0, 58), all six faces | Negative-X and positive-X arms (60, 21) and (60, 58), corresponding faces with hands at the lower ends |
| Right and left legs (76, 48) and (76, 76), all six faces | Negative-X and positive-X legs (37, 0) and (60, 0), with U reversed and the side faces swapped for the mirrored positive-X leg |

`sounds.json` adds these events under `mandown.warden.` in the Hostile Creatures category. Each uses all variants of the corresponding `entity.warden.*` event in 1.21.1, preserving variant volume, pitch and weight where present. Volume entries stay at or below 1.0 (the 1.8 client caps them).

Only the Warden files are re-encoded, to be a bit louder and darker without a pitch change: the dry sound plus a quiet low-passed echo that starts 70 ms late, then +4 dB and a limiter. Decoded peaks stay at or below -1.4 dBFS. Mean level rises 2.5 dB on average (up to 4.3 dB; files that already peaked near 0 dB gain almost nothing). Each file is 0.16 s longer. The FFmpeg filter is:

```
asplit[dry][w];[w]adelay=70,lowpass=f=900,aecho=1:0.6:90:0.4,volume=-12dB[wet];[dry][wet]amix=inputs=2:duration=longest:normalize=0,volume=4dB,alimiter=limit=0.75:attack=1:release=50:level=disabled
```

| | | |
| --- | --- | --- |
| `emerge` | `dig` | `listening` |
| `listening_angry` | `sniff` | `heartbeat` |
| `angry` | `roar` | `step` |
| `attack_impact` | `hurt` | `death` |
| `sonic_charge` | `sonic_boom` | |

#### Sonic boom (pack-v16)

Pack users on 1.8 see an animated sonic boom. Everyone else keeps the particle rings. The server puts `minecraft:monster_egg` damage 3 on the head of an invisible, full-size, marker, no-gravity armor stand. The pack overrides the vanilla 1.8.9 item model `models/item/mossy_brick_monster_egg.json` with one flat plane (north and south faces) in the head's X/Y plane, textured from `textures/blocks/mandown/sonic_boom.png`: the 16 frames `particle/sonic_boom_0..15.png` of 1.21.1 stacked with their RGBA unchanged, one tick each, no interpolation. Vanilla resource-pack feature, so stock and OptiFine clients both get it.

- Size: 3 x 3 blocks, like the 1.21 `SonicBoomParticle` (quadSize 1.5). The element is 48 x 48 model pixels at head scale 1.6.
- Quad centre: **1.5078125** blocks above the stand's feet at zero head pose.
- Head-pose pivot: **1.5078125** blocks above the stand's feet. The two are equal, so any head pose turns the quad in place about its centre.

Head transform: model Y `m` renders at `1.7578125 + (1.25/16) * (translation + scale * 0.5 * (m - 8))` blocks above the stand's feet. The 0.5 is RenderItem's model scale, so one model pixel is `0.625 * scale / 16` blocks. This was measured in game against a 3-block column. The Breeze sections above omit the 0.5 in the model term; the Breeze cage figure measures about 0.44 blocks tall in game, not 0.875.

Limits: all quads share the atlas animation phase, so every boom animates in sync and one that appears mid-loop starts mid-animation (the loop is 16 ticks). The quad takes world light at the stand's position; it is not full-bright as in 1.21. An emissive overlay (`sonic_boom_e.png`) was tried and does nothing in OptiFine 1.8.9 M5: `RenderItem` asks each item quad for its emissive copy before the quad's sprite is resolved and caches the empty answer, so item models never glow. M5 emissive overlays do work on mob textures (the Warden) and on block models. It is a flat plane, edge-on from the side, so the server must aim the head pose at each viewer. Staff holding `monster_egg:3` see the same plane.

### Giltwood Bard Staff

On OptiFine 1.8.9 the pack selects the Giltwood staff for a golden hoe tagged `MandownCustomItem=BARD_STAFF`. Its holographic cube floats inside the crescent, standing on one corner, and turns once every 9.6 seconds. Stock 1.8.9, players without the pack and OptiFine with Custom Items off see a plain golden hoe.

| Rule | Matches | Model |
| --- | --- | --- |
| `giltwood_idle.properties` (weight 100) | `golden_hoe` + `BARD_STAFF`, any or no gem tag | `giltwood_idle.json` |
| `giltwood_<effect>.properties` (weight 110) | also `MandownStaffGem=<effect>` | `giltwood_<effect>.json` |
| `giltwood_<effect>_in.properties` (weight 110) | also `MandownStaffGem=<effect>_in` | `giltwood_<effect>_in.json` |
| `giltwood_<effect>_out.properties` (weight 110) | also `MandownStaffGem=<effect>_out` | `giltwood_<effect>_out.json` |

The effects are speed, strength, resistance, regeneration, jump_boost, fire_resistance, levitation and invisibility. Each `giltwood_<state>.json` is self-contained on `item/mandown_giltwood` and only chooses textures. No vanilla item model is overridden.

**How the cube is drawn.** The cube's lines are real quads, so they are straight at any distance. A 1.8 model cannot move, so each group of four poses has its own quads, and a 64x64 gate sprite (`giltwood_<effect>_1..16.png`) shows them on those four ticks only. Each line quad carries a 45-degree band that shifts sideways one step per tick, which carries the line through the four poses. The core's fill is a stack of exact cube cross-sections in `giltwood_<effect>_0.png` (80x80, 64 frames), behind straight lines on the core's edges.

**Transitions.** `<effect>_in` sends waves of the effect colour outward from the core over the white frame, and `<effect>_out` sends white waves over the effect colour. The wave loops every 16 ticks on the client's texture clock, so it cannot start on the cast tick. Hold a transition state for 32 ticks (two waves); 16 is the shortest that shows a full wave. The transition models reuse the idle and effect sprites.

**Cost.** 153 animated sprites, 6.64M animated texels, about 104K texels uploaded per tick (a gate uploads only on the ticks its frame changes). One model has 3,792 cube quads, and one item draw costs about 0.23 ms on the test rig. `SLOT`, `DEPTH` and `WIDTH` at the top of `tools/build_giltwood.py` trade line accuracy against quad count. With OptiFine Smart Animations on (off by default) a stale pose can show for up to 3.2 seconds after the staff comes into view.

**Display.** `firstperson`, `thirdperson`, `gui` and `fixed` are unchanged. `ground` is rotation [0,0,-45], translation [0,4.5,0], scale 0.9, so a dropped staff leans like a dropped sword and reads a little larger than one.

**Optional smooth cube on standalone OptiFine HD U M5.** Install the standard 1.8.9 M5 profile first. Extract `Mandown-Giltwood-Client-1.8.9.zip` into the launcher's Minecraft directory so its `libraries` and `versions` folders merge with the existing ones. Create a launcher installation using version `1.8.9-Mandown-Giltwood-M5`, enable the matching `Mandown-pack.zip` and turn on Custom Items. Each player who selects this profile sees the six-faced outer frame and its smaller solid core turn about the corner-to-corner axis once every 9.6 seconds. Players using the ordinary M5 profile see the pack animation. The server supplies the same Bard colors to both.

**Source.** The assets are checked into `bard-staff/` and copied into the ZIP unchanged by `build-pack.ps1`. Run `python tools/build_giltwood.py` with NumPy and Pillow to regenerate them; it reads the gem colors from `tools/gem-palettes/<effect>.png` (`default.png` is idle).

## Download (for server.properties)
Each version is a GitHub release. Point the server at the release asset and set its SHA-1:

```
resource-pack=https://github.com/MandownGG/resourcepack/releases/download/pack-v24/Mandown-pack.zip
resource-pack-hash=ee17e3c901efa7236182b60f0cb5945ce0763bf3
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
