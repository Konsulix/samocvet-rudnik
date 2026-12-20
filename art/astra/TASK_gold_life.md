# Gold — river gold without rock, and living wire

A short task on branch `astra-gold`. Rules of `art/astra/TASK.md` hold. A Russian note **"Золото: самородок и живая
проволока"** at the top of `art/astra/REPORT_gold.md`. Hard stop 18:30; a budget may stop you earlier — commit after
each step. When done, stop.

The owner looked at gold live: all good. Two wishes.

1. **River gold without rock.** A river nugget is washed out of its rock; it should come as a loose rounded nugget,
   no matrix under it (river-worn, smoothed, a little quartz or dark sand caught in its hollows at most). Same for the
   River eye composition if it is a river nugget. Everything that relied on the rock there (life spots, companion slot,
   rock share, weight) must stay honest: no spots on rock that is not there; the weight is the nugget's.

2. **Living wire gold — a fantasy layer.** Gold in branches (wire gold, and the feather/dendrite gold too) now and then
   comes alive: the branches stir and sway like weed in a current or a creature stretching — slowly, as if waking,
   then settle back still. Every few seconds, irregular; not all branches at once, a wave along them, tips move more
   than roots, roots stay in the rock. It must feel like the metal itself is alive, not like wind on grass and not
   like a rubber toy: gold keeps its weight, a slight heaviness and a settle at the end. Your own ideas welcome (a
   shiver of light running along a waking branch, curling and uncurling tips...). This is the owner's fantasy layer on
   purpose — do not worry about it clashing with legendary effects.
   Cheap: in the vertex shader or by a few transforms, no rebuild per frame, no `get_image()`; shaders under
   `res://shaders`. Read `art/astra/legend-perf.md` (our rules against frame drops on iPhone) first. The tap on the
   card may also wake it, if you like.

Do not change anything else.

## Done when (then stop)
- A sheet `gold_river_wire.png`: 6 river nuggets (before / after) and 6 wire/feather golds.
- A video `gold_wire_alive.mp4` (~10 s) of two wire golds in the game card, waking and settling.
- `astra_time.gd name=gold seeds=1-48`, one run, no errors, and the GPU cost of a living card against a still one.
  Commit.
