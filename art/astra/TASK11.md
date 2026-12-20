# Fix-up 11 — fluorite and garnet: open rock, weight, life spots

A short fix-up on branch `astra`. Rules of `art/astra/TASK.md` hold. A Russian note **"Правка 11"** at the top of
`art/astra/REPORT.md`. Hard stop 22:00; a budget may stop you earlier — commit after each step. Change only what is
listed; one check at the end; no extra polish loop; when done, stop.

We plugged the game's life layer (moss, ferns, flowers, mushrooms, butterflies) and the game's weight into your stones
(probe: `godot/scripts/astra/our_life.gd`, keys `astra_life=…`, `astra_spots`, `astra_weigh`; notes in
`art/astra/life_probe/`). Findings:

## 1. More open rock around the crystals (main point)
The crystals cover almost the whole top of the rock; the slab is only a stand. The owner wants the find to have
ground: a slab wider than the crystal group, free rock around the crystals' feet and toward the edges where moss,
mushrooms and flowers live — roughly at least a third of the visible top of the slab open. **Do not change the
compositions, the crystals or their looks** — give them more rock around.

## 2. Weight
The game weighs a find by its meshes (`SpecimenBuilder.mass_of`): box volume × 0.5 per mesh, rock vs mineral by meta.
Your rock is not marked as rock, all crystals are one welded mesh (its box is the whole cluster), and thin carpets
(druzy, mica, silver) count as solid stone (the garnet's mica box ≈ the whole rock) — garnets come out 2–3× too heavy.
- Mark the rock meshes `set_meta("base", true)`, crystals `set_meta("crystal", true)`, thin carpets
  `set_meta("gene", "<gene id>")`.
- Put the mass on the root: `set_meta("mass", {rock = V_rock × 1.47, min = V_crystals × K, span = the find's largest
  extent})`, V = true volume (sum of tetrahedra over triangles), K = 1.47 fluorite, 2.75 garnet (calibrated on the
  game's own stones). The adapter uses a ready `mass` meta as is.

## 3. Life spots
- Each spot gets a third field, the free radius: `[pos, normal, clearance]` (you have it already in `_floor`), so a
  big plant does not sit where it is cramped.
- Also expose `life_area`: 300–600 points densely covering the open rock (same filters), for moss cushions.
- No spots on top of druzy or silver carpets.
- (Spots behind crystals are fine — the find is turned in the hand.)

## 4. Garnet seam
`Garnet seam` (e.g. seed 4) faces the card with its back: only schist is seen. Turn it so the garnets face the viewer.

## Done when (then stop)
- `art/astra/open_rock_r11.png`: 4 fluorites + 4 garnets before and after (same seeds), cards from the game.
- `-- astra_weigh` run once: weights of both species before/after in the report.
- `astra_time.gd` seeds 1–48 for both species, no errors (one run each). Commit.
