# Mandown resource pack

Legacy pack (pack_format 1) for 1.7.10 and 1.8.9 clients. It retextures the nether star as the Totem of Undying, and the pack icon is the Mandown dragon.

## Download (for server.properties)
Each version is a GitHub release. Point the server at the release asset and set its SHA-1:

```
resource-pack=https://github.com/MandownGG/resourcepack/releases/download/pack-v1/Mandown-pack.zip
resource-pack-hash=d409af7ca095d7ecf86fa942d59a7fd62bbdad53
```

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
