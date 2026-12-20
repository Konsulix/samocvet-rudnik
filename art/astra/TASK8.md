# Task 8 — the common crystal genes as shared modules (fluorite + garnet)

Your fluorite and garnet are now both on this branch (`astra`; the garnet branch was merged in). Rules of
`art/astra/TASK.md` hold. Report: a Russian section **"Задача 8 · общие гены"** at the top of `art/astra/REPORT.md`.
Hard stop 22:00; a budget may stop you earlier — commit after each step.

## Why
The common genes (enhydro, anomaly, druzy, chlorite, limonite, silver) exist for every crystal species in the game. You
built each of them twice, separately for the fluorite and the garnet, and they came out different. More species are
coming. Each common gene must be written **once**, as a shared module (shader include + small GDScript helper, e.g. in
`godot/shaders/astra/common/` and `godot/scripts/astra/common/`), that any of your species bodies plugs in with a few
lines: it gets what it needs from the body (view ray, thickness / path length in the crystal, body colour, the
crystal's frame, the rock surface) and returns the change. Then the fluorite and the garnet both use the modules; the
duplicates go away.

## The owner's decisions on each gene
1. **Enhydro.** The cavity body of the fluorite's version (round 5d) is excellent — keep it as the module. Two fixes:
   - the bubble reacts **too strongly** to tilting now: calmer, heavier, more viscous — a real gas bubble in a sealed
     cavity moves only as the stone tilts, slowly, with little overshoot; check it against how real enhydros behave;
   - the bubble itself reads **too weak**: check it for realism — a gas bubble in water inside a crystal is clearly
     visible by its bright rim and dark outline from total internal reflection — make it read at card size.
   Then the garnet uses the same module.
2. **Anomaly = Eclipse, for every species.** The garnet's Eclipse is the anomaly, the one common form (with the
   colour change of the turn if it fits). The fluorite's anomaly becomes Eclipse too. The fluorite's iridescent wave is
   not about anomaly: keep its code (unused, as a separate function or file, documented) — it may later become a
   rainbow-film effect. Dendrites: keep the code, not used.
3. **Druzy, chlorite, limonite, silver.** For each, take the better of your two versions (say which and why in the
   report), make it the module, use it in both species.

## Extra checks (this is a big change)
- `before_common_r8.png` and `after_common_r8.png`: the same seeds before and after — for each species one card per
  common gene plus three ordinary stones without any of them. Ordinary stones must look the same before and after.
- For each species: all its own traits still appear at the same rates (state the counts on seeds 1–4096 before/after)
  and are visible.
- `astra_time.gd` on seeds 1–48 for both species: worst under 1 s; worker-thread builds still deterministic.
- Enhydro: two frames of the stone turned on two stones of each species (`enhydro_r8.png`).
- No extra polish loop beyond these checks. When done, stop.
