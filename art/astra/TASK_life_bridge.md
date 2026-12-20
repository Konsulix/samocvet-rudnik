# Our life layer and butterflies on your stones (rock crystal)

A task on branch `astra-quartz`. Rules of `art/astra/TASK.md` hold. A Russian note **"Жизнь на камне"** at the top of
`art/astra/REPORT_quartz.md`. Hard stop 17:30; a budget may stop you earlier — commit after each step. When done, stop.

## What this is
Moss, ferns, flowers, mushrooms, lichen and butterflies are not your genes: they are the game's own common layer,
grown by our generator (`godot/scripts/specimen/`: `specimen_builder.gd`, `spec_plants.gd`, `spec_accents.gd`,
`spec_fungi.gd`, `spec_flora.gd`, `spec_butterfly.gd`). Your stones are built by your code, which knows nothing of that
layer. Your "for game" iteration already gives hooks for it: `life_spots`, `life_area`, the companion slot. To try our
layer on your stones I wrote a rough adapter, `godot/scripts/astra/our_life.gd` (switched on by
`-- astra_life=moss,fern,flies`). The owner looked at it live and it is not good enough:

1. **Builds are far too slow.** In the inventory a stone with the layer took well over 10–20 s; only one of the stack
   finished.
2. **Butterflies fly through your crystals** and **sink deep into the rock**, through its texture. Our flight
   (`spec_butterfly.gd`, class `Fly`: `obst`, `_keep_out`, `perch`, `stand`, `_free_spot`) avoids pieces of a find by
   rounded boxes and lands on perches the builder gives it. On your stones those are wrong or missing.

## The job
Make our layer live properly on your rock crystal. You may rewrite `our_life.gd` entirely, and change
`spec_butterfly.gd` where the flight needs real obstacles — **but our own stones must fly and land exactly as before**
(check: `res://tests/spec_gallery.tscn -- area=0 sp=quartz,amethyst n=2 flies=3` before and after, same picture).
- **Butterflies:** never inside a crystal or the rock, at any moment of flight. Land only on real surfaces (your rock
  where it is free, a crystal face is fine), feet on the surface, not floating, not buried. You know your crystals'
  shapes exactly (they are your convex bodies) — use that rather than boxes where it helps.
- **Plants and moss:** only on free rock from your hooks, rooted in it, nothing hanging in the air, nothing growing
  into a crystal; size in proportion to your stone.
- **Speed:** the whole layer on top of your build within ~150 ms per stone on this PC (measure it), so a stack of 20
  in the inventory fills as fast as without it.
- Keep it general: the same bridge should later serve the other species (smoky, amethyst, gold, alexandrite,
  calcite, pyrite) through the same hooks. Write in the report what a species must give for it.

## Done when (then stop)
- A sheet `life_bridge_quartz.png`: 8 seeds with moss, ferns, flowers, mushrooms and butterflies, card view.
- A video `life_bridge_quartz.mp4` (~10 s) of butterflies flying and landing over two of your stones, and proof no
  butterfly position was inside a crystal or the rock during a 60 s run (a counted check, printed).
- Timing: your build alone vs with the layer, seeds 1–48. The gallery check of our own stones. Commit.
