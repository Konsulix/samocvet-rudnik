# Barite - second iteration

Your Barite is made: branch `astra-proval-barite`, `godot/scripts/astra/barite.gd`, `art/astra/REPORT_barite.md`. The owner has looked at every gene in the game.
This run brings it to the game: the owner's remarks, the common genes, the game rules. All rules of `art/astra/TASK.md` hold, with one exception:
you may read and use the shared modules and tests named below. Commit after each step, never push.

**Budget: at most 2% of the owner's weekly limit.** `py art/astra/proval/share.py barite` shows how much of your share is used; look after each step.
At 85% finish the sheets and the report, commit, stop; at 100% you are stopped from outside.

## What the owner said about the stone
The owner: "sometimes it is like soap or caramel; it would be good to have some spread." This is the main thing: some finds may stay milky, others should be
clear enough to look into. The pink and the cornflower blue read as a lollipop.
**Living quill: "literally a living feather, and it looks strange, as if we took a random object and packed it into a stone. Why a feather?"** It would be fine
if it did not look like a feather and were a kind of inclusion. Make it something that grows in a mineral and is alive, and give it another name.
Nacre is fine as it is. The bands of Iron crown are rather sharp; "maybe that is how it should be" - judge yourself.

How to get there is yours. **Mythic geology, never a toy**: no candy, plastic, neon, icon. What is good in the stone should stay recognisable.

## Genes, the owner's decisions
- Layouts, no chip: High table, Cockscomb. Signature form: Spar rose (at most 10%).
- Nacre is the usual colour, no chip. Colour genes: Cornflower, Wild honey, Tea rose, Glacial lake.
- Iron crown and Silk belt are two looks of the common **Zoned**.
- **Remove Stone loom.** Own, stay: Antipodes, the remade Living quill. The impossible ones make 21% together now.
- Vanadinite, Chalcopyrite: companions the game does not have, off by a flag.

**Common genes to add:** Rainbow film, Phantom, Iris veil, Atypical habit, Druzy, Floater, Living druse. Take the shared modules (`godot/scripts/astra/common/`, `godot/shaders/astra/common/`; see how `REPORT_quartz.md` and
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
- `art/astra/iter2_barite.png`: game cards - 6 different ordinary finds, each gene and signature form (2 seeds), 4 finds with several genes at once,
  one stone in the four conditions, 2 with plants and butterflies. And `iter2_barite_before.png`: 6 old seeds before and after.
- `astra_check.tscn -- save=check_barite sp=barite group=clear` is clean, or the report explains every line left.
- `astra_time.gd name=barite seeds=1-48`: no errors from your files.
- The Russian report has a table: gene, key, common / own / form, share over 2000 seeds, two seeds. And what you left out and why.
- The report names every function of yours that you renamed, removed or gave another signature: the skulls of this mine call your script.

Other Astra sessions run beside you on this PC: keep your Godot windows few and short.
