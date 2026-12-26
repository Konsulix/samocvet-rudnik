Общий текст один на все виды, целиком показан на первом. Ниже — поля остальных.

# Haüyne — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but haüyne must be its own
stone, not another one recoloured.

All rules of `art/astra/TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-fire-hauyne`**, report `art/astra/REPORT_hauyne.md` (Russian),
kept current after every step.

**Budget: at most 4% of the owner's weekly limit.** `py art/astra/fire/share.py hauyne` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% you are stopped from outside. Most important first,
commit after each step.

## What to build
`godot/scripts/astra/hauyne.gd` with `const TITLE := "Haüyne"` — a haüyne generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as haüyne: a rare gem of volcanoes, electric to deep sea blue, glassy, with light burning inside like a blue flame. For reference only, real haüyne is blue, sometimes white, green or yellow, and sits as small rounded grains and dodecahedra in pale pumice and dark lava of Vesuvius and the Eifel, with sanidine, mica, augite. This is not a limit: go beyond wherever the stone gains from it. The goal: the
most beautiful and interesting specimen, a reward a player is delighted to find. What matters most: **the compositions and the
look of the crystals.**

Among your own genes make **2–3 that are impossible in nature**: impossible in meaning, real in material and light.
These ideas are already taken by other stones of the game, find your own: a sun, moon or landscape inside the stone; a stone frozen while shattering; a crystal floating above its base; a spiral or a breaking wave of crystals; an object hanging inside a ring.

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
  `art/astra/final_hauyne.png` (6 game cards) + `art/astra/closeup_hauyne.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows it.
- `astra_time.gd name=hauyne seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop.

Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.

---
