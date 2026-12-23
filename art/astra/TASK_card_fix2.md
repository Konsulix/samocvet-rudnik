# The find card — fix 2: the buttons

Since your last commit the owner has settled the card, and it is in the code now: your gold frame and rim, the kit's
slate back under the figures, bare cross and heart (no disc, no ring), the old chip bars with notched tails, no lines
between the figures. All of that stays as it is.

**What is left: the buttons.** On the slate they fall out of the card: smooth enamel, a cold blue Cut and a brown Sell
beside dark stone and gold — they look brought from another set. Rework them so that they belong to this card: one
hand made the frame, the slate and the buttons. How — your choice: material, shape, relief, colour, light, press.

What they have to do:
- Sell, Keep, Cut and the others (`Reveal.find_button`: gold, green, dark, ruby) are told apart at a glance; the text,
  the coin and the price read well on a phone; one, two or three in a row, wide or narrow; pressed and disabled seen.
- They invite a tap, yet the stone stays the first thing one sees, on a thumbnail too.
- The buttons of the other screens are not touched.

Rules as in `art/astra/TASK_card.md` (own files by name, Russian commits, no push / merge / stash, one Godot window at a
time). See them on a find (Sell / Keep: `astra_cards.tscn`) and in the inventory (Cut / Sell):
`… --path godot --resolution 585x1266 -- save=cardframe area=1 quiet winsize=1170x2532 screen=stones fill=14 ui=open_n card=1 ui_after=1 after=17 shot=<absolute.png>`.
About 4% of the weekly limit is left. Commit the first whole set early, then improve while it gains; about 30 minutes in
all. Sheet `art/astra/final_card_fix2.png`: before / now, a find and the inventory card. Three lines in `REPORT_card.md`. Stop.
