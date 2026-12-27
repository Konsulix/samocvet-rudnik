# Fossil Fern - second iteration

Your Fossil Fern is made: branch `astra-proval-fern`, `godot/scripts/astra/fern.gd`, `art/astra/REPORT_fern.md`. The owner has looked at every gene in the game.
This run brings it to the game: the owner's remarks, the common genes, the game rules. All rules of `art/astra/TASK.md` hold, with one exception:
you may read and use the shared modules and tests named below. Commit after each step, never push.

**Budget: at most 2% of the owner's weekly limit.** `py art/astra/proval/share.py fern` shows how much of your share is used; look after each step.
At 85% finish the sheets and the report, commit, stop; at 100% you are stopped from outside.

## What the owner said about the stone
The owner: "everything looks like a drawing, too perfect", and "the leaf lies on the stone like an applied ornament." This is the main thing.
It should be a fossil: the plant belongs to the slab, pressed in or level with the break, torn and worn in places, running off the edge.
**The plants should come from real specimens, not from code.** You have: `godot/assets/specimen/fern_prints/` (ten cut-out prints; `fern.png` is from a scan,
most others were painted), `godot/assets/specimen/fern3d/frond_a, frond_b` (3D scans of living fronds), and - the best of all - **seven 3D scans of real fossil
plants** in `C:/Users/Максим/Desktop/fossil_plants/` (read only; Digital Atlas of Ancient Life, CC0): `eremopteris.glb`, `crenulopteris.glb`, `fern.glb` (ferns and seed
ferns), `ginkgo.glb`, `redwood.glb` (dawn redwood), `calamites.glb` (horsetail stem), `lepido.glb` (bark). In `top/` there each one is already seen from above:
`*_col.png` colour, `*_hgt.png` relief. Blender 5.2 is installed. Palm and annularia have no scan, only our painted prints: wear them like the scanned ones.
What you take goes into the game light, with a credit line beside it. Take shape, relief and wear from them as you see fit.
Your slabs, rocks and mineral materials are good: keep them.
Seen by us: Thicket is always a coat of arms, Crozier always the same arc; Damselfly and Pyrite cubes are too small to notice.

How to get there is yours. **Mythic geology, never a toy**: no candy, plastic, neon, icon. What is good in the stone should stay recognisable.

## Genes, the owner's decisions
- Layouts, no chip: Plume, Thicket, Crozier, and every plant. **Bring in the plants our old fern had**: ginkgo, dawn redwood, horsetail, palm, annularia,
  the bark of lepidodendron, besides your fern and Maidenhair. Our old build is in `godot/scripts/specimen/spec_fern.gd`: look at what it offers, not at how it is made.
- Signature form, at most 10%: **part and counterpart**, the split slab with the print and its mirror - our old fern had it, the owner wants it back.
- Carbon film is the usual look, no chip. Own: Pyrite, White mica, Copper, Damselfly.
- Peacock ore becomes the look of the common **Rainbow film**; an ammolite leaf, broken into fiery plates, comes back too - as its rare, richest look.
- **Remove Nightwing.** Reprise stays ("interesting"), the only impossible one.
- Pyrite cubes: companion, use the game's own pyrite.

**Common genes to add:** Dendrite (the branching manganese drawing on the slab), Druzy, Atypical habit. Take the shared modules (`godot/scripts/astra/common/`, `godot/shaders/astra/common/`; see how `REPORT_quartz.md` and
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
- `art/astra/iter2_fern.png`: game cards - 6 different ordinary finds, each gene and signature form (2 seeds), 4 finds with several genes at once,
  one stone in the four conditions, 2 with plants and butterflies. And `iter2_fern_before.png`: 6 old seeds before and after.
- `astra_check.tscn -- save=check_fern sp=fern group=opaque` is clean, or the report explains every line left.
- `astra_time.gd name=fern seeds=1-48`: no errors from your files.
- The Russian report has a table: gene, key, common / own / form, share over 2000 seeds, two seeds. And what you left out and why.
- The report names every function of yours that you renamed, removed or gave another signature: the skulls of this mine call your script.

Other Astra sessions run beside you on this PC: keep your Godot windows few and short.
