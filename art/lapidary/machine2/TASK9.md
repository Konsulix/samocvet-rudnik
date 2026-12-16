# Task 9: back to v7, with only two parts from v8

The user prefers the v7 model (rough cast iron with wear, matte brass, the casting character) over the smooth v8 —
v8 looked like a shiny copper toy. `cmp_v7_v8.png`: left v7, right v8. The files script.py, textures.py, verify.py,
collision.py, NOTES.md in this folder are now the v7 ones again; the v8 ones are *_v8.* for reference.

Build v7 EXACTLY as it was (all its geometry, materials, textures, roughness, wear, colours, the plate, ruby, hand,
drive) and change ONLY:
1. The claws: take the smooth tapered curved claws of v8 (geometry and smooth shading), but with v7's brass
   material (matte, worn, darker in the recesses) — not v8's shiny copper.
2. The leg ribs: replace v7's thin flat brass blades by v8's rounded cast half-round beads running down the legs into
   the paws — again in v7's matte worn brass.
Nothing else may change (no other smoothing, no material changes). Re-run verify.py and collision.py.
Render `preview_close.png` (the same close-up as before: plate and two front paws) and `cmp_v9.png` (v7 close-up from
cmp_v7_v8.png left, your new one right), plus the usual previews; update NOTES.md. Write ONLY into this folder.
Print DONE at the end.
