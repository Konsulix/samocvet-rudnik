# Hematite - second iteration

Your Hematite is made: branch `astra-fire-hematite`, `godot/scripts/astra/hematite.gd`, `art/astra/REPORT_hematite.md`. The owner has looked at every gene in the game.
This run brings it to the game: the owner's remarks, the common genes, the game rules. All rules of `art/astra/TASK.md` hold, with one exception:
you may read and use the shared modules and tests named below. Commit after each step, never push.

**Budget: at most 4% of the owner's weekly limit.** `py art/astra/fire/share.py hematite` shows how much of your share is used; look after each step.
At 85% finish the sheets and the report, commit, stop; at 100% you are stopped from outside.

## What the owner said about the stone
The owner: "on the whole this species lacks some depth, or something else." This is the main thing: a dark metal you want to look into.
- **Kidney ore, seen from below, looks indecent**: under every kidney the red folds of the break run together into one point. Nothing may converge to a hole.
- The red plates are too even a red, like plastic.
- Seen by us: the mirror plates are covered with grey strokes; the kidneys read as balls stuck together; some rocks have a large light polygon with a hard edge.
- The beat of Blood pulse is right as it is.

How to get there is yours. **Mythic geology, never a toy**: no candy, plastic, neon, icon. What is good in the stone should stay recognisable.

## Genes, the owner's decisions
- Layouts, no chip: Specular iron, Blade fan, Kidney ore.
- Signature forms: Iron rose (at most 10%; it is 26% now), Iron field.
- Peacock film becomes the look of the common **Rainbow film**; it is beautiful, keep it.
- Own, stay: Blood mica, Rising ore, Blood pulse, False mirror. **Remove Still orbit.**
- Siderite: companion, off by a flag until the game has its own siderite.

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
- `art/astra/iter2_hematite.png`: game cards - 6 different ordinary finds, each gene and signature form (2 seeds), 4 finds with several genes at once,
  one stone in the four conditions, 2 with plants and butterflies. And `iter2_hematite_before.png`: 6 old seeds before and after.
- `astra_check.tscn -- save=check_hematite sp=hematite group=metal` is clean, or the report explains every line left.
- `astra_time.gd name=hematite seeds=1-48`: no errors from your files.
- The Russian report has a table: gene, key, common / own / form, share over 2000 seeds, two seeds. And what you left out and why.

Other Astra sessions run beside you on this PC: keep your Godot windows few and short.
