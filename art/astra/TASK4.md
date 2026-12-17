# Round 4 — a new species: Fluorite, from scratch

New species, new file, a fresh start. The amethyst is finished: leave it alone (don't edit `amethyst.gd`, Aster Opal
or their shaders). You may read your own earlier code in `godot/scripts/astra/`, `godot/shaders/astra/` and
`art/astra/` and reuse what serves you, but the fluorite must be its own stone, not the amethyst recoloured.

All rules of `TASK.md` hold: the contract, the mobile limits, what you may not read (the game's generator, its shaders,
`CLAUDE.md`, `docs/`), where you may write, commit often, never push. Read `TASK.md` again first. Your tools
(`shot.ps1`, `astra_time.gd`, your own `studio.gd`, `sheet.gd`) are described there and in your `REPORT.md`.

Your usage limit is short (about 30–40 minutes of work per window); the run resumes by itself after each reset until
**07:30**. So work in steps, commit after each, and keep `REPORT.md` current — a Russian section
**"Раунд 4 · флюорит"** at the top — so that stopping at any moment loses nothing.

## What to build
`godot/scripts/astra/fluorite.gd` with `const TITLE := "Fluorite"` — a **fluorite** specimen generator with
**several interesting genes**, the same way as in round 1: the forms, the colours, the genes, the rock, the
presentation are all yours to invent. Fluorite only needs to stay recognisable as fluorite; beyond that, surprise us.
The goal, as before, is **the most beautiful and interesting specimen**, a reward a player is delighted to find —
not realism.

## One lesson from the amethyst (important)
The owner's verdict on your first amethyst: colour and composition were excellent, but the crystal read **too
game-like** — an almost opaque, saturated gem icon with colour painted on it, and star/cross sparkles on edges and
tips. Round 2 fixed it, and that is the level to start from:

- The crystal is **glass**: you see through it what is behind, bent. Its colour lives in the body — deeper where light
  travels farther, paler at thin edges — and whatever is inside (zones, phantoms, veils) is *inside clear glass*, not
  paint on the faces. Clear **and** rich in colour, never washed-out pastel.
- Highlights are reflections on faces: shaped like the face, sliding as the stone turns. No starbursts, no flash
  glints on edges and tips.

## Materials
You may use as raw files (models, textures, `CREDITS.md`) — files only, never the game's code:
`godot/assets/textures/` (rock and other photo scans), `godot/assets/specimen/fungi/`, `godot/assets/specimen/fern3d/`,
`godot/assets/specimen/flora/`. Use them only if they serve your idea; nothing obliges you to grow plants on a fluorite.

## Done when
- 6 seeds that look clearly different and all good; each gene appears on at least one of them and is visible at card
  size; `art/astra/final_fluorite.png` (the 6 card snapshots side by side) + `art/astra/closeup_fluorite.png`.
- `astra_time.gd` with `name=fluorite seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done.
- `REPORT.md` "Раунд 4 · флюорит": the idea, the genes (name, chance, what it changes), what is weak, build times and
  triangles, the final images.
