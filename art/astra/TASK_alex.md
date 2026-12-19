# Alexandrite — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but alexandrite must be its own
stone, not another one recoloured.

All rules of `TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-alex`**, report `art/astra/REPORT_alex.md` (Russian),
kept current after every step. Hard stop **1 h 45 min after you start** (note the start time in the report); a budget may stop you earlier — most important first, commit
after each step.

## What to build
`godot/scripts/astra/alexandrite.gd` with `const TITLE := "Alexandrite"` — an alexandrite generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as alexandrite: the colour-change chrysoberyl — deep green to bluish green in daylight, raspberry to wine red under warm lamplight; short prisms and, above all, cyclic twins (trillings) with re-entrant angles that look like six-sided plates, often with striations, strong pleochroism, sometimes a cat's eye. For reference only, real alexandrite comes from the Ural emerald mines (Malysheva, Tokovaya, 1830s, named for the tsar) in mica schist with emerald and phenakite, later Sri Lanka and Brazil; most crystals are dark, cloudy and cracked — a clean vivid one is a treasure. Beyond that this is not a limit: go beyond wherever the stone gains from it. The goal: the most beautiful and interesting specimen, a
reward a player is delighted to find. What matters most: **the compositions and the look of the crystals.**

## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **The colour change is the soul of the stone and a game mechanic.** On the card a tap lights a warm lamp: the
  studio goes amber and the stone turns red; another tap brings daylight back. Expose `static func set_lamp(root:
  Node3D, k: float)` (0 = daylight, 1 = lamplight; called every frame while it blends) that changes your materials;
  the lamp light itself is the game's. The red must come from the stone's own nature under that light, not from a
  tint over it; daylight green and lamp red both have to be beautiful. Show both in the sheets (6 cards in daylight +
  the same 6 under the lamp). The game's card does not call `set_lamp` yet: for the lamp sheet, light the studio and
  call it from your own capture tool (you may add a key to `shot.ps1` / your own test scene); we wire the tap later.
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
  `art/astra/final_alex.png` (6 game cards in daylight) + `art/astra/final_alex_lamp.png` (the same under the lamp) + `art/astra/closeup_alex.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows
  it.
- `astra_time.gd name=alexandrite seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop — no optimisation work beyond the limits above.
