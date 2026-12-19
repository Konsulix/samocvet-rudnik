# Pyrite вЂ” from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but pyrite must be its own
stone, not another one recoloured.

All rules of `TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-pyrite`**, report `art/astra/REPORT_pyrite.md` (Russian),
kept current after every step. Hard stop **21:20**; a budget may stop you earlier вЂ” most important first, commit
after each step.

## What to build
`godot/scripts/astra/pyrite.gd` with `const TITLE := "Pyrite"` вЂ” a pyrite generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as pyrite: brass-yellow metal вЂ” cubes, pyritohedra (pentagonal dodecahedra), octahedra and their intergrowths, the fine striations of each face running across those of its neighbours, a metallic lustre that lives in reflections. For reference only, real pyrite shows near-perfect cubes sunk in grey marl (NavajГєn), sharp clusters on quartz (Huanzala, Peru), striated pyritohedra (Elba), flat radiating "pyrite suns" in black shale, iridescent tarnish from bronze to blue; it grows with quartz, calcite, sphalerite. Beyond that this is not a limit: go beyond wherever the stone gains from it. The goal: the most beautiful and interesting specimen, a
reward a player is delighted to find. What matters most: **the compositions and the look of the crystals.**

## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it вЂ” a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **Pyrite is the first metal.** Metal is not glass: it has no body colour of its own and no inside вЂ” its look is
  what it reflects. A flat face mirrors a single point of the studio and reads as a flat colour; work out how the
  metal catches the light so it shines and reads as metal on the card and turning in the hand вЂ” never plastic,
  paint or chrome toy. Tarnish, oxidation and fresh vs weathered faces are part of its life.
- The game needs one cluster form (several cubes intergrown on a little rock): a starting gift in the story is always a
  pyrite cluster.
- **A stone first.** Clear crystal is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the crystal's ray вЂ” never painted on top. Highlights are face reflections,
  no starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips); near-perfect is
  rare.
- **The rock matters as much as the crystal**, judged by the result:
  - contrast with the crystal: 2вЂ“3 rock colour types, by the seed;
  - reads as stone on the card and up close: big break planes, a broken underside, fresh break vs weathered crust,
    no wet-plastic or coal surface;
  - never fights the crystal: small things smaller than young crystals, quieter highlights, no loud spots;
  - nothing repeats identically on every stone;
  - tied to the crystal: it grows from the rock, contact shadows;
  - the amount of rock varies by the seed (its own random stream): compact (~20 %, the crystals cover almost the
    whole top вЂ” the crystal reads big on the card), medium (~35 %, open rock around the crystals' feet), wide (~45 %,
    a slab with a generous margin where moss, mushrooms, flowers live). Expose `static func rock_share(seed_v) ->
    {kind, open}` (from the seed alone, without building) and the same as root meta `rock_share`.
  Real localities only for plausibility, not as the target.

## Done when
- 6 seeds that look clearly different and all good; each of your genes and compositions visible at card size;
  `art/astra/final_pyrite.png` (6 game cards) + `art/astra/closeup_pyrite.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows
  it.
- `astra_time.gd name=pyrite seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop вЂ” no optimisation work beyond the limits above.
