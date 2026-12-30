# Chalcopyrite — from scratch

## Before anything else: your folder
Model gpt-6.3-astra, effort Persistent. The owner starts this chat himself and will not answer questions: decide yourself, work to the end, then stop.

    py "C:/Users/Максим/Documents/samocvet-rudnik/.claude/worktrees/astra-main/art/astra/minerals/lanes.py" start chalcopyrite

It prints your folder and your branch, made fresh from `astra-main`. **Work only there, whatever folder this chat was opened in**; every path below is
inside it. Run it again if you lose the folder. If it says to stop, stop and tell the owner why. This task goes before any `AGENTS.md` or `CLAUDE.md` rules
about branches, notes, merging and reports: no other branch, no merging, no pushing, no edits outside the four `astra` folders.
Not finished until everything is committed and `py "C:/Users/Максим/Documents/samocvet-rudnik/.claude/worktrees/astra-main/art/astra/minerals/lanes.py" finish chalcopyrite` has said that the folder is free.

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but chalcopyrite must be its own
stone, not another one recoloured.

All rules of `art/astra/TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-minerals-chalcopyrite`**, report `art/astra/REPORT_chalcopyrite.md` (Russian),
kept current after every step.

**Budget: at most 4% of the owner's weekly limit.** `py "C:/Users/Максим/Documents/samocvet-rudnik/.claude/worktrees/astra-main/art/astra/minerals/lanes.py" share chalcopyrite` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% stop at once. Most important first,
commit after each step.

## What to build
`godot/scripts/astra/chalcopyrite.gd` with `const TITLE := "Chalcopyrite"` — a chalcopyrite generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as chalcopyrite: copper ore, deep brass-yellow metal, tarnishing in places to blue, violet, magenta and green while fresh brass still shows. For reference only, real chalcopyrite makes sphenoids that look like tetrahedra, twins, striated and stepped crystals, balls and massive ore, with white quartz, dolomite, dark sphalerite, galena. This is not a limit: go beyond wherever the stone gains from it. The goal: the
most beautiful and interesting specimen, a reward a player is delighted to find. What matters most: **the compositions and the
look of the metal and crystals.**

Among your own genes make **2–3 that are impossible in nature**: impossible in meaning, real in material and light.
These ideas are already taken by other stones of the game, find your own: a sun, moon, eclipse or landscape inside the stone; a stone frozen while shattering; a crystal floating above its base; a spiral or a breaking wave of crystals; an object hanging inside a ring; crystals woven like cloth; wings or feathers; a Möbius loop; grains or drops streaming upward; a flame inside; trembling strings; a bottomless well of shrinking steps; a flower or a rose; lightning; a stone holding a smaller copy of itself; an eye; parts that come apart and join again; living veins or a pulse of blood; a false mirror; frost that grows; an hourglass; an infinity sign.

## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **A stone first.** Clear stone is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the ray — never painted on top. Opaque stone reads as its real material. Highlights are
  face reflections, no starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips);
  near-perfect is rare.
- **The rock matters as much as the stone**, where there is rock, judged by the result:
  - most finds sit on rock, by the seed: on some a lot of it, on some a little; finds with no rock at all are the smaller part;
  - contrast with the stone: 2–3 rock colour types, by the seed;
  - reads as stone on the card and up close: big break planes, a broken underside, fresh break vs weathered crust,
    no wet-plastic or coal surface;
  - never fights the stone: small things smaller, quieter highlights, no loud spots;
  - nothing repeats identically on every find;
  - tied to the stone: it grows from the rock, contact shadows.
  Real localities only for plausibility, not as the target.

## Done when
- 6 seeds that look clearly different and all good; each of your genes and compositions visible at card size;
  `art/astra/final_chalcopyrite.png` (6 game cards) + `art/astra/closeup_chalcopyrite.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows it.
- `astra_time.gd name=chalcopyrite seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop.

Up to two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.
