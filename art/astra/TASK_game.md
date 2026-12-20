# Template — second iteration of a species ("for the game"). Copy as TASK_<species>_game.md and fill the <…>.

# <Species> — what the game needs

A short iteration, not a free round. Rules of `TASK.md` hold; this folder, branch `astra-<species>`; a Russian section
**"Для игры"** at the top of `art/astra/REPORT_<species>.md`. Hard stop <HH:MM>; a budget may stop you earlier. Do only
what is listed; one check at the end; no extra polish loop; when done, stop.

The owner chose from your first round: keep <…>; not taken: <…> (leave their code, switchable off by a flag).

## 1. The game's common genes — plug in the shared modules
Modules in `godot/scripts/astra/common/` and `godot/shaders/astra/common/` (your fluorite and garnet use them):
enhydro, anomaly (= Eclipse), druzy, chlorite, limonite, silver. Plug them into <species> and tune their look with a
species settings table (`SHARED`): tint, density, scale, cavity shape, where each may appear. Every inner effect inside
the crystal's ray, tinted by the stone — never a sticker. Override a gene with your own version only if the module
cannot suit this species; say why.

## 2. Hooks
- `build(seed_v, opts)`: `opts.integ` 0–100 → Pristine 88+ (natural wear only), Fine 70–87 (a couple of nicks),
  Chipped 50–69 (clear chips, a broken corner), Damaged <50 (broken crystals, a piece missing).
- Root meta `life_spots`: [Vector3 pos, Vector3 normal, float clearance] — 20–60 upward pockets and ledges on the
  rock, not under crystals, not on druzy/silver carpets; and `life_area`: 300–600 points densely covering the open rock
  (for moss cushions).
- Root meta `companion_slot`: {pos, normal, size} — a free spot for a companion mineral; keep it clear.
- Weight: rock meshes meta `base`, crystals meta `crystal`, thin carpets meta `gene`; root meta `mass` =
  {rock = V_rock × 1.47, min = V_crystals × K, span = largest extent} with true volumes (K per species, calibrate on
  the game's own stones of that species).
- Every companion mineral switchable off by a flag.
- <Forms tied to achievements, if any: e.g. "hopper — a cube in a cube".>

## Done when (then stop)
- `art/astra/game_<species>.png`: one game card per common gene (enhydro in two orientations);
  `art/astra/damage_<species>.png`: one stone at integ 100 / 80 / 60 / 30;
  `art/astra/hooks_<species>.png`: a few stones with `life_spots` and `companion_slot` as markers.
- `astra_time.gd name=<species> seeds=1-48`, no errors (one run). Commit.
