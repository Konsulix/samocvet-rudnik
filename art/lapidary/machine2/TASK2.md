# Task 2: second iteration of the concept-B machine — check against the reference and the laws of mechanics

You built machine.glb from concept_b.png (your previews: previews_v1.png, notes: NOTES_v1.md; script.py, textures.py,
verify.py are yours — keep using and improving them). In the game (`ingame_b.png`: left the choosing frame, then
three cutting frames) and against the concept, the user found these faults. Fix them all, then rebuild, re-render
and re-verify:

1. THE GEAR BLOCK is wrong. In concept_b.png the two brass cogs sit INSIDE an opening in the front-left of the cast
   base (a framed window in the casting, the cogs half inside), integrated into the base's shape — not a separate
   black box stuck on the side. Rebuild that part of the base like the concept.
2. MECHANICS must be real, every motion must follow from the crank:
   - the flywheel turns on a horizontal axle; the belt runs in ONE plane over the flywheel's groove and the pulley's
     groove (open belt, both runs straight and tangent to both grooves);
   - the disc turns on a VERTICAL spindle, so the drive must change axis honestly: make the visible pair a BEVEL gear
     pair (a horizontal-axis bevel gear on the pulley's shaft meshing with a vertical-axis bevel gear on a shaft
     that goes up to the disc's spindle — or a lay-shaft with spur gears plus a bevel pair; whatever is real), seen
     through the window. Teeth must mesh with correct pitch; give exact ratios.
   - nothing passes through anything else; every turning part has a bearing/boss it turns in.
3. THE PAWS read as sharp spikes in the game. Make the feet rounded, chunky cast-iron lion paws (or ball-and-claw)
   with soft rounded toes, as in the concept — readable at small size.
4. THE DRIP is hidden: in the game the stone floats over the disc at machine coords (0.50, 0.26, 0.40) (its size
   about a sphere of radius 0.22) and the camera looks from the front (+Z), slightly above. Put the nozzle so its
   drop lands at about (0.18, 0, 0.55) — left of the stone and nearer the player, clearly visible, not under the
   stone, and the arm must not pass over the stone. Keep the empty `DripTip` at the nozzle mouth and give its exact
   position and the landing point.
5. Keep all node names (Base, Disc, Hub, Guard, Flywheel, Crank, Belt, Pulley, GearA, GearB, DripCan/DripTip; add
   names for any new turning part, e.g. Shaft, and say its axis and ratio), units (disc radius 1, top at y 0), +Z
   to the player, the crank on the left, budgets (< 25 000 triangles, < 3 MB, 1024 for the disc, 512 the rest).
6. Renders: preview_34.png, preview_front.png, preview_top.png, preview_game.png (camera from (0.3, 0.7, 2.6) looking at
   (0.35, 0.0, 0.45)) — in preview_game put a simple placeholder gem (a pale octahedron of radius 0.2) at
   (0.50, 0.26, 0.40) and a water drop falling from the nozzle, to prove the drop is visible beside the stone; also
   preview_gears.png, a close-up of the window with the gears.
7. Before finishing, compare your renders with concept_b.png side by side yourself and list the differences that
   remain in NOTES.md. Update NOTES.md fully (nodes, pivots, axes, ratios, belt U direction, DripTip, landing point).
Write ONLY into this folder. Print DONE at the end.
