# Amethyst — what the game needs

A short iteration, not a free round. Rules of `art/astra/TASK.md` hold; this folder, branch `astra-amethyst`; a Russian section
**"Для игры"** at the top of `art/astra/REPORT_amethyst2.md`. Hard stop 1 h 15 min after you start; a budget may stop you earlier —
commit after each step. Do only what is listed; one check at the end; no extra polish loop; when done, stop.
Do not change the look the owner accepted.

The owner accepted your amethyst (amethyst2) after fix 1, with the Crescent and the geodes. Not taken: barite and your honey calcite (already off; the game uses its own calcite). Snow ghost and Chevron are two looks of the common `phantom`; Ink needles → `rutile`; Fire plume → `fire_plume`. Own genes: Moon tide, Rose suns, Gilt mica, Ametrine, Cathedral. Keep the Crescent as a composition (the game has an achievement for it).

## 1. Gene rule — what is common, what is yours
The owner's rule for every species:
- **Common genes** are phenomena many minerals show. The game has one key and one player-facing name for each:
  `phantom` (Phantom), `zoned` (Zoned), `rutile` (Rutile), `twin` (Twin), `scepter` (Scepter), `atypical`
  (Atypical habit), `chlorite` (Chlorite phantom), `enhydro` (Enhydro), `anomaly` (Anomaly), `druzy` (Druzy coat),
  `limonite` (Limonite stains), `silver` (Silver), `irid` (Rainbow film), `inkspots` (Dark inclusions),
  `iris_veil` (Iris veil), `fire_plume` (Fire plume — the quartz family only).
- If one of your genes is a variant of a common phenomenon, it is **this species' look of the common gene**: keep your
  look, but label it with the common key and name (e.g. a ghost of an earlier crystal → `phantom`; needles → `rutile`).
- A "gene" that is really a variation of the layout or composition (a staircase, a comb, a cascade) → `atypical`.
- Everything invented for this stone only stays **its own gene** with your name — the species' face.
- In the report, a table: each of your labels → common key / look of a common key / own gene.

## 2. The game's common genes — plug in the shared modules
Modules in `godot/scripts/astra/common/` and `godot/shaders/astra/common/` (your fluorite and garnet use them; if one
is missing here, take it read-only with `git show astra:<path>`): enhydro, anomaly, druzy, chlorite, limonite, silver.
Plug in those this species can show and tune their look with a species settings table (`SHARED`): tint, density,
scale, cavity shape, where each may appear. Inner effects live inside the crystal's ray, tinted by the stone — never a
sticker. Override a gene with your own version only if the module cannot suit this species; say which modules do not
apply and why (e.g. no enhydro in an opaque metal).

## 3. Hooks
- `build(seed_v, opts)`: `opts.integ` 0–100 → Pristine 88+ (natural wear only), Fine 70–87 (a couple of nicks),
  Chipped 50–69 (clear chips, a broken corner), Damaged <50 (broken crystals, a piece missing).
- Root meta `life_spots`: [Vector3 pos, Vector3 normal, float clearance] — 20–60 upward pockets and ledges on the
  rock, not under crystals, not on druzy/silver carpets, clearance honest (not capped); and `life_area`: 300–600 points
  densely covering the open rock (for moss cushions).
- Root meta `companion_slot`: {pos, normal, size} — a free spot for a companion mineral; keep it clear.
- Weight: rock meshes meta `base`, crystals meta `crystal`, thin carpets meta `gene`; root meta `mass` =
  {rock = V_rock × 1.47, min = V_crystals × K, span = largest extent, units = true mineral volume} with true volumes.
- Rock share by seed: compact 20 % / medium 35 % / wide 45 % (`common/rock_share.gd`, `static func rock_share`).
- Every companion mineral switchable off by a flag; the not-taken ones off.

## Done when (then stop)
- `art/astra/game_amethyst2.png`: one game card per common gene you plugged in (enhydro in two orientations);
  `art/astra/damage_amethyst2.png`: one stone at integ 100 / 80 / 60 / 30;
  `art/astra/hooks_amethyst2.png`: a few stones with `life_spots` and `companion_slot` as markers.
- `astra_time.gd name=amethyst2 seeds=1-48`, no errors (one run). Commit.
