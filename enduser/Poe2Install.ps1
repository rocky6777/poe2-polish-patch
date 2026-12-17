# Shared helpers for finding a Path of Exile 2 Steam install. Dot-source it:
#   . (Join-Path $PSScriptRoot 'Poe2Install.ps1')
# Used by install.ps1 (shipped next to it) and the maintainer scripts in the repo
# root, so every script finds the game the same way instead of assuming one drive.

# The game folder: an explicit path, else $env:POE2_DIR, else Steam's own install
# and every library listed in its libraryfolders.vdf, else the usual drive roots.
function Find-Poe2([string]$Explicit) {
  if ($Explicit) { return $Explicit }
  if ($env:POE2_DIR) { return $env:POE2_DIR }
  $roots = @()
  $steam = (Get-ItemProperty 'HKCU:\SOFTWARE\Valve\Steam' -Name SteamPath -ErrorAction SilentlyContinue).SteamPath
  if ($steam) {
    $roots += (Join-Path $steam 'steamapps\common\Path of Exile 2')
    $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
    if (Test-Path $vdf) {
      Select-String -Path $vdf -Pattern '"path"\s+"([^"]+)"' | ForEach-Object {
        $p = $_.Matches[0].Groups[1].Value -replace '\\\\', '\'
        $roots += (Join-Path $p 'steamapps\common\Path of Exile 2')
      }
    }
  }
  $roots += @('C:', 'D:', 'E:', 'F:' | ForEach-Object { "$_\Program Files (x86)\Steam\steamapps\common\Path of Exile 2" })
  foreach ($r in $roots) { if (Test-Path (Join-Path $r 'Bundles2\_.index.bin')) { return $r } }
  throw "Could not find Path of Exile 2. Pass the game folder explicitly (-Poe2Dir '<path to game>') or set `$env:POE2_DIR."
}

# Steam build id of the install (appmanifest_2694490.acf sits two levels up from
# ...\steamapps\common\Path of Exile 2), or $null when it can't be read.
function Get-Poe2Build([string]$Dir) {
  $steamapps = Split-Path (Split-Path $Dir -Parent) -Parent
  $acf = Join-Path $steamapps 'appmanifest_2694490.acf'
  if (-not (Test-Path $acf)) { return $null }
  if ((Get-Content $acf -Raw) -match '"buildid"\s+"(\d+)"') { return $Matches[1] }
  return $null
}
