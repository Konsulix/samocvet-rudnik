# Native copper — correction 1 (Copper Mountain)

Branch `astra-copper2-nativecu`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A correction, not a new iteration: up to about an hour, because the body or the material of the stone changes. The launcher gives the hard stop. Commit after each step; when done, stop.

## Visual points
- The metal: it is too red and covered with the same small spots everywhere, in places closer to glaze than to metal. Warmer,
  with clean areas where copper simply shines. The polished window of seed 24 already looks right.
- `druzy`: now a grey ball stuck to the copper. It should be a coat that grew on it. Get there with the settings of the shared
  `common/druzy` only (size, density, place, tint, depth); the module itself is not changed here.

## Accepted exactly as they are — do not change the look
Malachite mirage (the owner's favourite gene of the whole mine), Tide of ages, Forge pulse, Mistress' loop, the skeleton cube,
floater, twin, silver. Check them again after the metal changes.

## Genes
- `nativecu_mirage` gets the common key **Malachite mirage**.
- `nativecu_tide` "Tide of ages" becomes this species' look of the common **Living tide**.
- `nativecu_folio` is renamed "Bookend pair", key `cu_bookends`.
- `irid` "Rainbow film": on this metal the owner reads it as zones, not as a film. The gene is called "Zoned", key `zoned`; no
  percentage. The colours and the pattern stay, but the zones stand still: today they drift by themselves (`TIME` in `peacock()`), and
  whatever moves over a surface is Living tide. They still change as the stone is turned.
- Lake verdigris and Oxblood copper are colours (see the rule below).

## Companions
Cuprite, calcite and quartz together on about a third of the finds (now about 45%).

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
- `fix1_nativecu.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_nativecu_fix1.md`: what changed, the shares, what you are not satisfied with.
