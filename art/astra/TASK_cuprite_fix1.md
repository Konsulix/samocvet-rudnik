# Cuprite — correction 1 (Copper Mountain)

Branch `astra-copper2-cuprite`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A correction, not a new iteration: up to about an hour, because the body or the material of the stone changes. The launcher gives the hard stop. Commit after each step; when done, stop.

## The stone itself
An even glowing red rim runs along the edges and the faces are too smooth: it reads as candy. No glowing outline; the colour darker
and deeper. The steely stones (seeds 7 and 41) are already close to what is wanted.

## Genes to rework
- `cuprite_casket` "Keeper's casket": now it looks like a model of a molecule made of sticks. The casket should be made of crystal
  faces, and the crystal inside should slowly turn.
- `cuprite_fault` "Unfallen cleft": accepted; add life: the broken-off top and the crumbs in the gap sway very slightly, as if held by
  something.
- `cuprite_tide` "Smelter's tide": becomes this species' look of the common **Living tide**, and must be stronger: now only the edge
  lights up.

## Genes to rename
- `cuprite_halls` "Reflected halls" becomes the common **Malachite mirage**. The look is accepted as it is.
- `cuprite_chalcotrichite` "Chalcotrichite" becomes the common **Tufts**: connect the shared `common/tufts`, choose red needles
  and their place, and delete the species' own needle code.
- Malachite mantle, the screw, rainbow film and zoned: accepted.
- Carmine, Steely and Cochineal are colours (see the rule below).

## Companions
Native copper and malachite together on about a third of the finds (now about 44%).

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
- `fix1_cuprite.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_cuprite_fix1.md`: what changed, the shares, what you are not satisfied with.
