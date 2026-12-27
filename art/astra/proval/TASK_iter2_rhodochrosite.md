# Rhodochrosite - second iteration

Your Rhodochrosite is made: branch `astra-proval-rhodochrosite`, `godot/scripts/astra/rhodochrosite.gd`, `art/astra/REPORT_rhodochrosite.md`. The owner has looked at every gene in the game.
This run brings it to the game: the owner's remarks, the common genes, the game rules. All rules of `art/astra/TASK.md` hold, with one exception:
you may read and use the shared modules and tests named below. Commit after each step, never push.

**Budget: at most 2% of the owner's weekly limit.** `py art/astra/proval/share.py rhodochrosite` shows how much of your share is used; look after each step.
At 85% finish the sheets and the report, commit, stop; at 100% you are stopped from outside.

## What the owner said about the stone
The owner: "it really has a candy look." This is the main thing: an even crimson with marmalade edges; it lacks depth, cracks, unevenness of colour.
**Rose lace, its back and sides: "strange, as if there were very many vertices; it has to be fixed."** We looked: every triangle there is its own flat facet on a
surface that jitters, and the bands are smeared along the sides. It reads as crumpled paper or meat. The polished front is good.
**Glass wings: "I would split the wings into separate feathers and let them hang in the shape of a wing, here apart, there crossed, swaying a little."**
**The rock: "that it is blue is no problem, but it looks poorly worked out."**
Seen by us: straight white bars of light on the big faces, like a sticker; Cherry heart is weak on some stones.

How to get there is yours. **Mythic geology, never a toy**: no candy, plastic, neon, icon. What is good in the stone should stay recognisable.

## Genes, the owner's decisions
- Layouts, no chip: Grand rhomb, High vein, Dogtooth.
- Signature forms, each at most 10%: Rose lace, **Stone rose** (the owner keeps it as a form, it is no longer counted as impossible).
- Ink plume becomes the common **Dendrite**, Cherry heart the common **Phantom**, Milk bands the common **Zoned**.
- Own, stays: Glass wings, remade.
- Quartz: companion, use the game's own quartz (`quartz_young.gd`, `quartz_sites.gd`); rarer than now (it is on two finds of three) but large enough to notice.

**Common genes to add:** Rainbow film, Iris veil, Atypical habit, Druzy, Floater, Living druse. Take the shared modules (`godot/scripts/astra/common/`, `godot/shaders/astra/common/`; see how `REPORT_quartz.md` and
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
- `art/astra/iter2_rhodochrosite.png`: game cards - 6 different ordinary finds, each gene and signature form (2 seeds), 4 finds with several genes at once,
  one stone in the four conditions, 2 with plants and butterflies. And `iter2_rhodochrosite_before.png`: 6 old seeds before and after.
- `astra_check.tscn -- save=check_rhodochrosite sp=rhodochrosite group=clear` is clean, or the report explains every line left.
- `astra_time.gd name=rhodochrosite seeds=1-48`: no errors from your files.
- The Russian report has a table: gene, key, common / own / form, share over 2000 seeds, two seeds. And what you left out and why.
- The report names every function of yours that you renamed, removed or gave another signature: the skulls of this mine call your script.

Other Astra sessions run beside you on this PC: keep your Godot windows few and short.
