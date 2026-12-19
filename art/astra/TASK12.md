# Fix-up 12 — fluorite and garnet: how much rock, by the seed

A short fix-up on branch `astra`. Rules of `art/astra/TASK.md` hold. A Russian note **"Правка 12"** at the top of
`art/astra/REPORT.md`. Hard stop 22:00; a budget may stop you earlier — commit after each step. Change only what is
listed; one check at the end; no extra polish loop; when done, stop.

Fix-up 11 widened every slab. The owner liked the ground around the crystals, but the card fits the whole find into
one frame, so every crystal became smaller on screen. He wants variety instead: **the amount of rock varies by the
seed**, from a compact specimen to a piece of landscape.

## Do
1. A rock-share roll per find (its own random stream, so nothing else in the seed shifts), three kinds:
   - **compact** (~35 %): the crystals cover almost the whole top of the rock — as before fix-up 11; the crystal reads
     big on the card;
   - **medium** (~45 %): as fix-up 11 now;
   - **wide** (~20 %): a slab with a generous margin of open rock — moss, mushrooms, flowers will live there.
   Compositions, crystals and their looks do not change; only the rock around them.
2. A static function that tells the kind and the open share **from the seed alone, without building**:
   `static func rock_share(seed_v: int) -> Dictionary` → `{kind = "compact" | "medium" | "wide", open = 0..1}`
   (the expected open fraction of the top). The game rolls genes before building, so it needs this to make genes that
   live on rock (moss, lichen, mushrooms, flowers, ferns, crust, silver) rarer on compact finds and more frequent on
   wide ones. Also put the same on the root as meta `rock_share`.
3. `life_spots`, `life_area`, `companion_slot` and `mass` keep working for all three kinds (fewer spots on compact
   finds is expected).

## Done when (then stop)
- `art/astra/rock_share_r12.png`: for each species, the same 2 seeds forced to compact / medium / wide (a test option
  is fine), plus 4 ordinary seeds as they roll — game cards.
- The share of each kind on seeds 1–4096 for both species (in the report).
- `astra_time.gd` seeds 1–48 for both species, no errors (one run each). Commit.
