# Aquamarine — correction 1 (Copper Mountain)

Branch `astra-copper2-aquamarine`, on top of your own second version. The owner went through every gene of this species live, one
by one. What is not named here is accepted: leave its look alone. Rules of `art/astra/TASK.md` hold.
A correction, up to about an hour: it includes one new shared module. The launcher gives the hard stop. Commit after each step; when done, stop.

## Visual points
- `aquamarine_copper_current` "Copper current": the threads are flat and look like a drawn DNA pattern. They should be copper inside the
  crystal: round, at different depths, taking the light. Make them once, as a shared module `common/loom` (script and shader
  include), because it is the common gene **Keeper's loom** and emerald connects the same module after you. The species sets the colour
  of the metal, density, thickness, place and the pattern of the weave; nothing in the module is about aquamarine. Aquamarine is
  its first user; delete the old thread code. In the report list the settings and how to connect it.
- `rutile`: do not redraw it. The shared module `common/rutile` is in this branch; how to connect it is in `docs/astra-module-rutile.md`.
  The owner has accepted the trial with these settings: `{metal="copper",thick=1.3,width=0.85}`, `height = lead.height`, loss 0.36,
  tint `exp2(-absorption*reach*0.15)`. Use them, then delete this species' own `tubes`. The key, chance and seeds stay. Do not edit the module.

## Do not touch
The body, the colours and the edges of the crystals: the owner wants them as they are. Inland tide and Mistress' mantle are accepted
as they are, under their own names. Tidal well is the signature form.

## Genes
- `aquamarine_rain_flutes` is a variety of the surface, not a gene: it stays on the stone with no chip or price.
- All four colours, Santa Maria too, are colours (see the rule below).

## Companions
Switch muscovite off. Schorl stays as it is for now: it will be replaced when the game's own tourmaline is made.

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
- `fix1_aquamarine.png`: before / after on the same seeds and the same angle, as game cards, for every visual point above (2 seeds
  each); for anything that moves, 3 moments.
- Census of seeds 1–2000: the share of every gene; `genes(seed)` equals the built stone; removed chips appear 0 times.
- `astra_time.gd` on seeds 1–48 with no errors; the worst build stays under 1 s.
- A short Russian report `art/astra/REPORT_aquamarine_fix1.md`: what changed, the shares, what you are not satisfied with.
