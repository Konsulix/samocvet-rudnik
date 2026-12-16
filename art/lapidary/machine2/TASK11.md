# Task 11: free the front-left paw from the gear housing

`paw_merge.png` is the game now (the machine turned 0.5 rad about Y, flywheel towards the player; camera above,
looking down ~18°). The front-left paw sits squeezed into the corner between the gear housing and the drum and merges
with the housing: the housing's front face comes forward exactly where the leg stands.
Fix it while keeping everything else of the current model (v10: materials, plate, ruby, claws, blades on legs, the
hand, the legs on 45° diagonals, units, feet at Y = -0.760):
1. Move the drive housing (with the gear window, gears, pulley, belt, flywheel, crank, hand) BACK (towards -Z) so its
   front face is clearly BEHIND the front-left leg — leave a visible gap of plain cast iron/air between the paw and
   the housing (about 0.15–0.25), the paw standing free in front. The housing may also be a little narrower/lower if
   that helps; the window still faces the player (+Z).
2. Keep the drive correct and verified: belt plane, shafts and bevels following the move; give the new exact pivots
   and axes of every turning node, the crank pivot, the hand rest grip point, ArmTop, belt pitch length in NOTES.md.
3. Re-run verify.py and collision.py.
4. Render `preview_paw.png`: the machine turned 0.5 rad about +Y, camera from (0, 1.25/0.32, 3.4/0.32) looking at
   (0, 0.12/0.32, -0.15/0.32) relative to the machine origin scaled (i.e. the game's view), and `cmp_paw.png`
   (paw_merge.png left, preview_paw.png right). Update NOTES.md. Write ONLY into this folder. Print DONE at the end.
