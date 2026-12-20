# Enhydro — the bubble must react in upright pockets too

A very short fix on branch `astra-amethyst`. Rules of `art/astra/TASK.md` hold. A Russian note **"Энгидро: пузырёк
в вертикальной полости"** at the top of `art/astra/REPORT_amethyst2.md`. Hard stop 2 hours after you start. Commit,
then stop.

The owner: in pockets along the crystal's axis the bubble hardly reacts to moving the stone. That is physics — the
card mostly turns the stone around the vertical, the pocket stays upright, "up" inside it does not change, so the
bubble sits at the top. But in the game the bubble must feel alive in every pocket.

In the shared `godot/scripts/astra/common/enhydro.gd`: give the bubble inertia from the stone's motion, not only from
gravity — when the stone is turned or flicked, the liquid sloshes: the bubble is pushed along and across the pocket
by the turning speed, wobbles, overshoots and settles back to the top, its shape squashing a little as it moves.
A slow turn — a gentle drift; a flick — a clear run along the pocket and back. Keep it for every pocket direction,
not only upright ones; in across pockets it must not get worse. Cheap, no per-frame rebuild.

## Done when (then stop)
- A short video `enhydro_slosh.mp4` (~8 s): two upright pockets and one across, the stone turned slowly, then flicked.
- `astra_time.gd name=amethyst2 seeds=1-48`, no errors. Commit.
