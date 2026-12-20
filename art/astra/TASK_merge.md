# Merge everything into astra-main

A task on branch `astra-main` (this worktree). Rules of `art/astra/TASK.md` hold, with one change: from now on you
work like a second developer on the game's code — `astra-main` is the integration branch, made from the game's
working branch `cutting`. A Russian note **"Слияние в astra-main"** in a new `art/astra/REPORT_main.md`. Hard stop
4 hours after you start; a budget may stop you earlier — commit after each step. When done, stop.

## Where things stand
I (Claude) merged `astra-quartz`, `astra-smoky` and `astra-amethyst` into `astra-main` (three merge commits). In the
shared files I resolved conflicts by picking, hunk by hunk, the fuller version — please re-check those choices:
`scripts/astra/common/enhydro.gd`, `common/rainbow.gd`, `common/rock_share.gd`, `scripts/astra/life_plants.gd`,
`shaders/astra/common/iris_veil.gdshaderinc` (`git show` the three merge commits).

Still to merge (git branches of this repository, all forked from the same `astra` history):
`astra` (fluorite and garnet), `astra-gold`, `astra-alex`, `astra-calcite`, `astra-pyrite`.
Each species branch changed the shared modules for its own needs (e.g. gold's `measured_base` ledges and grouped
patches in `life_survey.gd`/`life_plants.gd`, a `visible` callable in `common/rock_growth.gd` and `tufts.gd`, smoky's
`bevel_bit` in `rainbow.gd`). Those changes are why I stopped.

## The job
1. Merge the five remaining branches with real git merges (`git merge --no-ff`), one by one.
2. Make **every shared module one version that serves all nine species** (quartz, smoky, amethyst, fluorite, garnet,
   gold, alexandrite, calcite, pyrite): keep each species' additions (as options / parameters), never break another
   species. `art/astra/` task files, sheets and logs: keep either side, they are history.
3. After the last merge, check every species here, in this branch: `astra_time.gd name=<species> seeds=1-48` for all
   nine (no errors), the life layer on a few seeds each (no plant or butterfly inside a crystal or the rock, our sizes),
   the per-species game card sheets still look as accepted (a short `merge_check.png`: 3 seeds × 9 species, same
   seeds as their last rollout sheets, before = their branch, after = astra-main).
4. Also `"$G" --headless --path godot --import` clean (no script errors), and the game itself starts (a level, the
   inventory).

Do not change how anything looks; this is a merge, not a redesign. Do not touch `main`.

## Done when (then stop)
- `astra-main` contains all nine species, one copy of every shared module, all checks above passing. Commit.
- `REPORT_main.md`: what conflicted and how each shared module was reconciled; anything you could not make serve
  every species.
