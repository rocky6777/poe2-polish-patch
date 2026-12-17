# PoE2 Polish drop-in: safe install and undo. Runs on the Windows PowerShell 5.1
# every Windows has; started by Install.bat / Uninstall.bat next to it.
#
# The drop-in replaces Bundles2\_.index.bin, and an index only fits the exact game
# build it was made from: an old one over a newer game crashes PoE2 at start-up
# ("Failed to create resource Data/Balance/Languages.dat (Buffer Underflow)").
# So before touching anything this checks, against patch.json (written by
# package-dropin.ps1):
#   - Steam's build id of the install equals the build the patch was made for;
#   - the live _.index.bin is that build's clean index (its SHA-256), or this very
#     patch already installed, or an older patch whose clean backup for this build
#     is still here (then that backup is put back first).
# Anything else installs nothing. The clean index is kept as
#   _.index.bin.<build>.backup, _.index.bin.<build>.backup (1), (2), ...
# and the install is checked byte for byte afterwards; if the check fails, the
# backup goes straight back. -Uninstall restores the newest backup of the current
# build and removes the Polish data.
param(
  [switch]$Uninstall,
  [string]$Poe2Dir
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Poe2Install.ps1')

function Say([string]$pl, [string]$en, [string]$color = 'Gray') {
  Write-Host $pl -ForegroundColor $color
  Write-Host "  $en" -ForegroundColor DarkGray
}
function Stop-With([string]$pl, [string]$en) {
  Write-Host ''
  Say "BŁĄD: $pl" "ERROR: $en" 'Red'
  Say 'Nic nie zostało zmienione.' 'Nothing was changed.' 'Red'
  exit 1
}
function Hash([string]$file) { (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash.ToLowerInvariant() }

$game = Find-Poe2 $Poe2Dir
$bundles = Join-Path $game 'Bundles2'
$index = Join-Path $bundles '_.index.bin'
$libDir = Join-Path $bundles 'LibGGPK3'
$build = Get-Poe2Build $game
Say "Gra: $game (Steam build $build)" "Game: $game (Steam build $build)"

if (Get-Process -Name 'PathOfExile*' -ErrorAction SilentlyContinue) {
  Stop-With 'Path of Exile 2 jest uruchomione. Zamknij grę i spróbuj ponownie.' 'Path of Exile 2 is running. Close it and try again.'
}
if (-not $build) {
  Stop-With 'Nie mogę odczytać wersji gry ze Steam (appmanifest_2694490.acf).' "Can't read the game's Steam build (appmanifest_2694490.acf)."
}

# Newest backup of this build whose bytes match $want (any, when $want is empty).
function Find-Backup([string]$want) {
  Get-ChildItem -LiteralPath $bundles -File -Filter "_.index.bin.$build.backup*" |
    Sort-Object LastWriteTime -Descending |
    Where-Object { -not $want -or (Hash $_.FullName) -eq $want } |
    Select-Object -First 1
}
function Restore-Backup($bak) {
  Copy-Item -LiteralPath $bak.FullName -Destination $index -Force
  if (Test-Path -LiteralPath $libDir) { Remove-Item -LiteralPath $libDir -Recurse -Force }
}

# ---------------------------------------------------------------- uninstall
if ($Uninstall) {
  $bak = Find-Backup ''
  if (-not $bak) {
    Stop-With "Brak kopii zapasowej dla wersji gry $build. W Steam: PoE2 -> Właściwości -> Zainstalowane pliki -> Sprawdź spójność plików gry." `
              "No backup for game build $build. In Steam: PoE2 -> Properties -> Installed Files -> Verify integrity of game files."
  }
  Restore-Backup $bak
  Write-Host ''
  Say "Gotowe! Przywrócono $($bak.Name). Gra jest znowu po angielsku." "Done! Restored $($bak.Name). The game is back to English." 'Green'
  exit 0
}

# ---------------------------------------------------------------- install
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'patch.json') -Raw | ConvertFrom-Json
$newIndex = Join-Path $PSScriptRoot 'Bundles2\_.index.bin'
$newData = Join-Path $PSScriptRoot 'Bundles2\LibGGPK3\0.bundle.bin'
if (-not (Test-Path -LiteralPath $newIndex) -or -not (Test-Path -LiteralPath $newData)) {
  Stop-With 'Brakuje plików łatki. Rozpakuj całe archiwum i uruchom Install.bat z rozpakowanego folderu.' 'Patch files are missing. Unzip the whole archive and run Install.bat from the unzipped folder.'
}
if ($build -ne [string]$manifest.build) {
  Stop-With "Ta łatka jest dla wersji gry $($manifest.build), a masz $build (gra dostała aktualizację). Pobierz nowsze wydanie: https://github.com/Ancez/poe2-polish-patch/releases" `
            "This patch is for game build $($manifest.build), but you have $build (the game was updated). Get a newer release: https://github.com/Ancez/poe2-polish-patch/releases"
}

$live = Hash $index
if ($live -eq $manifest.patchedIndexSha256 -and (Test-Path -LiteralPath (Join-Path $libDir '0.bundle.bin')) -and
    (Hash (Join-Path $libDir '0.bundle.bin')) -eq $manifest.dataSha256) {
  Say 'Ta łatka jest już zainstalowana.' 'This patch is already installed.' 'Green'
  exit 0
}
if ($live -ne $manifest.baseIndexSha256 -and $live -ne $manifest.patchedIndexSha256) {
  # Not the clean index: an older patch, most likely. Put this build's clean backup back if we have one.
  $clean = Find-Backup $manifest.baseIndexSha256
  if (-not $clean) {
    Stop-With 'Twój plik Bundles2\_.index.bin nie jest oryginalnym plikiem tej wersji gry (może stara łatka?). W Steam: PoE2 -> Właściwości -> Zainstalowane pliki -> Sprawdź spójność plików gry, potem uruchom Install.bat ponownie.' `
              'Your Bundles2\_.index.bin is not the original file for this game build (an old patch?). In Steam: PoE2 -> Properties -> Installed Files -> Verify integrity of game files, then run Install.bat again.'
  }
  Say "Wykryto starą łatkę; przywracam oryginał z $($clean.Name)." "Found an old patch; restoring the original from $($clean.Name)." 'Yellow'
  Restore-Backup $clean
  $live = $manifest.baseIndexSha256
}

# Back up the clean index, numbered: .backup, .backup (1), .backup (2), ...
if ($live -eq $manifest.baseIndexSha256 -and -not (Find-Backup $manifest.baseIndexSha256)) {
  $name = "_.index.bin.$build.backup"; $n = 0
  while (Test-Path -LiteralPath (Join-Path $bundles $name)) { $n++; $name = "_.index.bin.$build.backup ($n)" }
  $bakPath = Join-Path $bundles $name
  Copy-Item -LiteralPath $index -Destination $bakPath
  if ((Hash $bakPath) -ne $manifest.baseIndexSha256) {
    Remove-Item -LiteralPath $bakPath -Force
    Stop-With 'Nie udało się zrobić kopii zapasowej (brak miejsca na dysku?).' 'Could not make the backup (disk full?).'
  }
  Say "Kopia zapasowa: Bundles2\$name" "Backup: Bundles2\$name"
}
$bak = Find-Backup $manifest.baseIndexSha256

# Install, then check every byte; any failure puts the backup straight back.
try {
  New-Item -ItemType Directory -Force -Path $libDir | Out-Null
  Copy-Item -LiteralPath $newData -Destination (Join-Path $libDir '0.bundle.bin') -Force
  Copy-Item -LiteralPath $newIndex -Destination $index -Force
  if ((Hash $index) -ne $manifest.patchedIndexSha256 -or (Hash (Join-Path $libDir '0.bundle.bin')) -ne $manifest.dataSha256) {
    throw 'the copied files do not match the patch'
  }
} catch {
  if ($bak) { Restore-Backup $bak }
  Write-Host ''
  Say "BŁĄD przy instalacji: $($_.Exception.Message). Przywrócono oryginał." "ERROR while installing: $($_.Exception.Message). The original was restored." 'Red'
  exit 1
}

Write-Host ''
Say 'Gotowe! Uruchom PoE2 -> Opcje -> Język -> English. Angielski pokazuje teraz polski tekst.' 'Done! Launch PoE2 -> Options -> Language -> English. English now shows Polish.' 'Green'
Say 'Cofnięcie: uruchom Uninstall.bat.' 'To undo: run Uninstall.bat.'
