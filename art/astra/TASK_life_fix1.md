# Life bridge — fix-up 1

A short fix-up on branch `astra-quartz`, after your wave-2 task. Rules of `art/astra/TASK.md` and
`TASK_life_bridge.md` hold. A Russian note **"Жизнь на камне: правка 1"** at the top of `art/astra/REPORT_quartz.md`.
Hard stop 23:30; a budget may stop you earlier — commit after each step. When done, stop.

The owner looked at the bridge live. Speed and no-collision are good; three points:

1. **Everything is too small.** Mushrooms, flowers, likely ferns too, read as crumbs on your stones. They must have
   the size they have on our own stones of the same card size: measure ours (`res://tests/spec_gallery.tscn`
   with `acc=mushrooms`, `acc=flowers`, `acc=fronds` on our quartz/amethyst, `shroom=`, `flora=`), compare the height
   of a mushroom/flower/fern against the find's height on the card, and match it on yours. Show both side by side.
2. **The moss is not ours.** Use our moss exactly (`godot/scripts/specimen/spec_plants.gd`: the moss cushions with
   grass, as `SpecimenBuilder` grows it for the `moss` trait and for moss accents), on your free rock — not a
   substitute.
3. **Butterflies land only on crystals, never on the rock.** On our stones they land mostly on the rock and the plants
   (flowers, mushroom caps, moss), sometimes on a crystal. Do the same: most landings on free rock and on the plants,
   some on open crystal faces. Still never inside anything, feet on the surface.

## Done when (then stop)
- A sheet `life_fix1_quartz.png`: our stone vs your stone with the same life (sizes), 6 of your seeds with moss,
  mushrooms, flowers, ferns, butterflies.
- Landing count over a 60 s run: share on rock / plants / crystals, zero collisions.
- `astra_time.gd name=quartz seeds=1-48`, no errors. Commit.
