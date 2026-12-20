# Life bridge — fix-up 3: our real growth code on your rock

A fix-up on branch `astra-quartz`. Rules of `art/astra/TASK.md` and `TASK_life_bridge.md` hold. A Russian note
**"Жизнь на камне: правка 3"** at the top of `art/astra/REPORT_quartz.md`. Hard stop 3 hours after you start; a budget
may stop you earlier — commit after each step. When done, stop.

The owner looked at fix-up 2 live. The bridge lays out pre-baked samples one by one (your report: "the full random
composition of the original generator is not rebuilt on each stone"). That loses what our growth code does, and it
shows:

1. **Flat green patches on the rock** — look like an old moss or lichen decal, not our moss. Remove them; only our
   moss cushions (and our lichen rosettes if lichen is on).
2. **Ferns look squashed, gentians (blue flowers) stretched into threads.** Plants seem scaled unevenly (width by the
   rock, height otherwise). Our models scale only uniformly — one factor on all axes.
3. **No clusters.** Our flowers grow in clumps, our mushrooms in a group round a big one; yours stand alone, scattered.
4. **Mountain violets** by our rules grow many — 4–7 clumps of 3–6 all over the rock; yours come one by one.
5. **Big ferns are gone** (fix-up 2's edge rule threw them out). Our builder puts a big fern bush where the rock is
   wide; if it does not fit it is made smaller, not removed.
6. **Everything grows in front, nothing behind.** The stone turns on the card; life must be all round, not only on
   the side facing the camera.

## The job
Stop baking samples. On your rock, run **our real growth code** — `godot/scripts/specimen/spec_flora.gd` (`SpecFlora.grow`),
`spec_fungi.gd` (`SpecFungi.cluster`), `spec_plants.gd` (moss cushions), the fern bushes and lichen as
`specimen_builder.gd` grows them for the accents — feeding it what our builder feeds it: places on the rock all round
(not only the front), their normals, hollows, the keep-out of your crystals (you know their exact bodies), the find's
scale from the size of the rock. Keep what is already right: nothing over the rim, nothing inside a crystal, our
sizes from fix-ups 1–2 (flowers ×2), butterflies as they are. Speed: my first adapter took ~21 s per stone, mostly in
debug counting, not in growth; with your fast collision checks aim at ≤ ~200 ms per stone for the whole layer.
Keep it general for the other species.

## Done when (then stop)
- A sheet `life_fix3_quartz.png`: 8 seeds, each from front and back (turned 180°), our own quartz with the same life
  for comparison; violets, clumps of flowers and mushrooms, a big fern.
- Overhang count (must stay 0), butterfly collision check (0), timing on 48 seeds. Commit.
