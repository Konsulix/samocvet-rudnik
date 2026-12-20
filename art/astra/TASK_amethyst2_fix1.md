# Amethyst (amethyst2) — fix-up 1

A short fix-up on branch `astra-amethyst`. Rules of `art/astra/TASK.md` and `TASK_amethyst2.md` hold. A Russian note
**"Правка 1"** at the top of `art/astra/REPORT_amethyst2.md`. Hard stop 11:45; a budget may stop you earlier — commit
after each step. Change only what is listed; one check at the end; when done, stop.

The owner looked at your amethyst live in the inventory. The Crescent, the geodes and the rest stay as they are. These points:

1. **More genes of your own.** The owner looked live and missed your own genes — there are too few. Add more of them (not a fixed number — as many as the stone really gains from). This is fantasy geology: a gene does not have to exist in nature. It only has to look like a real stone, not a toy — rich, believable surface and glass, no cartoon colours, no plastic. Each new gene must be visible at card size and listed in the report with its chance and a seed that shows it. A sceptre head, a forms-only trait, a rock or a companion is not a gene.
2. **Snow ghost:** review it. The white deposits look too crisp and break at the face edges in the close-up; consider
   softer, more blurred deposits so it reads as a ghost inside the glass. Your call how far.
3. **Fire moss** must become the same gene as quartz's **Fire plume** (one gene, one look for both quartzes). Take its
   look from the rock crystal after its fix-up: `git show astra-quartz:godot/shaders/astra/quartz.gdshader` and
   `git show astra-quartz:godot/scripts/astra/quartz_cluster.gd` (read-only; do not touch that branch). Rename the
   gene to **Fire plume**.
4. **Barite is not taken; your honey calcite in geodes is not taken either** (the game will use its own calcite):
   keep their code, switch both off by a flag, make sure no seed shows them.

## Done when (then stop)
- Before/after of the same seeds for points 2–3 (one sheet), each new gene on a card, `final_amethyst2.png` remade.
- `astra_time.gd name=amethyst2 seeds=1-48`, one run, no errors. Commit.
