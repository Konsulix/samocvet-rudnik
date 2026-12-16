# Task: the geode cracked open at a level's end — 3D model (Gemcore, Godot 4.7, mobile)

Model in Blender 5.2 (`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`, headless `-b --factory-startup -P`)
the closed geode stone of `shell_e.png`: a charcoal-black volcanic rind, rough and finely pitted like scoria, broad
faceted planes, thin pale grey-white mineral veins crossing it like old healed cracks. Follow its front, right side,
back and top views and its exploded view (8 chunks). Write ONLY into this folder. Pipeline that worked before:
script.py builds everything, textures.py bakes the maps, verify.py checks the glb; reuse that approach.

How the game uses it (so you know what matters): at the end of a level the stone lies big in the middle of a dark
phone screen under a warm light and turns slowly. The player taps it 1-3 times: glowing cracks run over the rind
(drawn by the game's own shader on `Whole`), light leaks out; on the last tap `Whole` is hidden and the 8 chunks fly
apart in a burst of light. Nothing inside the stone is ever shown. The camera sees it close: the rind's look matters
most, the break faces only for a fraction of a second.

Must hold:
- Units: the stone about 2.0 wide (left-right), its centre at the origin, +Y up in glTF, its front (the FRONT view of
  the sheet) facing +Z. Slightly flatter bottom. A real stone: irregular egg-round with broad planes and soft dents,
  NOT a noisy blob and NOT a low-poly toy; finely pitted surface (vesicles) in the normal map, a few real pits in the
  mesh. Rough matte rind (roughness ~0.85), the veins slightly waxy (roughness ~0.5), the rind must stay dark but
  readable under warm light (not pure black: dark charcoal grey with a little brown).
- Nodes, identity rotation and unit scale at rest:
  `Whole` — the closed stone in one mesh.
  `Chunk0` … `Chunk7` — the same stone broken into 8 irregular SOLID chunks of different sizes (a few large, a few
  small), each node's origin at its own chunk's centre of mass (the game pushes each outward from the stone's centre
  and spins it about its own origin). Together, at rest, the chunks must rebuild `Whole` exactly: their outer surface
  is Whole's surface (same shape, same UVs/look), no gaps and no overlaps between chunks. Break faces: rough fresh
  dark stone, a separate material `Break` with its own UVs.
- A MASK texture for the game's crack shader on `Whole` (export as `geode_mask.png`, 1024, same UVs as the rind,
  linear data): R = the white veins (1 on a vein, soft to 0 over ~1 mm), G = the chunk boundaries — where the break
  lines between chunks meet the outer surface: 1 exactly on the line, falling to 0 over about 0.08 units (so the
  game's cracks can run along the lines where the stone will actually split). Also bake into the vertex colours of
  `Whole`: R = vein, G = boundary (same as the mask, for a cheap fallback).
- Textures: rind colour, normal, roughness 1024; break 512; JPEG inside the glb; the mask also as a separate PNG
  next to it. No hard triangle cap, but it is a phone: aim for about 30-50k triangles for Whole and about the same for
  all chunks together; smooth silhouette.
- Export `geode.glb`; render (Cycles, dark warm background, warm key from top-left like the game):
  `preview_front.png`, `preview_34.png`, `preview_exploded.png` (chunks pushed apart ~0.6 outward, break faces seen),
  `preview_mask.png` (Whole showing the mask: veins in red, boundaries in green), and `cmp.png` — your front view next
  to the sheet's front view and your exploded view next to the sheet's exploded view.
- verify.py: check the glb loads, node names and transforms, that the chunks rebuild Whole (bounds and surface
  distance), that no chunk overlaps another, triangle counts, file size.
- Write NOTES.md: nodes, origins, units, UVs, the mask's channels, triangle counts, file size, what differs from the
  sheet, what you could not do. Print DONE at the end.
