# Task 8: make it smooth — no more faceting (mechanics stay as they are)

`rough_v7.png` (your current render, close-up) looks rough and clumsy: the claws and toes are faceted like cut with a
knife, the castings show flat facets catching light as separate slabs, the brass "ribs" down the legs are thin flat
blades, the cast iron texture is noisy and blotchy. Earlier I gave you a triangle budget — DROP IT: smoothness is the
goal now. Use as many triangles as curved surfaces need (up to about 200 000 in total; file size up to ~8 MB is fine).
KEEP: the verified drive, node names, pivots, axes, ratios, belt, gear window, DripTip, Hand/ArmTop, the GEMCORE
plate with the faceted ruby, units, feet at Y = -0.760. Re-run verify.py and collision.py.

1. Subdivide and smooth every cast/curved part: paws, toes, claws (smooth tapered curved claws, not faceted cones),
   legs, shoulders, drum mouldings, plinth, plate frame, scrolls, drip can, flywheel rim/spokes/boss, crank, hand.
2. Shading: smooth (weighted/custom) normals so curves are continuous and flat faces stay flat; small rounded bevels on
   all hard edges so edges catch a thin highlight instead of a hard line. No visible polygon facets at close range.
3. The leg ribs: replace the flat blades by rounded cast mouldings that belong to the leg (a raised half-round bead
   running down the front of each leg, merging into the paw), or remove them if they cannot read as cast.
4. Cast iron texture: calmer — even dark green-black with fine casting grain, wear (lighter, brass-showing or bare
   iron) only on edges and raised parts; no big blotches. Brass: smooth polished curvature reflections, darker in
   recesses.
5. Renders as before + `preview_close.png` — the same close-up as rough_v7.png (plate and two front paws) — and
   `cmp_smooth.png` with rough_v7.png on the left and preview_close.png on the right. Check it yourself; iterate until
   no facets show. Update NOTES.md (triangle count, size). Write ONLY into this folder. Print DONE at the end.
