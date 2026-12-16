# Task 5: claws, the GEMCORE plate, a hand on the crank (mechanics stay as they are)

Same rules as before: KEEP the verified drive, node names, pivots, axes, ratios, belt, gear window, DripTip, units,
budgets (< 25 000 triangles all together including the new hand, < 3 MB). Re-run verify.py and collision.py.
`ingame_v4.webp` is the model in the game now.

1. CLAWS: the brass lion paws need claws — a short, curved, pointed claw at the tip of each of the 4 toes, slightly
   darker/worn brass, readable at small size, resting on or just above the ground (feet still at Y = -0.760).
2. THE PLATE: on the front brass maker's plate, the word GEMCORE in the style of `logo_ref.png` (our game's logo:
   engraved/raised brass capital letters with a dark inlay outline, a thin border line inside the plate, small rivets
   in its corners). Put it in the plate's textures (colour + normal), centred, as large as the plate allows, readable.
3. A HAND for the crank, as a separate node `Hand`: a right hand (with a bit of the forearm, ending at mid-forearm),
   gripping the crank's wooden handle naturally, fingers wrapped round it. Its pivot (origin) at the centre of the
   handle's grip, its local axes: +X along the handle's axis (pointing away from the flywheel), forearm going back-up
   from the grip. In the game the hand will be MOVED along the circle of the handle as the crank turns (translated,
   and turned only a little), and drawn as a pale glowing ghost — so: one closed mesh, smooth normals, no texture
   needed (plain material), 2 000–3 500 triangles, well-proportioned. Give in NOTES.md the handle's grip centre in
   machine space at crank angle 0, the crank's axle point and axis, so the game can move the hand with it.
4. Renders as before, plus `preview_hand.png` (close-up of the hand on the crank) and `preview_plate.png` (close-up
   of the plate and a paw with its claws), and cmp_concept.png. Update NOTES.md. Write ONLY into this folder.
   Print DONE at the end.
