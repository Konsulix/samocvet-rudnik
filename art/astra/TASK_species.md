# Template — first iteration of a species (free). Copy as TASK_<species>.md and fill the <…>.

# <Species> — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but <species> must be its own
stone, not another one recoloured.

All rules of `TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-<species>`**, report `art/astra/REPORT_<species>.md` (Russian),
kept current after every step. Hard stop **<HH:MM>**; a budget may stop you earlier — most important first, commit
after each step.

## What to build
`godot/scripts/astra/<species>.gd` with `const TITLE := "<Species>"` — a <species> generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as <species>: <what makes it recognisable — habit, optics; not a menu>. For reference only, real <species> occurs
<real colours / rocks> — this is not a limit: go beyond wherever the stone gains from it. The goal: the most beautiful and interesting specimen, a
reward a player is delighted to find. What matters most: **the compositions and the look of the crystals.**

## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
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
  - the find has ground: the slab wider than the crystal group, open rock around the crystals' feet and toward the
    edges (roughly a third of the visible top) — moss, mushrooms and flowers will live there.
  Real localities only for plausibility, not as the target.

## Done when
- 6 seeds that look clearly different and all good; each of your genes and compositions visible at card size;
  `art/astra/final_<species>.png` (6 game cards) + `art/astra/closeup_<species>.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows
  it.
- `astra_time.gd name=<species> seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done.
