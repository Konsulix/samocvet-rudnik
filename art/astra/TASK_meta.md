# Tell the game what grew: tufts, the rock's mineral, gold's companions

A short task on branch `astra-meta` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian note
`art/astra/REPORT_meta.md`. Hard stop 1.5 hours after you start; commit after each item. **Nothing visible changes**:
no new look, no new random draws that move anything (read what you already rolled). Do not open Godot windows.

Old Adit now runs on your builders in the game (`Stones.astra_mark`, `Awards.saw_astra` / `_astra_genes` in
`scripts/screens/awards.gd`). The game counts its collections from what your stone grew — the root's metas when it is
built. Three collections still cannot see what they need. Put it on the root (plain metas, read once at build):

1. **Tufts** (`common/tufts.gd`, every species that uses it, life tufts too): which forms grew —
   `root.set_meta("tuft_forms", ["fan", "needles", "puff"])` (only those that really grew). Our names: fan =
   "golden strands" (straw), needles = needles, puff = "fibre puffs" (pompom).
2. **The rock's mineral** — for "Glass Half Full", a crystal on a rock of its own mineral: quartz / smoky / amethyst on
   quartzite, calcite on limestone. For every species: `root.set_meta("rock_mineral", "<quartzite|limestone|schist|
   marble|…>")` — what the rock under the crystal is made of, by your own rock choice (and on a skull on rock, its rock).
   If a species' rock is never one of these, say so in the report.
3. **Gold and its companions**: `root.set_meta("gold_perched", true)` when gold sits on another mineral's crystal
   (the "Midas Touch": gold perched on a crystal — your gold companion on quartz, pyrite or any other); and if any of
   your gold looks are gold in the shape of pyrite (a pseudomorph — gold after pyrite cubes), `root.set_meta(
   "gold_after_pyrite", true)`. If there is no such look, say so.

Check: `genes(seed)`/chips unchanged on 40 seeds per species (same names, same counts); list on 200 seeds per species
how often each new meta is set.
