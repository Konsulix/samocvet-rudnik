# Enhydro — pockets along the axis too

A very short fix on branch `astra-amethyst`. Rules of `art/astra/TASK.md` hold. A Russian note **"Энгидро: вдоль оси"**
at the top of `art/astra/REPORT_amethyst2.md`. Hard stop 18:30. Commit, then stop.

The owner accepted the enhydro variety, with one remark: the pocket always reads as lying across the crystal. In
`godot/scripts/astra/common/enhydro.gd` the pocket follows a growth plane, slope within ±66° of across the axis, and
never lies along the crystal's axis. In real quartz a long negative crystal along the c-axis is common. In the shared
module let about a third of pockets lie along the axis (within ~20° of it), the rest across at varied slopes as now.
The pocket must stay inside the crystal and the bubble must still react to turning. This is the common module: every
species with enhydro gets it.

## Done when (then stop)
- A sheet `enhydro_axis.png`: 12 enhydro seeds of amethyst in the game card, at least 4 with the pocket along the axis.
- `astra_time.gd name=amethyst2 seeds=1-48`, no errors. Commit.
