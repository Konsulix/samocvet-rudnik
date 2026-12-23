# The find card — fix 1 (the owner looked at your card)

He likes it: the frame itself, its material, no little corner plates. Keep all that, and everything not named here
(lining, buttons, cross, heart, chip bars, shadow).

Two things change:
1. **The top of the info panel.** The thin wire with its diamond is too slight for him. Bring back the shape the card
   had before you (`git show f021c818:godot/scripts/screens/reveal.gd`, pictures in `art/astra/card_before/`): the
   panel with rounded top corners lapping over the stone, and a full rim round it that grows out of the frame's sides,
   turns the corners and runs across — now in your new gold, with the frame's light and relief. The wire and the
   diamond go. It must read as one piece of metal with the frame: no kink, no seam, no double line where it leaves the
   side, seen at 3 px per pt. The record bookmark tucks under it as before.
2. **The rarity mark under the name.** He likes the line; remove the little cut stone. Just a plain stroke in the
   rarity's colour.

The same rules as in `art/astra/TASK_card.md` (own files by name, Russian commits, no push / merge / stash, one Godot
window). About 4% of the weekly limit is left: do these two things, look at them close (the joints of the rim at
1170x2532) and on a thumbnail, commit, add two lines to `REPORT_card.md`, stop. Sheet `art/astra/final_card_fix1.png`:
the old card / your first / now, on the three stones.
