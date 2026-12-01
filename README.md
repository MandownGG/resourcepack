# Mandown resource pack

Legacy pack (pack_format 1) for 1.7.10 and 1.8.9 clients. The pack icon is the Mandown dragon.

It only uses OptiFine / MCPatcher Custom Item Textures (CIT): a genuine Totem of Undying (the server's "11" music disc, tagged with NBT `MandownCustomItem=TOTEM`) shows as the Java totem. Totems issued as nether stars before the disc change are matched too (same NBT tag). Nothing else changes:
- Clients with CIT (OptiFine, MCPatcher, Lunar and other OptiFine-compatible clients): totems look like totems; ordinary "11" discs keep their normal look.
- Clients without CIT: everything keeps the default textures; the totem is a disc named Totem of Undying.

The rules live in `assets/minecraft/mcpatcher/cit/mandown/`. A second rule matches the exact colored name `§6§lTotem of Undying` as a fallback for CIT versions that only read display tags; keep it in sync with `TOTEM.DISPLAY_NAME` in HCF's `customitems.yml`.

Both rules also require the lore line `to survive one fatal hit` (players can't add lore without commands), so no other item is ever retextured. If you change `TOTEM.LORE`, keep that line or update the rules.

## Download (for server.properties)
Each version is a GitHub release. Point the server at the release asset and set its SHA-1:

```
resource-pack=https://github.com/MandownGG/resourcepack/releases/download/pack-v3/Mandown-pack.zip
resource-pack-hash=ae81fdf8e371bc4dc8111122c01dc67c050f365f
```

Players can also drop the ZIP into their `resourcepacks` folder by hand (useful on 1.7 clients that don't accept server packs).

## Building
The totem sprite is Mojang art, so it isn't committed. The build reads it from a Java 1.21 client JAR:

```powershell
powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21\1.21.jar"
```

This writes `build\Mandown-pack.zip` and prints its SHA-1. The build is reproducible: the same inputs always give the same hash.

## Releasing a new version
1. Change `pack.png` or the build, then rebuild.
2. Create a new release with the next tag (`pack-v2`, `pack-v3`, ...) and attach `Mandown-pack.zip`. Always use a new tag: clients cache packs by URL, so a reused link keeps the old pack.
3. On the server, update `resource-pack=` with the new tag and `resource-pack-hash=` with the printed SHA-1, then restart.
