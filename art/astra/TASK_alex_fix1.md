# Alexandrite — fix-up 1

A short fix-up on branch `astra-alex`. Rules of `art/astra/TASK.md` and `TASK_alex.md` hold. A Russian note
**"Правка 1"** at the top of `art/astra/REPORT_alex.md`. Hard stop 11:45; a budget may stop you earlier — commit after
each step. Change only what is listed; one check at the end; when done, stop.

The owner looked at your alexandrite live in the inventory, with the lamp. The colour change works and is liked. These points:

1. **More genes of your own.** The owner looked live and missed your own genes — there are too few. Add more of them (not a fixed number — as many as the stone really gains from). This is fantasy geology: a gene does not have to exist in nature. It only has to look like a real stone, not a toy — rich, believable surface and glass, no cartoon colours, no plastic. Each new gene must be visible at card size and listed in the report with its chance and a seed that shows it.
2. **Gold fern looks smeared** on some seeds (e.g. a wide prism — seed 11 or similar): keep the branches crisp and fine
   at card size, no blurred blot.
3. **Sun core:** at your discretion make it less explicit — soften and feather its boundary.
4. **Emerald and phenakite are not taken** (the game will use its own reworked emerald): keep their code, switch both off
   by a flag, make sure no seed shows them.
5. The game drives your `set_lamp(root, k)` from a tween and may restart it mid-way from the current value; make sure any
   `k` between 0 and 1 gives a smooth in-between look (no jump).

## Done when (then stop)
- Before/after of the same seeds for points 2–3 (one sheet), each new gene on a card (daylight and lamp),
  `final_alex.png` and `final_alex_lamp.png` remade.
- `astra_time.gd name=alexandrite seeds=1-48`, one run, no errors. Commit.
