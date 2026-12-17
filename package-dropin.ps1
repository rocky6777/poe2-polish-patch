#requires -Version 7
<#
  Builds the DROP-IN package into  dist\PoE2-Polish-DropIn(.zip).

  Unlike package.ps1 (which ships the patcher + cache for the user to apply),
  this ships the already-patched game files plus Install.bat / Uninstall.bat:
  no Node.js, no .NET, no oo2core on the player's machine.

  The game folder is only READ. The patch is applied to a copy of the clean
  index in a scratch folder, so building a release never changes your install.

  PREREQUISITES
    - out\staging is current for this game build:  node src\build.mjs --run
    - The game's Bundles2\_.index.bin is the CLEAN index of this build (Steam ->
      Verify integrity), or pass the clean copy with -CleanIndex.

  The installer refuses to run unless the player's Steam build and clean index
  match patch.json (see enduser\dropin\Install-DropIn.ps1): an index made for
  another build crashes PoE2 at start-up (Languages.dat Buffer Underflow).
#>
param(
  [string]$GameDir,            # default: found via Steam (see enduser\Poe2Install.ps1)
  [string]$CleanIndex,         # default: <game>\Bundles2\_.index.bin
  [string]$Oo2core,            # oo2core dll for ApplyPolish (default: the one next to the built exe)
  [string]$OutDir  = (Join-Path $PSScriptRoot 'dist')
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'enduser\Poe2Install.ps1')
$GameDir = Find-Poe2 $GameDir
$build = Get-Poe2Build $GameDir
if (-not $build) { throw "Can't read the Steam build id for $GameDir." }
if (-not $CleanIndex) { $CleanIndex = Join-Path $GameDir 'Bundles2\_.index.bin' }
if (-not (Test-Path $CleanIndex)) { throw "Clean index not found: $CleanIndex" }

$exe = Get-ChildItem (Join-Path $PSScriptRoot 'ApplyPolish\bin') -Recurse -Filter 'ApplyPolish.exe' | Select-Object -First 1
if (-not $exe) { throw 'ApplyPolish.exe not built (see rebuild.ps1).' }
if ($Oo2core) { Copy-Item $Oo2core (Join-Path $exe.DirectoryName 'oo2core.dll') -Force }

# 1) Apply the staging into a COPY of the clean index.
$work = Join-Path ([IO.Path]::GetTempPath()) "poe2-dropin-$build"
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force (Join-Path $work 'Bundles2') | Out-Null
$workIndex = Join-Path $work 'Bundles2\_.index.bin'
Copy-Item $CleanIndex $workIndex
$baseHash = (Get-FileHash $workIndex -Algorithm SHA256).Hash.ToLowerInvariant()
Write-Host "== Applying out\staging to a copy of the build $build index ==" -ForegroundColor Cyan
& $exe.FullName $workIndex (Join-Path $PSScriptRoot 'out\staging')
if ($LASTEXITCODE -ne 0) { throw "ApplyPolish failed ($LASTEXITCODE)." }
$data = Join-Path $work 'Bundles2\LibGGPK3\0.bundle.bin'
if (-not (Test-Path $data)) { throw 'ApplyPolish wrote no LibGGPK3\0.bundle.bin.' }

# 2) Package: patched files, installer, fingerprints, loot-filter tool, README.
$pkg  = Join-Path $OutDir 'PoE2-Polish-DropIn'
Remove-Item $pkg -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force (Join-Path $pkg 'Bundles2\LibGGPK3') | Out-Null
Copy-Item $workIndex (Join-Path $pkg 'Bundles2\_.index.bin')
Copy-Item $data (Join-Path $pkg 'Bundles2\LibGGPK3\0.bundle.bin')
Copy-Item (Join-Path $PSScriptRoot 'enduser\dropin\*') $pkg
Copy-Item (Join-Path $PSScriptRoot 'enduser\Poe2Install.ps1') $pkg
$sha = { param($f) (Get-FileHash $f -Algorithm SHA256).Hash.ToLowerInvariant() }
[ordered]@{
  build              = $build
  baseIndexSha256    = $baseHash
  patchedIndexSha256 = & $sha (Join-Path $pkg 'Bundles2\_.index.bin')
  dataSha256         = & $sha (Join-Path $pkg 'Bundles2\LibGGPK3\0.bundle.bin')
} | ConvertTo-Json | Set-Content (Join-Path $pkg 'patch.json') -Encoding utf8NoBOM

$readme = Get-Content (Join-Path $PSScriptRoot 'enduser\README-DropIn.txt') -Raw
Set-Content (Join-Path $pkg 'README.txt') $readme.Replace('{{BUILD}}', "Steam build $build") -NoNewline -Encoding utf8

$fdict = Join-Path $PSScriptRoot 'out\filter-dict.pl.json'
if (Test-Path $fdict) {
  $fdir = Join-Path $pkg 'LootFilter'
  New-Item -ItemType Directory -Force $fdir | Out-Null
  Copy-Item (Join-Path $PSScriptRoot 'enduser\Translate-Filter.ps1'), (Join-Path $PSScriptRoot 'enduser\Translate-Filter.bat'), $fdict $fdir
} else {
  Write-Warning "No $fdict - run node src\build.mjs --run to emit it; skipping loot-filter tool."
}
Remove-Item $work -Recurse -Force

# 3) Zip with forward-slash paths (Compress-Archive on Windows PowerShell writes backslashes).
$zip = Join-Path $OutDir 'PoE2-Polish-DropIn.zip'
Remove-Item $zip -Force -ErrorAction SilentlyContinue
Push-Location $pkg
try { & "$env:SystemRoot\System32\tar.exe" -a -cf $zip * } finally { Pop-Location }
if ($LASTEXITCODE -ne 0) { throw "tar failed ($LASTEXITCODE)." }

Write-Host "`nDrop-in package for Steam build ${build}: $zip" -ForegroundColor Green
Write-Host ("Size: {0} MB" -f [math]::Round((Get-Item $zip).Length / 1MB, 1)) -ForegroundColor Green
