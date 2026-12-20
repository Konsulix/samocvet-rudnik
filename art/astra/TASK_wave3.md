# Common genes, wave 3 (prototype on rock crystal)

A task on branch `astra-quartz`. Rules of `art/astra/TASK.md` hold. A Russian note **"Третья волна генов"** at the top
of `art/astra/REPORT_quartz.md`. Hard stop 3 hours after you start; a budget may stop you earlier — commit after each
step. When done, stop.

Same way as wave 2: build each as a shared module (`scripts/astra/common/`, `shaders/astra/common/`), try it on rock
crystal, and write in the report exactly what each other species (smoky, amethyst, gold, alexandrite, calcite,
pyrite) must add to use it. Fantasy geology; must not look like a toy.

1. **Dendrite** (key `inkspots`, label **"Dendrite"**) — a tree-like dendrite grown inside a transparent crystal. One
   common gene; colour and branching by species: silvery (your fluorite's *silver lace* is this gene), dark brown
   manganese (your calcite's *dark inclusions* is this gene), black, golden. It replaces the name "dark inclusions".
   For every transparent species. (Alexandrite's *ink tips* is alexandrite's own gene — leave it alone.)
2. **Iris veil for all transparent crystals** (key `iris_veil`, = colour clouds) — rock crystal, smoky and alexandrite
   have it; in the report say how amethyst and calcite add theirs.
3. **Tufts** (key `tufts`, label **"Tufts"**) — one gene for what our generator had as three: golden strands (thin
   golden hairs in fans, like dry grass), needles (tufts of fine needle crystals, a little hedgehog) and fibre puffs
   (fluffy balls of fibres). Look at ours in `godot/scripts/specimen/spec_accents.gd` (search `straw`, `needles`,
   `pompom`) only to know the phenomenon, then make **your own**: tufts growing out of the rock, in variations of
   form and colour (golden, white, rusty, green, dark), grown through your life bridge, roots in rock, never inside a
   crystal. Not a toy.
4. **Crystal crust** is not a common gene. Hematite dust is dropped. In the report say for which species a crust of
   small crystals would fit (where the species has no carpet of its own — e.g. pyrite, gold) and for which not
   (amethyst, the quartzes).

## Done when (then stop)
- A sheet `wave3_quartz.png`: dendrite on 4 seeds (incl. close-ups), tufts on 6 seeds in all variations, 4 seeds
  mixing 4–5 genes, our own quartz with straw/needles/pompom beside for comparison.
- Frequencies over 1–2000 seeds; `astra_time.gd name=quartz seeds=1-48`, no errors; life layer cost. Commit.
