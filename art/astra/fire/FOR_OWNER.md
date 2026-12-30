Общий текст один на все виды, целиком показан на первом. Ниже — поля остальных.

# Sulphur — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but sulphur must be its own
stone, not another one recoloured.

All rules of `art/astra/TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-fire-sulphur`**, report `art/astra/REPORT_sulphur.md` (Russian),
kept current after every step.

**Budget: at most 4% of the owner's weekly limit.** `py art/astra/fire/share.py sulphur` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% you are stopped from outside. Most important first,
commit after each step.

## What to build
`godot/scripts/astra/sulphur.gd` with `const TITLE := "Sulphur"` — a sulphur generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as sulphur: lemon-yellow crystals, glassy to resinous, with light glowing in the body. For reference only, real sulphur runs from pale lemon to honey and amber, clear to milky, and grows as double pyramids, blocky crystals, hoppers, druses, vent crusts, often on limestone or with aragonite, celestine, gypsum. This is not a limit: go beyond wherever the stone gains from it. The goal: the
most beautiful and interesting specimen, a reward a player is delighted to find. What matters most: **the compositions and the
look of the crystals.**

Among your own genes make **2–3 that are impossible in nature**: impossible in meaning, real in material and light.

## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **A stone first.** Clear stone is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the ray — never painted on top. Opaque stone reads as its real material. Highlights are
  face reflections, no starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips);
  near-perfect is rare.
- **The rock matters as much as the stone**, where there is rock, judged by the result:
  - contrast with the stone: 2–3 rock colour types, by the seed;
  - reads as stone on the card and up close: big break planes, a broken underside, fresh break vs weathered crust,
    no wet-plastic or coal surface;
  - never fights the stone: small things smaller, quieter highlights, no loud spots;
  - nothing repeats identically on every find;
  - tied to the stone: it grows from the rock, contact shadows.
  Real localities only for plausibility, not as the target.

## Done when
- 6 seeds that look clearly different and all good; each of your genes and compositions visible at card size;
  `art/astra/final_sulphur.png` (6 game cards) + `art/astra/closeup_sulphur.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows it.
- `astra_time.gd name=sulphur seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop.

Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.

---

## Aragonite
How it is known: a pale carbonate crystal, pearly to glassy, with a soft silky light in the body.

For reference only: real aragonite is white, honey, violet, brown or blue-green; it makes six-sided triplets, radiating stars, needle sprays, coral-like "iron flowers".

## Obsidian
How it is known: natural volcanic glass, dark, with smooth shell-like fractures, see-through where it is thin.

For reference only: real obsidian is black, mahogany, snowflake, silver- or gold-sheened, rainbow-banded, and weathers out of grey perlite as Apache tears.

## Fulgurite
How it is known: the path of a lightning strike frozen into glass, sand outside, melted glass inside.

For reference only: real fulgurites are white, grey, tan, black or green, branching hollow tubes, whole or in pieces, or a glaze on struck rock.

## Olivine
How it is known: olive to yellow-green glass-clear crystals, the gem peridot, born deep in the earth.

For reference only: real olivine fills lava bombs with green grain, grows as single crystals in basalt, and sits like stained glass in iron meteorites.

## Realgar
How it is known: deep red to orange-red crystals, resinous, with red light glowing through them.

For reference only: real realgar grows as short prisms and druses on white calcite or dark rock, with yellow orpiment, and slowly turns to orange-yellow powder in the light.

## Hematite
How it is known: heavy iron ore, steel-grey to black mirror metal, blood-red where it is thin or powdered.

For reference only: real hematite makes iron roses, bright plates, kidney ore, rainbow-tarnished blades, and red stars within quartz.

## Simetite
How it is known: the red amber of Sicily, warm light through its whole thickness, a blue glow on the surface in sunlight.

For reference only: real simetite is wine-red, orange, brown-black, sometimes greenish or blue, in river-worn lumps with a dark cracked crust, now and then with an insect inside.
