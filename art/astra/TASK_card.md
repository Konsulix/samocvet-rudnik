# The find card — a new look

You are the art director and the maker here. Branch `claude/astra-card-frame-f1ec8f` (cut from `astra-main`), this
worktree only. A Russian report: `art/astra/REPORT_card.md`.

## The goal
The card a player sees after every find and again in the inventory — hundreds of times. It is the game's main moment
of pleasure. Make it a card one enjoys looking at every single time: an expensive thing, made with love.
**The hero is the stone.** The dressing must not take much attention: at a glance, and on a thumbnail, the stone comes
first.

## What stays: the layout, only that
The name on top, the stone, below it weight, condition, value, then the gene chips, then the buttons (and the close
cross, the heart). They stay where they are and read well on a phone (390×844 pt, 3 px per pt).

## What is yours: everything else
The frame, the info panel, what divides the stone from the panel, the buttons (Sell, Keep and every other button this
card can carry), the cross and heart, the bar under a chip, the halo; material, shape, corners, light, colour.
Paint pictures ($imagegen), write shaders, draw in code — whatever serves it. Today's style (slate, iron, old
brass) may be continued or rethought.

What the owner dislikes today — impressions, not a list of fixes: the frame is flat, without light; the outer rim and
the ribbon have the same thickness, "a frame inside a frame"; a kink where the ribbon meets the side; petty little corner
plates; a grey halo muddies the edge.

## Where it lives
`godot/scripts/screens/reveal.gd` (`stone_card`, `_info_rim`, `rim_path`, `chip`, `thin_close`, `thin_heart`,
`action_row`), `kit.gd`, `kit_box.gd` (frames and buttons), `scripts/autoload/overlay.gd` (`Ov.card`, `_halo`), pictures in
`godot/assets/ui/kit/`; the inventory opens the same card from `museum.gd`.
- The kit's frames and buttons are shared with other screens. If your card needs its own, give it its own; the other
  screens stay as they are in this task.
- `scripts/screens/gene_glow.gd` (a rare gene's chip glows: a gleam along its bar, or a dawn rising from it) was just
  made and approved: it must keep working and sit well on your chip.
- The card's height varies: one or two rows of chips, long gene names, a long stone name, one to three buttons.
- Legendary card effects (`scripts/specimen/card_*.gd`) lie on today's brass. Do not think about them: they will be
  refitted to your card later. Only keep the functions they call existing, so nothing crashes.
- Technical fact: on the iPhone every CanvasItem needs one of our own shaders as its material (`UI._plain` gives the
  plain one to a node without a material by itself); new shaders are files in `godot/shaders`. The game runs at 60 fps
  on a phone.

## See it for real
`"$USERPROFILE/Desktop/godot/Godot_v4.7.2-stable_win64_console.exe" --path godot --resolution 780x1688 res://tests/astra_cards.tscn -- save=cardframe quiet area=1 cards=quartz:23,quartz:23,garnet:1151,aquamarine:39 delay=6 out=<absolute folder>`
(the first card may be caught on the loading screen, so it is listed twice). After new files: `--headless --path godot --import`.
One Godot window at a time. Never use the save without `save=cardframe`. Pictures of the card as it is now are in
`art/astra/card_before/`. Look at your card in full size and shrunk to a thumbnail, beside the old one.

## The budget is small — work so that a cut loses nothing
About 5% of the weekly limit is left and it may end at any moment.
1. Early: one whole new card working in the game, however rough. Commit.
2. Then improve it for as long as it gains, committing after each step that is better than the last.
3. Keep the report current, a few lines. Final sheet: `art/astra/final_card.png`, the three stones, before / after.
Commit messages in Russian. Only commit on this branch; no push, no merge, no stash. When you are satisfied, stop.
Stage your own files by name (no `git add -A`): the import left untracked files here that are not yours.
