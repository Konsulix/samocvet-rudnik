# Fixes after iPhone build 127 (Old Adit species)

A task on branch `astra-fix127` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_fix127.md`. Hard stop 4.5 hours after you start; commit after each item. When done, stop.

The owner played build 127 on the iPhone (your nine Old Adit species through the admin buttons). He loves how it
looks. These are his notes. **Your zone: `godot/scripts/astra/`, `godot/shaders/astra/`.** Do not touch
`specimen_builder.gd`, `spec_view.gd`, `reveal.gd`, `museum.gd`, `admin.gd`, `main.gd`: Claude is changing them in
parallel (life layer for your stones in the game, dust on shaking, a "favourite" button). If an item really needs one
of those files, describe the change in the report instead.

## Items
1. **One name per gene — Phantom.** Alexandrite's "Sun core" is a phantom: its chip must read "Phantom". Check every
   species for other leftovers of the decisions (all phantom variations → "Phantom"; aurora → "Rainbow film NN%";
   dark inclusions → "Dendrite"; straw/needles/pompom → "Tufts").
2. **Living druse is weak.** On a tap only a few small crystals pop up. It must be an *event*, as our old one was: the
   rock cracks with light along lines from where crystals will come out; crystals grow one after another in pulses,
   with faint growth-zone ghosts left inside; the last one is a big crystal, a sweep of light runs up it, a ring. Each
   species its own look of it (its own crystal shape and colour). Make it in the shared module (`common/sprout.gd`).
3. **Sceptre with anomaly (rock crystal):** the anomaly's core is drawn twice — in the head and again in the stem.
   One core only, in the head; the shimmer still covers the whole crystal.
4. **Alexandrite does not change its light on a tap** (in the game, from the admin). Find why (maybe the living druse
   takes the tap, maybe the lamp is only wired in your test path) and make the tap turn the lamp on/off as accepted.
   If the fix is in the game's card code, write exactly what to change in the report.
5. **Gold's companion "Milk quartz" looks plastic** (cloudy grey prisms). The companion must be your own rock crystal
   (`quartz` builder's `companion_piece` or equivalent), sometimes zoned. Chip name: "Quartz".
6. **Living gold** (the wire gold that moves) — its own gene with a chip and a price key, as other own genes.
7. **Colours and varieties are now genes with chips** (owner's new rule): garnet varieties (hessonite, spessartine,
   demantoid, …) and fluorite colours each show a chip with their name. Morion, ametrine, Lagoon bands already do —
   make garnet and fluorite the same way. Check the other species for a colour/variety that is still chip-less.
8. **New common fantasy gene "Planets".** Inside a transparent crystal hangs one tiny body of our Solar System:
   Sun, Mercury, Venus, Earth, Mars, Jupiter, Saturn (with rings), Uranus, Neptune — nine, each recognisable at a
   glance (bands, red spot, rings, ice blue, cloud swirl of Venus, continents of Earth…), glowing softly inside the
   ray of the crystal (refracted, tinted by the stone, never a decal), slowly turning. A shared module under
   `common/` + a shader include; key `planet`, a chip with the body's name ("Saturn"), the body in meta for an
   achievement of nine. Rare: ~2–3% of finds of each transparent species (not metals, not opaque); the Sun rarer.
   Plug it into all transparent Old Adit species (quartz, smoky, amethyst2, fluorite, garnet, calcite, alexandrite).
   Fast `genes(seed)` must agree with the build.

## Done when (then stop)
- `fix127_check.png`: before/after cards for items 1–7 (same seeds), and a sheet of the nine Planets in different
  species (game cards, each body readable).
- `astra_time.gd name=<species> seeds=1-48` for all nine species, no errors; worst build still < 1 s.
- Gene shares over 2000 seeds for the changed species (planet ~2–3%, Sun rarer).
- Report: what you changed per item, where Claude must change game code (if anywhere). Commit.
