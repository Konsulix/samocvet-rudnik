# Task 3: third iteration — make the model look like concept B (mechanics stay as they are)

Your second model (previews_v2.png, NOTES_v2.md, comparison.png) has a correct, verified drive — KEEP all of it:
the drive train, ratios, node names, pivots, axes, the gear window position, the belt plane, DripTip landing point
(0.18, 0, 0.55), units (disc radius 1, top y 0, +Z to the player, crank on the left), budgets (< 25 000 triangles,
< 3 MB; if you need triangles, take them from hidden insides). Re-run verify.py and collision.py at the end.

`cmp_final.png` puts side by side: the concept (left), your render (middle), the model in the game (right). The look
is far from the concept. Fix, in this order:
1. BASE: in the concept the base is a tall, rounded cast-iron DRUM under the disc (its height about 0.55 of the
   disc radius, its wall slightly bellied, a heavy moulded rim under the guard and a moulded plinth at the bottom),
   with "shoulders" where the four legs come out, and the drive housing on the left joined into it as one casting.
   Yours is a low flat slab: the disc looks laid on a tray. Rebuild the base's silhouette like the concept. If its
   height changes, the feet's Y changes — say the new value in NOTES.md.
2. PAWS: real sculpted cast lion paws at the four corners (as in the concept: a leg coming down from the shoulder,
   a paw with 4 distinct rounded toes and knuckles), brass. Yours are smooth gold blobs.
3. DECOR: brass beading along the moulded rims, cast acanthus scrolls on the drum's front either side of the maker's
   plate, framed window around the gears, worn edges — as in the concept. Normal-map detail is fine for the small
   scrollwork.
4. BELT: much narrower (about a third of now), running IN a groove in the flywheel's rim (the rim has a V/U groove),
   not wrapped round the outside like a tyre; the two runs as in the concept.
5. DRIP CAN: on its own tall brass post standing right beside the disc's guard (back left), the swivel arm short,
   reaching to the same nozzle point; can shaped like the concept (domed lid with a knob, embossed leaf).
6. Proportions: flywheel diameter and position as in the concept relative to the disc.
7. Renders: preview_34.png, preview_front.png, preview_top.png, preview_gears.png, preview_game.png (as before) and
   cmp_concept.png — your three-quarter render placed next to the concept's three-quarter view at the same angle.
   Look at it yourself and iterate until the silhouettes match; list remaining differences honestly in NOTES.md.
Write ONLY into this folder. Print DONE at the end.
