# Chrysocolla — correction 1 (Copper Mountain)

Branch `astra-copper2-chrysocolla`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A correction, not a new iteration: up to about an hour, because the body or the material of the stone changes. The launcher gives the hard stop. Commit after each step; when done, stop.

## Visual points
- `chrysocolla_reflux` "Copper reflux": the owner: "the copper is very flat, not metallic". It should be metal lying in a
  crack: it has thickness, takes the light of the room and changes when the stone turns. The light running up through it stays.
- `chrysocolla_night` "Drowned sky": now the stars look like dots on the surface. They should be finer and far down inside,
  so that turning the stone shows the distance.
- `druzy`: the grains look like scattered beads. They should have grown from the stone. Get there with the settings of the shared
  `common/druzy` only (size, density, place, tint, depth); the module itself is not changed here.

## Genes
- Copper reflux becomes this species' look of the common **Living tide**. Share about 10% instead of 15.7%.
- `chrysocolla_loom` "Keeper's loom" gets the common key; the look is accepted as it is.
- `chrysocolla_spindle` is renamed "Mistress' scroll", key `chrysocolla_scroll`: azurite keeps the name "Mistress' spindle". The form is
  accepted.
- Gem silica stays a gene and becomes rare: about 15% instead of 41.7%. Loom, Drowned sky and Dendrite live only in it now;
  keep their shares near today's (8–9% each) by letting them bring the clear body with them where needed, and say in the
  report how you solved it.
- Ural sky and Taiga water are colours (see the rule below).

## Companions
Malachite, quartz and cuprite together on about a third of the finds (now about half).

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
- `fix1_chrysocolla.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_chrysocolla_fix1.md`: what changed, the shares, what you are not satisfied with.
