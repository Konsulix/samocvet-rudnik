# Emerald — correction 1 (Copper Mountain)

Branch `astra-copper2-emerald`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A short correction, 30–60 minutes. The launcher gives the hard stop. Commit after each step; when done, stop.

## Visual points
- `emerald_braid` "Copper braid": the ribbons are flat and look like a drawn DNA pattern. Do not redraw them. The shared module
  `common/loom` is in this branch, with how to connect it in `docs/astra-module-loom.md`. Set it up for emerald (your own weave, metal
  that is told from the green at sight, density, thickness, place) and delete this species' own ribbon code. It is the common gene
  **Keeper's loom**. Share about 8% instead of 12.1%. Do not edit the module.
- `rutile`: do not redraw it. The shared module `common/rutile` is in this branch; how to connect it is in `docs/astra-module-rutile.md`.
  The owner has accepted the trial with these settings: `{metal="gold",thick=1.3,width=0.9}`, `height = lead.half*2.0`, ray start
  `p+vec3(0,h,0)`, loss 0.36, tint `exp2(-dye*min(0.17,0.25*reach))`. Use them, then delete this species' own `rutile_spray`. The key,
  chance and seeds stay. Do not edit the module.
- `emerald_dawn` "Captive dawn": a small improvement: on a card it reads as a brown stain, the ridges are hard to see. It becomes
  this species' look of the common **Hidden horizon**.

## Do not touch
The body and the colours of the crystals. Stone tide is loved, exactly as it is, under its own name.

## Genes
- `emerald_trapiche` takes the game's own key and name: `trapiche`, "Trapiche star". It is the signature form; share about 6% instead
  of 3.75%.
- Remove `emerald_scroll` "Beryl scroll". Its share goes to the ordinary layouts.
- Remove `twin`: it cannot be told from an ordinary pair. The form may stay as an ordinary layout with no chip. The cross (`atypical`)
  stays.
- The four colours are colours (see the rule below).
- `anomaly`: share about 4% instead of 5.25%, never above 5%. The look stays. Seeds that lose it get a clear crystal.
- All other common genes are accepted.

## Companions
Switch the mica books off. Calcite and pyrite keep their shares.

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
- `fix1_emerald.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_emerald_fix1.md`: what changed, the shares, what you are not satisfied with.
