==========================================================================
  PoE2 Polish Translation — DROP-IN package
==========================================================================

This is the pre-built translation: no Node.js, no .NET, no extra DLLs.
Install.bat puts it into your Path of Exile 2 folder safely.

--------------------------------------------------------------------------
HOW TO INSTALL
--------------------------------------------------------------------------
  1. CLOSE Path of Exile 2 completely.
  2. Unzip this whole archive somewhere (not inside the game folder).
  3. Double-click Install.bat. It finds the game through Steam, then:
       - checks your game is exactly {{BUILD}} and that your
         Bundles2\_.index.bin is that build's original file; if not, it
         stops and changes NOTHING (an index made for another game version
         crashes PoE2 at start-up);
       - backs up your original index as
         Bundles2\_.index.bin.<build>.backup  (then "(1)", "(2)", ... if that
         name is taken);
       - copies the patch in and checks it byte for byte; if anything is
         off, it puts your backup straight back.
  4. Launch the game. In Options, set the game Language to ENGLISH.
     (The patch replaces the English base text with Polish, so "English"
     is what now shows Polish.)

  Manual install (if you prefer): back up Bundles2\_.index.bin, then copy
  the "Bundles2" folder from this package into the game folder, replacing
  files. Only do this on {{BUILD}}.

--------------------------------------------------------------------------
WHAT'S IN HERE
--------------------------------------------------------------------------
  Install.bat / Uninstall.bat      <- install / undo (run these)
  Install-DropIn.ps1, Poe2Install.ps1, patch.json  <- used by the .bat files
  Bundles2\_.index.bin             <- the patched file index
  Bundles2\LibGGPK3\0.bundle.bin   <- the Polish text data
  LootFilter\                      <- loot-filter translator (see below)

Your original game bundles are NOT modified; the index simply points at the
extra Polish data file.

--------------------------------------------------------------------------
LOOT FILTERS  (important!)
--------------------------------------------------------------------------
  Because the game now shows Polish item names, an ENGLISH loot filter no
  longer matches anything (the game compares your filter's BaseType / Class
  text against the Polish names). Convert your filter to Polish first.

  EASIEST: drag your .filter file onto  LootFilter\Translate-Filter.bat
  (the .bat handles PowerShell's "scripts are blocked" setting for you). It
  writes "<YourFilter>.pl.filter" next to the original, translating the
  BaseType / Class values AND the HasExplicitMod affix names (e.g.
  "Hellion's") to the exact Polish the patch uses; everything else (colours,
  sounds, tiers) is unchanged.

  Then copy that .pl.filter into
     Documents\My Games\Path of Exile 2\
  and select it in-game (Options -> UI -> Item Filter).

  (Command-line alternative, if you prefer:
     powershell -ExecutionPolicy Bypass -File Translate-Filter.ps1 -In "YourFilter.filter"
   Keep Translate-Filter.ps1 and filter-dict.pl.json together in the same
   folder.)

  Any values it couldn't translate are listed at the end. Most are harmless:
  base types whose Polish IS the English word stay English in-game too, so
  they still match. Only partial-name rules (e.g. a bare "Rune" meant to catch
  every rune) may need a manual tweak. If it prints a red MOD-rule WARNING,
  read it: an untranslated full affix name on a HasExplicitMod line can make
  the game reject the whole filter, so fix those before using the filter.

--------------------------------------------------------------------------
HOW TO UNDO IT  (or if anything looks broken)
--------------------------------------------------------------------------
  Double-click Uninstall.bat: it restores the newest backup of your game
  version and removes the Polish data.

  Or: Steam -> right-click Path of Exile 2 -> Properties -> Installed Files
  -> "Verify integrity of game files". Steam restores the original index.

--------------------------------------------------------------------------
IMPORTANT — GAME VERSION
--------------------------------------------------------------------------
  This patch is built for ONE specific game version: {{BUILD}}.
  The index must match the exact bundles your install has. After a Path of
  Exile 2 update the index will no longer match and the game may fail to
  start or show errors
  -> Steam normally replaces the index itself when it updates the game, so
  the game simply goes back to English. If it does not start, Verify
  integrity of game files. Then grab a rebuilt drop-in; Install.bat will
  refuse an old one.

  Online (real-money / ladder) play with modified files is at your own
  risk; this only changes display text, but use it on your own judgement.
==========================================================================
