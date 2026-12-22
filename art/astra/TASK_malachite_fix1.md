# Malachite — correction 1 (Copper Mountain)

Branch `astra-copper2-malachite`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A short correction, 30–60 minutes. The launcher gives the hard stop. Commit after each step; when done, stop.

## Genes
- `malachite_after_azurite` "Azurite cast" is the game's own pseudomorph, not a gene of malachite. Keep the form and its share;
  key `pseudo`, chip "azurite-shaped".
- `malachite_counterflow` becomes this species' look of the common **Living tide**. The look stays as it is.
- Remove `malachite_seam` "Casket seam" completely: too weak.
- Birch silk and Peacock green are colours (see the rule below).
- Danila's cup, Mistress's gaze, the pipes, the tufts: accepted as they are.

## Companions
Azurite appears too often: about 12% instead of 24.7%. Chrysocolla stays at about 13%.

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
- `fix1_malachite.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_malachite_fix1.md`: what changed, the shares, what you are not satisfied with.
