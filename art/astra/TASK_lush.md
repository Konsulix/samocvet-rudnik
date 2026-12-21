# Life on the rock: moss carpets, big ferns, a living layer

A task on branch `astra-lush` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_lush.md` with a before/after sheet `art/astra/lush_check.png` (same seeds, game card size, and
crops). Hard stop 2.5 hours after you start; commit after each item. Do not open Godot windows other than for shots.

The owner looked at the inventory after your astra-fix129 (groups on ledges) and the new chances (`our_life.gd`
ROLL: moss 40, lichen 30, fern 30, flowers 35, fungi 30, flies 20%; every stone at least one plant). Life still
reads poor. Three notes, all about our life layer on your stones (`our_life.gd`, `life_plants.gd`, `life_moss.gd`,
`life_survey.gd`):

1. **Moss: carpets, not scraps.** He never saw a moss cushion, only small bits. When moss falls it should clothe a
   real share of the rock: thick soft cushions, denser in hollows and on the rock's crown and its shady side,
   thinning at the edges, joined into a carpet rather than scattered islands; it may creep up against the foot of
   the crystals. Our old builder did it (`SpecPlants` cushions / beds) — look at it for the feel.
2. **Ferns: big and spreading.** Now they are a small green tuft. Ours were big spreading bushes whose fronds hung
   over the rock's edge — that is right, not "floating", as long as the roots are in the rock. Size a fern by the
   stone, not by the free room of a ledge; place them on the rim so the fronds can droop over it. Our old fronds
   (`SpecAccents` fronds, `SpecimenBuilder` fern bushes) are the model.
3. **Denser as a whole.** When a kind falls, 2–4 groups of it, not one or two; together the kinds make a living
   layer — moss low, ferns and flowers above it, mushrooms in the hollows and at the moss. Still: no growing into
   crystals, no roots in the air, the find stays the main thing (life frames it, it does not bury it).

Check on all nine species, many seeds, the game's own roll (not forced kinds) and also forced kinds; report counts
before/after per kind, worst build time, and the cost on the phone (triangles / draw calls).
