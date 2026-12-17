// Markup protection: which parts of a line the translator sees, and that masking
// is lossless. Usage: node test/markup.mjs [lines.json]  (an array of strings, or
// of {en} objects, to round-trip as well)
import * as fs from 'fs';
import { _internal } from '../src/translate.mjs';
const { protect, restore, markupIntact } = _internal;
const shown = (s) => { const { masked, tokens } = protect(s); return masked.replace(/❲(\d+)❳/g, (_, i) => `⟨${tokens[i]}⟩`); };
const cases = [
  // [source, what the translator must see as text (markup in ⟨⟩)]
  ['Location Discovered\n<smaller>{Vaal Ruins}', 'Location Discovered⟨\n⟩⟨<smaller>{⟩Vaal Ruins⟨}⟩'],
  ['I am <i>{not} allowed.', 'I am ⟨<i>{⟩not⟨}⟩ allowed.'],
  ['<red>{Paused: Map unavailable}', '⟨<red>{⟩Paused: Map unavailable⟨}⟩'],
  ['Time Left: <valuedefault>{{{0}}}', 'Time Left: ⟨<valuedefault>{{⟩⟨{0}⟩⟨}}⟩'],
  ['<enchanted>{{Runic Monsters have {0}% chance}}', '⟨<enchanted>{{⟩Runic Monsters have ⟨{0}⟩% chance⟨}}⟩'],
  ['<colour:red>{{{0}%}} ({1}%)', '⟨<colour:red>{{⟩⟨{0}⟩%⟨}}⟩ (⟨{1}⟩%)'],
  ['Hi, I would like to buy your {{ITEM}} in {{LEAGUE}}', 'Hi, I would like to buy your ⟨{{ITEM}}⟩ in ⟨{{LEAGUE}}⟩'],
  ['<smaller>{Open with <N>{<normal>{<<keybind:open_panel>>}}}', '⟨<smaller>{⟩Open with ⟨<N>{⟩⟨<normal>{⟩⟨<<keybind:open_panel>>⟩⟨}}}⟩'],
  ['Use a <currencyitem>{Chaos Orb} on it', 'Use a ⟨<currencyitem>{Chaos Orb}⟩ on it'],
  ["Line {0}: Expected token '{{'", "Line ⟨{0}⟩: Expected token '⟨{{⟩'"],
  ['{0:+d}% to [Fire|Fire] Resistance\\nline', '⟨{0:+d}⟩% to ⟨[Fire|⟩Fire⟨]⟩ Resistance⟨\\n⟩line'],
  ['<continue>Ailith speaks highly of you.', '⟨<continue>⟩Ailith speaks highly of you.'],
];
let fail = 0;
for (const [src, want] of cases) {
  const got = shown(src);
  if (got !== want) { fail++; console.log('FAIL', JSON.stringify(src), '\n  got ', JSON.stringify(got), '\n  want', JSON.stringify(want)); }
}
// A translation that moves the words but keeps every token passes; one that drops
// or alters a token fails.
const ok = (a, b, want) => { if (markupIntact(a, b) !== want) { fail++; console.log('FAIL markupIntact', want, JSON.stringify(b)); } };
ok('<i>{not} allowed', 'mnie <i>{nie} wolno', true);
ok('<i>{not} allowed', 'mnie <i>nie} wolno', false);
ok('Time Left: <valuedefault>{{{0}}}', 'Pozostało: <valuedefault>{{{0}}}', true);
ok('Time Left: <valuedefault>{{{0}}}', 'Pozostało: <valuedefault>{{0}}', false);
ok('buy your {{ITEM}}', 'kupić twój {{PRZEDMIOT}}', false);
ok('Use a <currencyitem>{Chaos Orb}', 'Użyj <currencyitem>{Kula chaosu}', false);
let lines = 0;
if (process.argv[2]) {
  const all = JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).map((x) => (typeof x === 'string' ? x : x.en));
  for (const s of all) {
    const { masked, tokens } = protect(s);
    // A bare [Key] link comes back as [Key|Key] so its display half can be translated.
    const want = s.replace(/\[([^\]|]+)\]/g, '[$1|$1]');
    if (restore(masked, tokens) !== want || !markupIntact(s, s)) { fail++; if (fail < 10) console.log('ROUND-TRIP FAIL', JSON.stringify(s).slice(0, 160)); }
    lines++;
  }
}
console.log(fail ? `${fail} FAILED` : `markup: ${cases.length} cases pass${lines ? `, ${lines.toLocaleString()} lines round-trip` : ''}`);
process.exit(fail ? 1 : 0);
