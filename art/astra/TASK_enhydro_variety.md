# Enhydro — more variety (prototype on amethyst)

A short task on branch `astra-amethyst`. Rules of `art/astra/TASK.md` hold. A Russian note **"Энгидро: разнообразие"**
at the top of `art/astra/REPORT_amethyst2.md`. Hard stop 17:30; a budget may stop you earlier — commit after each
step. When done, stop.

The owner looked at amethyst live: all good. One wish about **enhydro**: it is always the same thing — one long
"sausage" pocket lying at the same slant across the crystal. On a stack of finds it repeats and gives itself away.
Add variety, a little — it must stay a recognisable enhydro (a liquid pocket with a gas bubble that moves when the
stone turns), never a toy.

Ideas, yours to choose and to go beyond:
- **Shape:** a long negative crystal, a short fat one, a flat lens, a bent or branching channel, a rounded drop,
  a pocket with a ragged healed edge.
- **Place and lie:** any direction in the crystal (along the axis, across it, along a face, receding in depth),
  near the tip or deep near the root; not always the same slant.
- **Count:** sometimes two or three pockets of different sizes, now and then a trail of tiny ones beside a big one.
- **Inside:** bubble size relative to the pocket, now and then a second bubble or a tiny daughter crystal (a salt
  cube) lying in the liquid, now and then a slightly tinted liquid.
- Rarer variants rarer; most finds keep a clear, readable single pocket.

Enhydro is a **common gene**: put the variety in the shared module `godot/scripts/astra/common/enhydro.gd` (and its
shader part), not in amethyst only, so every species that has enhydro gets it. Keep its cost: no build slower than
now by more than ~10%, the bubble must still react to turning the card. Say in the report what each species gets
for free and what it must add.

## Done when (then stop)
- A sheet `enhydro_variety.png`: 12 enhydro seeds of amethyst in the game card, plus a close-up row of 6, and the
  same 6 before.
- `astra_time.gd name=amethyst2 seeds=1-48`, one run, no errors. Commit.
