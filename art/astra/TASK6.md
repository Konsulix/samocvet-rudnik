# Round 6 — a new species: Garnet, from scratch

New species, new files, a fresh start. Leave everything else alone: do not edit the amethyst, the Aster Opal or the
fluorite (`fluorite*.gd`, their shaders) — another run is working on the fluorite right now in another folder.
You may read your own earlier code in `godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what
serves you, but the garnet must be its own stone, not the amethyst or the fluorite recoloured.

All rules of `TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with two changes:
- you work in this folder on the branch **`astra-garnet`** (not `astra`); never switch branches;
- your report is `art/astra/REPORT_garnet.md` (in Russian), not `REPORT.md`. Keep it current after every step so that
  stopping at any moment loses nothing.
Read `TASK.md` and `TASK4.md` first (your tools: `shot.ps1`, `astra_time.gd`, `studio.gd`, `sheet.gd`).

The run resumes by itself after a usage-limit reset until the hard stop **22:00** (check with `Get-Date`); it may also
be stopped earlier by a budget. Work in steps, most important first, commit after each.

## What to build
`godot/scripts/astra/garnet.gd` with `const TITLE := "Garnet"` — a **garnet** specimen generator with several
interesting genes: forms, colours, rock, presentation are yours to invent. It only has to stay recognisable as garnet
(rhombic dodecahedra and trapezohedra, often embedded in mica schist or sitting on matrix; almandine, pyrope,
spessartine, grossular, andradite/demantoid…). The goal: **the most beautiful and interesting specimen**, a reward a
player is delighted to find.

## Lessons from the owner (important)
- **Not game-like; a stone first.** Not an opaque saturated gem icon with colour painted on. Glass where garnet is
  clear (you see through it, bent; colour deeper where light travels farther), and where garnet is opaque or dark it is
  dark stone with face reflections. No starbursts or flash glints on edges and tips; highlights are reflections shaped
  like the face. Imperfection by the seed: uneven clarity and colour, slightly bowed or etched faces, chipped edges;
  a near-perfect stone is rare.
- **Natural colour, not candy**: deep wine red, brownish red, orange, honey, green — rich but muted, never neon,
  never pastel.
- The matrix and the composition matter as much as the crystal: contrast between stone and crystal, a clear
  silhouette at card size.

## Materials
As raw files only (never the game's code): `godot/assets/textures/` (rock and other photo scans),
`godot/assets/specimen/fungi/`, `godot/assets/specimen/fern3d/`, `godot/assets/specimen/flora/`.

## Done when
- 6 seeds that look clearly different and all good; each gene appears on at least one and is visible at card size;
  `art/astra/final_garnet.png` (6 card snapshots side by side) + `art/astra/closeup_garnet.png`.
- `astra_time.gd` with `name=garnet seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done.
- `REPORT_garnet.md`: the idea, the genes (name, chance, what it changes), what is weak, build times and triangles,
  the final images.
