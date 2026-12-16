# Task: a 3D lapidary's grinding machine for the game Gemcore (Godot 4.7, mobile)

Model it in Blender 5.2 (`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`, run headless with
`-b -P script.py`), write everything into THIS folder only.

Reference: `ref_machine.png` (crop) and `ref_scene.png` (the whole painted workshop it must fit into). Match the
painted machine closely: an old 19th-century lapidary's lap —
- a short heavy cast-iron base, round-ish, dark green-black with brass trim and ornate cast scroll feet, a brass
  maker's plate on its front;
- a horizontal polished steel lap disc on top with fine concentric grooves and a small brass hub in the middle;
- a tall brass drip can on a little arm over the disc (back left);
- a large spoked cast-iron flywheel with a hand crank on the right, joined to the base by a leather belt.

Requirements:
- Units: the disc's radius is exactly 1.0, the disc's top surface centre is the origin (0, 0, 0); Y up in the glTF
  (Blender Z up is fine, export with +Y up). The base stands below, its feet at about y = -0.45.
- Separate named objects (so the game can turn them): `Base`, `Disc` (its pivot on its axis, it turns round Y),
  `Hub`, `Flywheel` (its pivot on its own axle — say which axis it turns round), `Crank`, `Belt`, `DripCan`.
- Low poly for phones: under 25 000 triangles all together, bevels where they catch the light.
- Materials PBR, textures baked to PNG (base colour, roughness, metallic, normal), 1024 px, a slightly painterly
  look matching the reference (warm worn brass, dark cast iron with green tint, polished steel disc with grooves in
  the normal map).
- Export `machine.glb` (embedded textures) here.
- Render preview images with Eevee/Cycles: `preview_34.png` (three-quarter from the front, a little above, as in
  the reference) and `preview_front.png` (straight from the front, eye level slightly above the disc), on a dark
  warm background with a warm key light from the top left.
- Write `NOTES.md`: object names, pivots, flywheel axis, triangle count, what you could not do.
