# Task 6: the arm, the plate, the paws (mechanics stay as they are)

Same rules: KEEP the verified drive, node names, pivots, axes, ratios, belt, gear window, DripTip, units, feet at
Y = -0.760, budgets (< 25 000 triangles, < 3 MB). Re-run verify.py and collision.py. `ingame_v5.webp` is the game now
(choosing frame; the hand at the far left is drawn as a pale ghost).

1. THE ARM (node `Hand`, origin still the centre of the grip, same rest grip point, still one smooth closed mesh,
   plain material, it is moved by the game along the crank's circle without turning): it must read as a magical
   being's arm. Make it much LONGER: the hand gripping the handle, the forearm, the elbow and the upper arm, the arm
   coming DOWN to the crank from ABOVE and slightly behind (from up and back-left, not from the left side — the space
   left of the flywheel is the screen's edge), total length about 1.6 machine units, slightly larger hand (x1.3), lean
   bony fingers. Its upper end is open/torn — the game puts a ghost flame there. Add an empty `ArmTop` at the centre of
   that upper end (as a child of Hand, so it moves with it). It must not hit the machine at any crank angle (test as
   before). Up to 4 000 triangles (take them from elsewhere if needed).
2. THE PLATE: the GEMCORE lettering reads like a printed sticker. Make it real cast/engraved brass: the plate is a
   raised cast brass tablet with a moulded bevelled frame (geometry), the letters RAISED in geometry (or at least
   deeply relief-mapped) in the SAME worn brass as the plate, catching light on their tops, with dark grime in the
   recesses around them — no flat dark outlines, no different colour of letter faces; the ruby O is a real small
   cabochon. It must read at small size in the game.
3. THE PAWS look crooked in the game. Check them: all four must stand flat on Y = -0.760 (soles level), be the same
   size, symmetric left/right, each turned outward along the diagonal from the drum's centre at the same angle, the
   legs straight down from the shoulders, not twisted. Render `preview_paws.png` (from below-front, and a top view of
   the feet) to prove it.
4. Renders as before + `preview_hand.png` (the whole arm on the crank, at crank angles 0 and 180 side by side) and
   `preview_plate.png`. Update NOTES.md (the ArmTop position at crank angle 0, in machine space, and in Hand's local).
Write ONLY into this folder. Print DONE at the end.
