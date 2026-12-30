# Galena - second iteration

Your Galena is made: branch `astra-proval-galena`, `godot/scripts/astra/galena.gd`, `art/astra/REPORT_galena.md`. The owner has looked at every gene in the game.
This run brings it to the game: the owner's remarks, the common genes, the game rules. All rules of `art/astra/TASK.md` hold, with one exception:
you may read and use the shared modules and tests named below. Commit after each step, never push.

**Budget: at most 2% of the owner's weekly limit.** `py art/astra/proval/share.py galena` shows how much of your share is used; look after each step.
At 85% finish the sheets and the report, commit, stop; at 100% you are stopped from outside.

## What the owner said about the stone
The owner finds this metal plain by nature and asks for no new wonders. All the work goes into the metal itself: it is dull and spotted now, with ragged black
patches on the faces, while galena should cut the eye like a mirror. Without the tarnish all the stones look alike.
**Infinity** reads as a machine part: it should be stone - broken, with uneven windows.
Seen by us: a light dotted line along the edges; smooth rock with black veins as if drawn with a marker; Calcite is as small as a snowflake.

How to get there is yours. **Mythic geology, never a toy**: no candy, plastic, neon, icon. What is good in the stone should stay recognisable.

## Genes, the owner's decisions
- Layouts, no chip: Intergrowth, Citadel, Octahedra. **Fresh split is not a gene**: keep it as a variety, no chip.
- Hoppers is a gene the game already has (**Hopper**: fluorite, gold, aquamarine): same name and key.
- Indigo becomes the look of the common **Rainbow film**; it may come more often than now.
- **Remove Leadwing.** Own, stays: Infinity, the only impossible one. No new genes of your own are wanted here.
- Calcite: companion, use the game's own calcite (`calcite_companion.gd`), larger. Sphalerite: off by a flag until the new one is in the game.

**Common genes to add:** Atypical habit, Druzy, Floater, Living druse. Take the shared modules (`godot/scripts/astra/common/`, `godot/shaders/astra/common/`; see how `REPORT_quartz.md` and
`REPORT_calcite.md` use them) and give each the look of this stone. Where a gene has no module, the form is yours. Add only what the stone can really show;
if one does not suit it, leave it out and say why.

How genes are counted:
- a common gene has one name for the player in every species; its look here is your variation of it, not a new gene;
- an ordinary layout and a shade of the same colour have no chip; another colour is a gene; a signature form is rare and has its own chip;
- a gene impossible in nature: 1.5-3% of finds each, all of them together at most 9%; **Stillfall** (shattered, but hanging in the air) and
  **Hidden horizon** (a landscape inside the stone) are shared names and count among them;
- Atypical habit 5-8%, a truly odd form;
- what is removed is gone: no chip, no chance, no dead code; its share goes to the ordinary finds.

## Game rules
- `build(seed, opts)`: `opts.integ` 0-100 is the condition - whole from 88, slight wear 70-87, chipped 50-69, broken below 50. No `opts` - whole.
- Genes in the root's `astra_genes`, their points in `grown`, the colour key in the metadata; a fast `genes(seed)` without building.
- Weight: `mass` from the true volume; rock meshes marked `base`. Rock share by seed: `common/rock_share.gd`.
- Our plants, moss, mushrooms and butterflies on your rock through the bridge (`scripts/astra/life_*.gd`), nothing growing inside a crystal.
- Effects inside the stone live in its ray: refracted, tinted, softened, never a decal on the surface.
- Worst build under 1 s, under 200k triangles, early exit in shaders.

## Done when (then stop)
- `art/astra/iter2_galena.png`: game cards - 6 different ordinary finds, each gene and signature form (2 seeds), 4 finds with several genes at once,
  one stone in the four conditions, 2 with plants and butterflies. And `iter2_galena_before.png`: 6 old seeds before and after.
- `astra_check.tscn -- save=check_galena sp=galena group=metal` is clean, or the report explains every line left.
- `astra_time.gd name=galena seeds=1-48`: no errors from your files.
- The Russian report has a table: gene, key, common / own / form, share over 2000 seeds, two seeds. And what you left out and why.
- The report names every function of yours that you renamed, removed or gave another signature: the skulls of this mine call your script.

Other Astra sessions run beside you on this PC: keep your Godot windows few and short.
