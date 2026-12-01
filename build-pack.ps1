# Builds the Mandown legacy (1.7.10 / 1.8.9) resource pack.
# The totem sprite is Mojang art, so it is read from an operator-provided Java 1.21 client JAR instead of being committed.
# Usage: powershell -File build-pack.ps1 -ClientJar "$env:APPDATA\.minecraft\versions\1.21\1.21.jar" [-Out build\Mandown-pack.zip]
param(
    [Parameter(Mandatory = $true)][string]$ClientJar,
    [string]$Out
)
# Windows PowerShell 5.1 leaves $PSScriptRoot empty inside param(), so the default is set here.
if (-not $Out) { $Out = Join-Path $PSScriptRoot 'build\Mandown-pack.zip' }
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$source = 'assets/minecraft/textures/item/totem_of_undying.png'
# Both stock 1.7.10 and 1.8.9 resolve this path; the totem's server carrier is NETHER_STAR.
$target = 'assets/minecraft/textures/items/nether_star.png'
# Fixed timestamp so the same inputs give the same ZIP bytes (and SHA-1).
$stamp = [DateTimeOffset]::new(2026, 1, 1, 0, 0, 0, [TimeSpan]::Zero)

$jar = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $ClientJar))
try {
    $sprite = $jar.GetEntry($source)
    if ($null -eq $sprite) { throw "$source not found in $ClientJar (need a 1.21 client JAR)" }
    $ms = New-Object System.IO.MemoryStream
    $s = $sprite.Open(); $s.CopyTo($ms); $s.Close()
    $spriteBytes = $ms.ToArray()
} finally { $jar.Dispose() }

$Out = [System.IO.Path]::GetFullPath($Out)
New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
if (Test-Path $Out) { Remove-Item $Out }

$zip = [System.IO.Compression.ZipFile]::Open($Out, 'Create')
try {
    $files = @(
        @('pack.mcmeta', [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'pack.mcmeta'))),
        # Mandown dragon logo (Mandown_logos\4.png, cropped onto the logo set's dark background), shown in the pack list.
        @('pack.png', [System.IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'pack.png'))),
        @($target, $spriteBytes)
    )
    foreach ($e in $files) {
        $entry = $zip.CreateEntry($e[0], 'Optimal')
        $entry.LastWriteTime = $stamp
        $w = $entry.Open(); $w.Write($e[1], 0, $e[1].Length); $w.Close()
    }
} finally { $zip.Dispose() }

$sha1 = (Get-FileHash -Algorithm SHA1 $Out).Hash.ToLower()
Write-Output "Pack: $Out"
Write-Output "SHA-1: $sha1"
