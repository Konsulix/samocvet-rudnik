# Two bugs seen on the iPhone

A task on branch `astra-fix128` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_fix128.md` with a before/after sheet `art/astra/fix128_check.png`. Hard stop 1.5 hours after you
start; commit after each item. **Your zone: `godot/scripts/astra/`, `godot/shaders/astra/`.** Do not open Godot
windows other than for your shots.

1. **Bubbles stand in a column** (`art/astra/fix128_bubbles.webp`, a calcite with "Copper lace" and "Bubbles": a
   vertical string of beads on the rock). `common/bubbles.gd` `grow()` takes 40 beads from few `life_spots` and lifts
   each by `rng*0.5*unit` — when there are one or two spots every bead lands on the same x/z, a stack. The old builder
   had the same bug. Make bubbles a loose cluster lying on/just above the rock: different rock points, scattered in
   x/z, a few small ones higher up, never a stack; fewer beads when there are few spots, none if there is no room.
   Check on all species that use it (calcite, quartz cluster, amethyst2, alexandrite, gold, pyrite, garden).
2. **Calcite, atypical habit (the long box-like crystal): the texture jumps at the corners**
   (`art/astra/fix128_calcite.webp`: blocky, pixelated patches flicker near the crystal's corners/edges, inside
   the glass, where the phantom is, and change between frames while the stone turns). Find the cause in the calcite
   shader (a discontinuity at the faces' meeting lines — derivatives, a face id switch, a step count, a mip level,
   NaN…) and fix it so the corners are as calm as the middle. Check the other calcite habits and phantom styles too.
   Show frames of the same stone turning slowly (before / after), zoomed on a corner.
