# What the crystal kept inside lives on in the gem — a trial: the horsetail

Branch `claude/astra-gem-genes-a2f26d`, this worktree. Rules of `art/astra/TASK.md` hold where they apply. No Godot
windows but your shots. **TIME LIMIT: 50 minutes from your start** (write the start time at the top of the report); at
+38 min stop improving and make the deliverables. The week's quota is nearly gone: be economical — few, well-chosen
shots, no long explorations, commit after each step so nothing is lost if you are cut off.

## Why
Today the wheel wipes out everything special: cut six demantoids with a Horsetail and you get six identical green
brilliants. So the player is sorry to cut a rare stone. The owner wants the gem to keep what was **inside** the
crystal: cutting becomes a choice, and the gem becomes personal — *this* one, from *that* crystal.

## The goal
**A demantoid brilliant with its Horsetail that a player would cut the stone for.** They open the card on a phone, and
at the first glance through the table there is the golden plume — recognised as the very thing they saw in the rough —
alive as the gem turns, deep in the green glass, among the fire. In real gemmology a fine horsetail makes a demantoid
dearer, not worse; that is the feeling: a treasure held inside, not a flaw and not a sticker.

The hard part, and the reason it is yours: facets shatter whatever is behind them. The plume must stay readable as one
plume and not crumble into golden noise, and still belong to the faceted body — the gem must keep its fire and must
not turn into a glass ball with a decal. How to win that is your call.

Dislikes: plastic, icons, decals on the surface, a dirty or cloudy gem, noise of golden crumbs, a gem darker or duller
than without the gene.

Make it **a general way to put an inclusion inside a faceted body**, not a one-off: the next genes (Rutile, Phantom,
Trapiche, Enhydro, Iris veil, looms…) should come cheaply, each with its own look. **If and only if** the horsetail
reads well and at least 12 minutes are left, add **Rutile in rock crystal** as the second proof. No other genes.

## What is there
- The gem: `godot/shaders/gem_carve.gdshader` (yours, round V), `godot/scripts/specimen/spec_gem.gd` `_build_carved`;
  the same material at the wheel, `godot/scripts/screens/lapidary.gd`.
- The rough's plume: `godot/scripts/astra/garnet.gd` (`Interior.HORSETAIL`, `inclusion_frame`), `horsetail()` in
  `godot/shaders/astra/garnet.gdshader`, `godot/assets/astra/garnet_fibres.png`. Rutile: `common/rutile.*`.
- **Game side is wired already (mine)**: `godot/scripts/astra/gem_inside.gd` is a stub — `KEYS` (which genes show in a gem
  now), `dress()` (sets up the material), `marks()` (where the card's callout points). Fill it; change its inside freely,
  keep the three names and their arguments. It is called by the card and by the wheel, so the plume also shows up through
  the first window ground. Two stones with different seeds should have plumes of their own (use the stone's seed, and
  what its rough had, if it helps recognition).
- The cut's axes: `turn * UP` is the table's normal, `centre` the gem's middle, `size` its scale. All six cuts exist
  (`GemCuts.LIST`); polish the brilliant, but do not break the others.

## Must hold
- A gem **without** inclusions stays as it is to the pixel, and does not get noticeably dearer to draw. Check:
  `… res://tests/gem_genes.tscn -- save=gg quiet plain stones=garnet:481,garnet:12,quartz:82,quartz:7 px=640 out=<abs folder>`
  then `python art/gem_genes/same.py art/gem_genes/plain_before <that folder>` → max 0.
- iPhone (Metal): no NaN — no `normalize(0)`, no `pow` of a negative base. Quality first; only measure and report the cost.
- Do not touch prices, saves, awards, the lapidary's rules or interface.

## Your shots
`godot --path godot --resolution 585x1266 res://tests/gem_genes.tscn -- save=gg quiet stones=garnet:481,garnet:624,garnet:263 px=640 out=<abs folder>`
gives a row per stone: rough | gem now | gem with its genes. `cards` adds the real game cards at phone size, `spin=N` a
turn, `cut=<id>`, `yaw= pitch=`. (~30 s a run; `quartz:82,quartz:93` have Rutile.) Judge at the card's size first.

## Deliver, then stop
- The code, committed step by step (Russian messages, last line `Co-Authored-By: GPT-6.3 Astra <noreply@openai.com>`).
- `art/astra/gem_genes_check.png`: 3 stones, rows of rough / gem now / gem with the plume, plus one phone card.
- A short Russian report `art/astra/REPORT_gem_genes.md`: how it works, how to add the next gene in a few lines, honest
  weak points, cost on the GPU, the pixel check's result.
