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

### GUI icons

The `/crafts` menus use 37 original 16×16 icons. Each CIT rule matches the vanilla fallback item and its hidden `MandownGuiIcon` tag. Clients without CIT see the fallback items.

The build packages the checked-in icon PNGs. From `resourcepack`, run `powershell -File gui-icons/draw-icons.ps1` to regenerate them and the [labeled 4× contact sheet](gui-icons/contact-sheet.png).

## Download (for server.properties)
Each version is a GitHub release. Point the server at the release asset and set its SHA-1:

```
resource-pack=https://github.com/MandownGG/resourcepack/releases/download/pack-v5/Mandown-pack.zip
resource-pack-hash=53ae8747bcc4f2c5e992dcc3924fc7668627c55d
```

Players can also drop the ZIP into their `resourcepacks` folder by hand (useful on 1.7 clients that don't accept server packs).

## Building
The build reads the Mojang sprites and Wind Charge entity texture from a Java 1.21 client JAR:

```powershell
powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21\1.21.jar"
```

This writes `build\Mandown-pack.zip` and prints its SHA-1. The build is reproducible: the same inputs always give the same hash.

The sound build uses the launcher's 1.21 asset index and requires FFmpeg on PATH. Use `-Ffmpeg` to specify an executable path.

## Releasing a new version
1. Change `pack.png` or the build, then rebuild.
2. Create a new release with the next tag (`pack-v2`, `pack-v3`, ...) and attach `Mandown-pack.zip`. Always use a new tag: clients cache packs by URL, so a reused link keeps the old pack.
3. On the server, update `resource-pack=` with the new tag and `resource-pack-hash=` with the printed SHA-1, then restart.
