// Hand-checked corrections that win over the machine translation.
//
// The cache (.cache/translations.pl.json) is Google Translate output, made one
// string at a time with no idea what the game means: "Party" came out as a
// celebration ("Impreza"), the well you drink from as the interjection ("Cóż"),
// "Inventory" as a list ("Spis"). src/fixes.pl.json holds the reviewed Polish for
// those strings, keyed by the English source, and src/glossary.pl.md the game
// terms it follows. It lives in src/ (tracked and shipped in the patcher package)
// rather than in the cache, so a re-translation or a translations pull can never
// put the old mistakes back.
//
// Each fix passes the same markup check as a cached translation (placeholders,
// tags, link keys, % count, edge spaces); one that does not is skipped with a
// warning, so a bad fix can only leave the old Polish, never break a file.
import * as fs from 'fs/promises';
import * as path from 'path';
import { cacheEntryHealthy, preserveEdges } from './translate.mjs';

export const FIXES_FILE = path.join(import.meta.dirname, 'fixes.pl.json');

export async function loadFixes(file = FIXES_FILE) {
  try { return JSON.parse(await fs.readFile(file, 'utf8')); }
  catch (e) { if (e.code === 'ENOENT') return {}; throw e; }
}

// Overwrite map entries (English -> Polish) with their fixes. Returns counts.
export function applyFixes(map, fixes) {
  let applied = 0, rejected = 0;
  for (const [en, pl] of Object.entries(fixes)) {
    if (!map.has(en)) continue; // not in this game version
    // A straight quote ends a string in a stat-description file, so a fix may only
    // use one where the English has one too (a table string: search help tells
    // players to type "phrase" in straight quotes). csd.mjs guards its own output.
    if (!cacheEntryHealthy(en, pl) || (pl.includes('"') && !en.includes('"'))) { rejected++; console.warn(`  fix skipped (markup): ${JSON.stringify(en).slice(0, 80)}`); continue; }
    map.set(en, preserveEdges(en, pl));
    applied++;
  }
  return { applied, rejected };
}
