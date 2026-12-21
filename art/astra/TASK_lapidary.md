# The lapidary: make cutting a stone feel like a craft

A free iteration on branch `astra-lapidary` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian
report `art/astra/REPORT_lapidary.md`, a sheet `art/astra/lapidary_check.png` (before/after: choosing a cut, the
stone on the wheel, a facet being ground, a chip, the finale with the rank, the finished gem on its card) and a short
video of one whole cut (before/after). Hard stop 4 hours after you start; commit after each step. Do not open Godot
windows other than for your shots.

You already built the 3D lapidary machine (`assets/lapidary/machine.glb`, `art/lapidary/machine2/`). Now the owner
gives you the whole cutting segment to rework **visually**. What it is now:
- `godot/scripts/screens/lapidary.gd` — the bench: the stone hangs over the wheel, the player turns it, taps on a
  brass gauge (Perfect / Good / chip), groups of facets in order; the ghost hand on the crank, water, sparks, the
  finale with the rank (S–D) and the price;
- `godot/scripts/screens/gem_cuts.gd` — choosing one of six cuts (rose, brilliant, oval, pear, princess, emerald);
- `godot/shaders/gem_carve.gdshader` — the stone as an intersection of planes, rough crystal → facets cut in;
- `godot/scripts/specimen/spec_gem.gd`, `godot/shaders/gem_cut.gdshader` — the finished gem on the card;
- the other lapidary shaders: `lap_wheel`, `lap_water`, `lap_disc_fx`, `ghost_hand`, `ghost_flame`.
Read them; `CLAUDE.md` (the long 16.12 entry about the lapidary) tells its history and what the owner liked and not.

**Free to change:** how the rough stone and the gem look (light inside, fire, the crust, fresh facets, chips), the
grinding itself (contact, slurry, sparks, sound cues as visuals), the gauge and the in-bench HUD, the light and the
framing, the choice-of-cut screen, the finale. The owner's old complaint: "you do not feel the cutting". Make it feel
like a craft — your call how.

**Keep:** the rules and the economy — the six cuts and their difficulty, the steps, Perfect/Good/chip, cut quality →
price, ranks S–D, chips → condition, carats; the way in (Cut on a stone's card) and out (the stone gets `cut`, `cq`,
`facets`, `ct`; the card shows exactly the gem that came off the bench). The owner will change the number of steps
later himself — do not build anything that depends on 19 steps. The phone: `gem_carve` traces up to 128 planes with
bounces per pixel and was never measured on an iPhone — measure your version's cost and keep it sane. The iPhone rule:
every CanvasItem without its own shader gets `BoardSprites.plain_material()` (see `CLAUDE.md`), do not get around it.

**Your zone:** the files above, new shaders/assets for them. Do not touch the generator (`scripts/specimen` other than
`spec_gem.gd`), achievements, prices outside the lapidary, other screens. Test keys exist: `-- save=lapi quiet
screen=stones fill=14 ui=lapidary [lapi_auto=0..1] [lapi_cut=<id>]`.
