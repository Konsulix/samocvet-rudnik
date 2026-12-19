# Round 6b — garnet: what the game needs from it

The owner went through all your garnet traits and chose what goes into the game: the crystals (form, optics, wear),
all three compositions (Intergrowth, Garnet seam, Crown) and 24 faces as growth variants, the schist/marble rock,
the colours (Spessartine, Hessonite, Demantoid), Horsetail and Amber core. Not taken: Kyanite, Milky quartz, Mica rose
(leave the code, but make them switchable off — a constant is enough). This round adds what the game already has on its
garnets, so nothing is lost when yours replaces them.

Same rules as before (`TASK.md`, `TASK6.md`), this folder, branch `astra-garnet`, report `REPORT_garnet.md` (a section
**"Раунд 6б"** at the top), hard stop 22:00; you may be stopped earlier by a budget — most important first, commit after
each step.

## 1. The game's common crystal genes, in your style
These exist in the game for every crystal species. Make each one yours, at its own chance (5–15 %), visible at card
size, combinable with your traits:
- **druzy** — a coat of tiny sparkling crystals ("sugar") on some faces, mostly the upward ones.
- **chlorite** — green mossy dust inside the glass, on a growth surface, as if the crystal grew over it; it may also
  dust some faces.
- **limonite** — rusty brown stains: from the foot of the crystals, in cracks, along the rock where they touch.
- **anomaly** — a rare whole-stone colour unusual for the species (keep it beautiful, not neon).
- **enhydro** — a sealed cavity inside a clear crystal with water and a gas bubble; the bubble floats to the top as the
  stone is turned (it lives with the stone's orientation, not painted). Only where the glass is clear enough to see it.
- **silver** — thin native-silver seams and threads along the rock's cracks and ridges (garnets love it in the game).

## 2. Hooks for the game (data, not visuals)
`build(seed_v)` may also take an optional second argument `opts: Dictionary` (keep `build(seed_v)` working):
- `opts.integ` (0–100, default 100): the find's condition in the game — 88+ Pristine, 70–87 Fine, 50–69 Chipped,
  below 50 Damaged. Your seed-wear stays, but chips and broken edges grow with damage: Fine — a couple of small
  chips; Chipped — clear chips, a broken corner; Damaged — broken crystals, a piece missing.
- Put on the root:
  - meta `life_spots`: an Array of `[Vector3 position, Vector3 normal]` (in the root's space) — places on the rock
    where moss, small mushrooms, flowers or a resting butterfly could sit: upward-facing pockets and ledges, around
    the crystals' feet and toward the edges, not under crystals; 20–60 of them.
  - meta `companion_slot`: `{pos: Vector3, normal: Vector3, size: float}` — a free spot on the rock where the game may
    place a companion mineral later (for example a smoky quartz group). Leave that spot clear.

## Done when
- `art/astra/genes_garnet_r6b.png`: at least one card each for druzy, chlorite, limonite, anomaly, enhydro (two frames
  of it turned, the bubble moved), silver.
- `art/astra/damage_garnet_r6b.png`: one seed at integ 100 / 80 / 60 / 30.
- `art/astra/hooks_garnet_r6b.png`: a few stones with `life_spots` and `companion_slot` drawn as markers.
- All kept traits still work; build under 1 s worst on seeds 1–48; one more polish loop after you think it's done.
