# Azurite — correction 1 (Copper Mountain)

Branch `astra-copper2-azurite`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A correction, not a new iteration: up to about an hour, because the body or the material of the stone changes. The launcher gives the hard stop. Commit after each step; when done, stop.

## The stone itself — the main point
The owner: "make it darker and deeper, less plastic". Now the blue is a bright, even ultramarine and the faces carry hard white
patches of light, so it reads as painted plastic. He should feel depth: a blue so dense that it is almost black in the
thickness and wakes up where the crystal is thin or the light passes. Shape, layouts and rock are accepted.
All genes must stay readable in the darker body, above all the zoned bands and the landscape inside.

## Genes
- `azurite_hour` "Blue hour" becomes this species' look of the common **Hidden horizon**. The look is loved, keep it. Share about 8%
  instead of 14.4%.
- `azurite_spring` "Indigo spring": the idea is accepted, but it is almost invisible, and on seed 24 not visible at all. It must be
  noticed at first sight on a phone card, and still look like water in stone.
- Remove `azurite_loom` "Sky loom": the owner finds it boring.
- Azurite sun and Mistress' spindle are the two signature forms, accepted.
- Imperial indigo and Prussian azure are colours (see the rule below).

## Companion
Malachite about 15% instead of 30.6%.

## Rules decided for the whole mine
- One name for the player is one gene; each species keeps its own look of it. Shared names and keys: **Malachite mirage**
  `malachite_mirage`, **Keeper's loom** `keepers_loom`, **Living tide** `living_tide`, **Hidden horizon**
  `hidden_horizon`, **Tufts** `tufts`.
- A common gene that has a shared module (`common/*`) is that module: the species only sets it up (colour, density, place). Do not write a
  private version and do not edit the module. If settings are not enough, say in the report what is missing.
- Colours are not genes: the stone keeps its colours, with no chip, no price and no callout. Keep the colour in the root's
  metadata.
- Limonite is a variety of the rock, not a gene: it still grows, with no chip, price or callout.
- Stable seeds: a seed keeps its layout, colour and genes unless this task removes or re-weights them. Give a changed
  chance its own random stream.

## Done when
- `fix1_azurite.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_azurite_fix1.md`: what changed, the shares, what you are not satisfied with.
