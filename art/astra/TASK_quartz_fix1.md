# Rock crystal — fix-up 1

A short fix-up on branch `astra-quartz`. Rules of `art/astra/TASK.md` and `TASK_quartz.md` hold. A Russian note
**"Правка 1"** at the top of `art/astra/REPORT_quartz.md`. Hard stop 22:40; a budget may stop you earlier — commit
after each step. Change only what is listed; one check at the end; when done, stop.

The owner looked at your rock crystal live in the inventory. Everything else is very good and stays as it is.
These four points are not:

1. **Small crystals read as plastic / a toy.** The big ones look right; the young crystals at the feet and the small
   side crystals look moulded: too even, too clean, too alike. Give them the life the big ones have — uneven clarity,
   frosted or etched faces, chipped tips, varied proportions, some milky — so they read as quartz, not as copies.
2. **Gold rutile reads as primitives, just sticks.** Real rutile is hair: very thin, of different lengths and
   thickness, slightly curved or kinked, sometimes in dense sprays, some broken, catching golden light along their
   length inside the glass and fading with depth. Make it hair, not rods.
3. **Sceptre: the head looks nested on the stem**, one crystal stuck into another — the head's lower point hangs
   inside, visible through the stem. In a real sceptre the head overgrows the end of the old stem: the head's base
   sits on the stem, wider, seamless as growth; the old stem tip is at most a faint phantom inside the head.
4. **Fire plume is a bit poor.** Make the iron-oxide inclusions richer: layered plumes and veils at different depths,
   from dark red through rust to golden, with structure, not a flat stain.

Also:
- **Stilbite is not taken:** keep its code, switch it off by a flag (`ENABLE_COMPANIONS = false` or similar), and
  make sure no seed shows it.
- **Rock share:** use the shares compact 20 % / medium 35 % / wide 45 % (as in
  `godot/scripts/astra/common/rock_share.gd` on branch `astra`).

## Done when (then stop)
- Before/after of the same seeds for each point (one sheet), and `final_quartz.png` remade.
- `astra_time.gd name=quartz seeds=1-48`, one run, no errors. Commit.
