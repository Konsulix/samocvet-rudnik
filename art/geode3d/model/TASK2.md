# Task 2: the geode — second iteration (keep the pipeline, the node names, units, origins rule, mask channels)

Compare `cmp.png` (your first model) with `shell_e.png`. Fix these, keep everything else:
1. The rind is too smooth and brown, like a river pebble. The sheet's rind is CHARCOAL-BLACK scoria: dark grey-black
   with only a hint of warm brown, rough and open, full of vesicles — many pits of different sizes, the bigger ones
   real holes in the mesh (several mm deep, 1-4 mm wide, dense in places), the small ones in the normal map. Broad
   flat-ish planes meeting at soft but visible ridges (like the sheet's front view), not a round blob. Roughness high.
   Keep it readable under warm light (not pure black).
2. The veins: more of them, as a branching NETWORK like the sheet (a main vein crossing the front, branches, a few
   thin ones, wrapping round to the sides and back), pale grey-white, slightly raised/waxy, with ragged edges.
3. The split is too regular: the 8 cuts meet at one centre point like an orange cut into octants. Make an IRREGULAR
   fracture: Voronoi-like cells from scattered seeds (not symmetric), chunks of clearly different sizes and shapes,
   and the break surfaces NOT flat planes — rough, conchoidal, stepped (displace the cut surfaces with noise, same
   displacement on both sides so neighbours still fit exactly, no gaps, no overlaps). Prefer the boundaries to follow
   or cross the veins now and then (stones break along old veins), so the glowing lines on the surface and the real
   break lines often coincide.
4. Break faces: fresher, slightly lighter dark grey stone with a granular texture and small vesicles, so a chunk reads
   as broken stone in the fraction of a second it is seen.
5. Keep the file smaller if you can: under ~5 MB (JPEG quality, the mask only as the separate PNG plus vertex colours).
Re-run verify.py, re-render the previews, preview_mask.png and cmp.png. Update NOTES.md. Print DONE.
