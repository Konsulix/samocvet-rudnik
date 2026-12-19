# Fix-up — garnet: enhydro like the fluorite's

A short fix-up, not a round. Rules of `art/astra/TASK.md` hold; this folder, branch `astra-garnet`.

Change **only** the garnet's enhydro (`godot/scripts/astra/garnet.gd` and its shader/helper files). The owner says it
reads as an eye: a round bubble centred in a lens-like hollow. On your fluorite (branch `astra`) you have already solved
this — read your own code there with `git show astra:<path>` (`godot/scripts/astra/fluorite*.gd`,
`godot/shaders/astra/`) and the "Раунд 5д" section of `git show astra:art/astra/REPORT.md` — and bring the same
solution to the garnet: an irregular cavity following the crystal's growth, not round and not centred; a small bubble;
water seen by its meniscus and the light it bends; the bubble travels the cavity as the stone tilts, lags and settles.

Do not touch any other trait. No extra polish loop, no re-checks of what you did not change.

## Done when (then stop)
- `art/astra/enhydro_garnet_fix.png`: three stones with enhydro, each in two orientations, from the game card.
- `astra_time.gd name=garnet seeds=1-48` runs without errors (one run).
- A short Russian note at the top of `art/astra/REPORT_garnet.md`: what changed.
- Commit.
