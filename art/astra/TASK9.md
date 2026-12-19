# Fix-up 9 — shared genes: one mechanism, the look from the species

A short fix-up on branch `astra`. Rules of `art/astra/TASK.md` hold. A Russian note **"Правка 9"** at the top of
`art/astra/REPORT.md`. Hard stop 22:00; a budget may stop you earlier — commit after each step.

The owner looked at task 8 live. The idea stays: each common gene (enhydro, anomaly, druzy, chlorite, limonite, silver)
is ONE shared mechanism. But copied 1:1 the genes look foreign on the other species. Rule from now on: **the gene is
common, its look follows the species.**

## The principle
- A module owns the mechanism: where and how often, the geometry, the physics, how it plugs in, the gene key.
- The look comes from the host: a module takes the body's optics (body colour, absorption, clarity/milkiness, path
  length, depth) and renders **inside the body's ray** — refracted, tinted and softened by the stone — never painted on
  top of it.
- Each species gives a small settings table per gene (tint, density, scale, cavity shape, where it may appear).
- A species may override a gene entirely with its own version when the module does not suit it.

## What to fix
1. **Enhydro reads as a sticker.** On the fluorite the bubble is a white disc with a dark ring drawn over the glass;
   on the garnet the cavity is a pale clear lens stuck on a dark stone. Render the cavity and bubble inside the body's
   ray: refracted, tinted by the stone's colour, softened by depth; a smaller, quieter bubble. Cavity shape per species
   (a cubic negative crystal in fluorite, a dodecahedral one in garnet). On the garnet, enhydro only in clear enough
   stones.
2. **Chlorite.** The fluorite gets back its own chlorite from round 5d (soft, inside, along the growth zones) as its
   override; the garnet keeps the current one.
3. **The others** (anomaly/Eclipse, druzy, limonite, silver): check each on both species for the same "foreign" look
   and tune them with the species settings.

## Done when (then stop)
- `art/astra/shared_r9.png`: each of the six genes on a fluorite and on a garnet, from the game card (enhydro in two
  orientations).
- `astra_time.gd` seeds 1–48 for both species, no errors (one run each).
- Commit. No extra polish loop, no re-checks of what you did not change.
