# Native gold — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but gold must be its own
stone, not another one recoloured.

All rules of `TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-gold`**, report `art/astra/REPORT_gold.md` (Russian),
kept current after every step. Hard stop **1 h 45 min after you start** (note the start time in the report); a budget may stop you earlier — most important first, commit
after each step.

## What to build
`godot/scripts/astra/gold.gd` with `const TITLE := "Native Gold"` — a native gold generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as native gold: a soft, heavy, warm yellow metal that grows as leaves, wires, branching crystalline dendrites, rare octahedra and their skeletons, and that sits in milky quartz veins or lies as worn nuggets. For reference only, real gold shows crystalline leaf and wire gold (Eagle's Nest, California; Venezuela), gold in quartz (Mother Lode; the Urals, Berezovsk), water-worn nuggets from placers, often with iron-stained quartz, pyrite, arsenopyrite. Beyond that this is not a limit: go beyond wherever the stone gains from it. The goal: the most beautiful and interesting specimen, a
reward a player is delighted to find. What matters most: **the compositions and the look of the crystals.**

## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **Gold is a metal, like the pyrite before it.** Metal is not glass: no body colour of its own, no inside — its
  look is what it reflects. A flat face mirrors a single point of the studio and reads as a flat colour; work out how
  the metal catches the light so it shines and reads as gold on the card and turning in the hand — never plastic,
  brass paint or a chrome toy. Gold is softer and warmer than pyrite: rounded, hackly, worn surfaces next to bright
  crystal faces; it must never read as pyrite or brass.
- In the game gold so far comes in a quartz vein and as a nugget. This is not a requirement: if your best forms are
  different, that is fine — just say in the report which of them is closest to a vein or a nugget.
- **A stone first.** Clear crystal is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the crystal's ray — never painted on top. Highlights are face reflections,
  no starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips); near-perfect is
  rare.
- **The rock matters as much as the crystal**, judged by the result:
  - contrast with the crystal: 2–3 rock colour types, by the seed;
  - reads as stone on the card and up close: big break planes, a broken underside, fresh break vs weathered crust,
    no wet-plastic or coal surface;
  - never fights the crystal: small things smaller than young crystals, quieter highlights, no loud spots;
  - nothing repeats identically on every stone;
  - tied to the crystal: it grows from the rock, contact shadows;
  - the amount of rock varies by the seed (its own random stream): compact (~20 %, the crystals cover almost the
    whole top — the crystal reads big on the card), medium (~35 %, open rock around the crystals' feet), wide (~45 %,
    a slab with a generous margin where moss, mushrooms, flowers live). Expose `static func rock_share(seed_v) ->
    {kind, open}` (from the seed alone, without building) and the same as root meta `rock_share`.
  Real localities only for plausibility, not as the target.

## Done when
- 6 seeds that look clearly different and all good; each of your genes and compositions visible at card size;
  `art/astra/final_gold.png` (6 game cards) + `art/astra/closeup_gold.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows
  it.
- `astra_time.gd name=gold seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop — no optimisation work beyond the limits above.
