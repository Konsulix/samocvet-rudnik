Общий текст один на все виды, целиком показан на первом. Ниже — поля остальных.

# Siderite — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but siderite must be its own
stone, not another one recoloured.

All rules of `art/astra/TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-proval-siderite`**, report `art/astra/REPORT_siderite.md` (Russian),
kept current after every step.

**Budget: at most 4% of the owner's weekly limit.** `py art/astra/proval/share.py siderite` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% you are stopped from outside. Most important first,
commit after each step.

## What to build
`godot/scripts/astra/siderite.gd` with `const TITLE := "Siderite"` — a siderite generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as siderite: iron carbonate, honey to dark brown, pearly to glassy, with warm light at the thin edges. For reference only, real siderite makes saddle-curved rhombs, blades, balls and nodules cracked inside, blond to bronze and nearly black, often with quartz, pyrite, sphalerite, iridescent where it has weathered. This is not a limit: go beyond wherever the stone gains from it. The goal: the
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
  `art/astra/final_siderite.png` (6 game cards) + `art/astra/closeup_siderite.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows it.
- `astra_time.gd name=siderite seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop.

Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.

---

## Barite
How it is known: heavy spar, glassy to pearly, clear or softly coloured, noticeably heavy for its size.

For reference only: real barite is blue, honey, golden, white, pink or colourless, and makes tablets, crested books, roses, sprays and stalactites, on limestone, sandstone or ore.

## Galena
How it is known: lead ore, blue-grey metal, bright as a mirror on a fresh break and dull with age.

For reference only: real galena makes cubes, octahedra, stepped and skeletal crystals, breaks into little cubes, tarnishes blue and violet, and grows with sphalerite, fluorite, quartz, calcite.

## Sphalerite
How it is known: zinc ore with a resinous to diamond-like fire, ruby-red to honey and black, light deep in the body.

For reference only: real sphalerite is ruby, orange, honey, green or black, makes tetrahedra, twinned and striated crystals, balls and banded crusts, with galena, dolomite, quartz.

## Svalbard Agate
How it is known: banded translucent chalcedony, waxy to glassy, cool in tone, its bands laid down one after another in a hollow of old lava.

For reference only: real agate is blue, grey, white, brown or red, fills gas bubbles and veins, and shows fortification bands, level bands, eyes, moss, tubes, and a hollow heart lined with quartz.

## Fossil Fern
How it is known: a plant of an ancient warm forest kept in stone, every vein and leaflet still to be read.

For reference only: real plant fossils are ferns, ginkgo, dawn redwood, horsetails, in coal film, pyrite, white mica or iron stain on shale, in split nodules, or turned to solid stone.

## Rhodochrosite
How it is known: manganese carbonate, raspberry to pink and cherry red, glassy, with light glowing through its whole body.

For reference only: real rhodochrosite makes glowing rhombs on white quartz and dark ore, dogtooth crystals, balls, and banded pink stalactites that are sawn and polished.
