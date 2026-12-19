# Fix-up 13 — fluorite and garnet: life spots and weight units

A short fix-up on branch `astra`. Rules of `art/astra/TASK.md` hold. A Russian note **"Правка 13"** at the top of
`art/astra/REPORT.md`. Hard stop 21:00; a budget may stop you earlier — commit after each step. Change only what is
listed; one check at the end; no extra polish loop; when done, stop.

We re-ran the game's life layer on your stones after fix-ups 11–12 (adapter `godot/scripts/astra/our_life.gd`, keys
`astra_life=…`, `astra_pack=compact|medium|wide`, `astra_weigh_her`, `astra_tags`; notes and sheets in
`art/astra/life_probe/r12/`). Medium and wide slabs work well. Three things remain:

## 1. Free radius of life spots
The clearance in `life_spots` is capped (≈0.181 on fluorite, ≈0.25 on garnet). A fern needs about 0.25–0.3 (in your
root units): on a compact garnet it ends up in front of the crystal, on medium slabs it hangs over the edge. Report the
true free radius, uncapped (still measured to crystals, carpets, the companion slot and the slab edge).

## 2. Density on compact fluorite
`life_area` on a compact fluorite has only ~168 points (540 elsewhere). Give the compact kinds a dense cover of
whatever open rock they have (~300+ points where the open area allows).

## 3. Weight in model units
The game divides weight by the find's size in the card frame, so a wide slab comes out three times lighter than a
compact one although it holds more stone. Add to the root meta `mass` a field `units`: the find's true mass in fixed
model units (rock volume × rock density + crystal volume × crystal density, no division by size), so that a wider slab
of the same crystals weighs more. Keep the existing fields.

## Done when (then stop)
- One run of `-- astra_tags` and `-- astra_weigh_her` (adapter keys) for both species; the numbers before/after in the
  report (clearance range, life_area counts per kind, `units` for compact/medium/wide of 2 seeds each).
- `astra_time.gd` seeds 1–48 for both species, no errors (one run each). Commit.
