# Fix-up 10 — enhydro: bring the cavity back, fix only the bubble

A short fix-up on branch `astra`. Rules of `art/astra/TASK.md` hold. A Russian note **"Правка 10"** at the top of
`art/astra/REPORT.md`. Hard stop 22:00; a budget may stop you earlier — commit after each step.

In fix-up 9 the enhydro module was rewritten (commit `d711b7e2`) and the cavity disappeared: in a light fluorite the
new cubic cavity is indistinguishable from the glass around it. The owner liked the cavity body of round 5d / task 8
("the enhydro body is done excellently") — that is what must come back.

## Do
1. **The cavity body exactly as in task 8** (the flat faceted slit from round 5d: uneven cuts, refraction on both
   walls) — restore it from the commit before `d711b7e2`. Do not redesign it. On the garnet the same slit, tinted by
   the stone's colour so it does not read as a pale lens on a dark stone; only in clear enough garnets.
2. **Change only the bubble**: rendered inside the body's ray (refracted, tinted by the stone in front of it), smaller
   and calmer than in task 8, but clearly visible when the stone is turned — neither a sticker (task 8) nor invisible
   (fix 9).
3. Do not touch the other genes.

## Done when (then stop)
- `art/astra/enhydro_r10.png`: three stones of each species, each in two orientations, from the game card; next to it
  the same stones from task 8 (`git show` the old build or old images) for comparison.
- `astra_time.gd` seeds 1–48 for both species, no errors (one run each). Commit. No extra polish loop.
