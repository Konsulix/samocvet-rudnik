# Wave 2 — fix-up 1 (rock crystal)

A short fix-up on branch `astra-quartz`, after the life-bridge fix-up. Rules of `art/astra/TASK.md` and
`TASK_wave2.md` hold. A Russian note **"Вторая волна: правка 1"** at the top of `art/astra/REPORT_quartz.md`. Hard stop
23:30; a budget may stop you earlier — commit after each step. When done, stop.

The owner looked at wave 2 live. Rainbow film, floater and the rest are good. Four points:

1. **One phantom, no separate chlorite phantom.** For the player there is only **Phantom** (key `phantom`), in
   variations: silvery-blue ghosts of former growth, a green chlorite-dusted ghost, a white snowy one, several nested
   ones... The green one is one variation of phantom, not its own gene. Merge `chlorite` into `phantom` on rock
   crystal (key, label, frequency, price), keep the green look as one of its variations, and write in the report how
   the other species should fold their chlorite/ghost variants into `phantom` the same way.
2. **The phantom jumps.** At some angles of the stone its lower edge changes at once — the owner caught two frames of
   the same stone a few degrees apart: the bottom of the white phantom is cut along a different line. Find why (the
   path bound by the exit face or by the rock switching from one plane to another?) and make the phantom's shape
   independent of the view: turning the stone must move it smoothly, never re-cut it. Prove it with a slow turn
   (frames every 2°) on the seeds 18, 27, 31 and the owner's case.
3. **Coral: more colours, less plastic.** Vary the colour by find (reds, corals, pinks, oranges, pale cream, a
   rare violet/blue), uneven within a branch (paler tips, darker roots, spots); a matte, porous, slightly chalky
   surface with polyp pits, not a smooth glossy plastic.
4. **Rainbow film shows its coverage in the gene.** The label carries the share, like "Rainbow film 63%" (rounded to
   whole percent), on the chip and in the callout. Write how the price follows the share.

## Done when (then stop)
- A sheet `wave2_fix1_quartz.png`: phantom variations (incl. the green one), the slow-turn strip for the jump,
  8 corals, 4 rainbow film labels.
- `astra_time.gd name=quartz seeds=1-48`, no errors. Commit.
