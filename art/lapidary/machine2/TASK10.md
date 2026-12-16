# Task 10: give the front room to breathe (from v7)

The files here (script.py, textures.py, verify.py, collision.py, NOTES.md) are the v7 model again — the one the user
likes (rough cast iron with wear, matte brass). Keep EVERYTHING of v7 as it is (materials, textures, the plate with
the faceted ruby, claws, the brass blades on the legs, the hand, the drive and its ratios, DripTip, Hand/ArmTop, units,
feet at Y = -0.760) and change only the LAYOUT of the front:

The front reads crowded (`crowded_close.png`, `crowded_ingame.png`): gear window, paw, plate, paw — all touching.
Cause: the legs turn out only 21.5° from the front/back axis because at 45° the front-left leg hit GearB.
1. Put the four legs on true diagonals (45° from the front axis), symmetric, same castings, soles level.
2. To make room for the front-left leg, move the drive housing with the gear window further LEFT and a little out of
   the drum (the window still faces the player), moving the gear pair and its shafts/bevels with it so the drive stays
   correct and verified (belt plane, ratios may change slightly — give the new exact ratios and pivots/axes of every
   turning node in NOTES.md).
3. The plate stays centred on the front; between window, legs and plate leave visible plain cast iron (with the small
   cast scrolls if they fit) — a rhythm: window, gap, leg, gap, plate, gap, leg.
4. Re-run verify.py and collision.py (all clearances at all crank angles, gear meshing).
Render the usual previews, `preview_close.png` (the front close-up as in crowded_close.png) and `cmp_room.png`
(crowded_close.png left, preview_close.png right). Update NOTES.md. Write ONLY into this folder. Print DONE at the end.
