# Skulls — iteration 5: the other crystal species

Same branch `astra-skulls`, same rules as `TASK_skulls.md` … `TASK_skulls4.md` (re-read the first for what must stay
and what not to touch). Report: add a section "Итерация 5" to `art/astra/REPORT_skulls.md` with the start time, keep it
current. **Hard stop 3 hours after you start** — take the time you need, this is a big step; commit after each
species. When done, stop.

The owner accepted the skulls with amethyst: bone kinds, the halo out of the vault, the break bed at every crystal's
foot, crystal teeth, marrow pulse, inner tide, the jaw druse, the birds, and the feathers as they are now (do not
touch feathers). Keep all of it working for every species below.

## The task: `opts.mineral` for all your Old Adit species
Make the skull grow crystals of each of your other species, from their own builders, glass and colour (use them; if
you need a variant, an option that leaves the species itself unchanged):
`quartz`, `smoky`, `fluorite`, `garnet`, `gold`, `alexandrite`, `calcite`, `pyrite` (and `amethyst2` as now).

**Each species grows out of bone in its own way** — not the amethyst recipe with another material. Think of how that
crystal grows and what bone would do with it. Suggestions only, your call:
- quartz / smoky — long clear points, a sceptre crown, a smoky skull darker inside; clear glass that shows the bone
  through it, bent;
- fluorite — cubes and octahedra nested in the sockets and the cranial vault, colour zones, a cube that grew around a
  tooth;
- garnet — dodecahedra grown *inside* the bone as grains in a matrix (like garnet in schist), bursting through the
  surface; a skull studded rather than crowned;
- gold — not crystals as such: wire, leaf and dendrite gold filling the sutures and cracks, a gold vein along the
  break bed, gold nuggets in the sockets; it must read as native gold, never as paint;
- alexandrite — trillings, and the lamp colour change on tap as on your alexandrite;
- calcite — scalenohedra and dogtooth fringes, a rhomb of Iceland spar doubling the bone behind it;
- pyrite — cubes and pyritohedra, a pyritised bone (brassy, striated) where the cubes grow from, a pyrite sun on the
  flat of the skull.
Each species may also bring **1–2 own skull genes** (real or fantasy; mark them; shares ≤ ~10%) — what that mineral
does to a skull that no other can.

## Game side
- `opts.mineral` rolls from the seed when unset (equal shares is fine for now — in the game the find's species will
  decide); `genes(seed, opts)` returns it; the chip names the species ("Fluorite", "Garnet"…).
- Wrappers for snapshots: `skull_<beast>_<mineral>.gd` as you need (or one wrapper per mineral reading a fixed beast).
- Achievement genes stay as they are (beast, skin, feather_pal/feather_k, maw).

## Done when (then stop)
- `art/astra/skulls5_species.png`: for **each** of the 9 species — human, wolf and one more beast of your choice
  (deer, raven, triceratops, ram, alligator…), different finds; gold skins and metal bones on some (contrast matters:
  gold crystals on a gold skull read poorly — choose).
- `art/astra/skulls5_genes.png`: each species' own skull genes (2 seeds each), alexandrite in day and lamp light, one
  species in the four conditions.
- Report: per species — how it grows from bone, its genes with shares over 2000 seeds (`genes()`), what is weak.
- `astra_time.gd` on human and wolf wrappers for every species, seeds 1–12, no errors; worst build < 1 s,
  < 200k triangles.
- One more polishing round after you think it is done. Commit. Then stop.
