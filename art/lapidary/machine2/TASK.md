# Task: the lapidary machine, take 2 — model concept B (Gemcore, Godot 4.7, mobile)

Model in Blender 5.2 (`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`, headless `-b --factory-startup -P`)
the machine of `concept_b.png` (the compact one: closed cast-iron base with lion's-paw feet and a brass maker's plate,
horizontal steel lap with a brass splash-guard ring, brass drip can on a swivel arm, a big spoked flywheel with a hand
crank on the LEFT, a leather belt from the flywheel down to a small pulley at the base's left end, next to it a pair of
brass cog wheels in an opening of the base). Follow its views (front, right side, top, three-quarter) and its two game
frames. `markup_both.png` shows the game's frames: in the cutting frame the camera is close on the disc's front-right;
the drip nozzle must hang right over that area.
Write ONLY into this folder. `notes_model1.md` is the notes of the first model we made (same pipeline worked well:
script.py building everything, textures.py baking PNG/JPEG maps, verify.py checking the glb) — reuse the approach.

Lessons from the first model (must hold):
- Units: the disc's radius exactly 1.0, the disc's working top centre at the origin (0, 0, 0), +Y up in glTF, the
  maker's plate facing +Z (towards the player). Feet at about y = -0.5.
- Steel must read as cool neutral grey steel even under warm orange light: neutral/slightly blue base colour,
  metallic 1, roughness ~0.22 varied by the concentric grooves; brass warm; cast iron dark green-black.
- Separate nodes, each with its pivot ON ITS OWN AXIS of turning, identity rotation and unit scale at rest:
  `Base` (fixed), `Disc` (+Y axis through origin), `Hub` (with the disc), `Guard` (the splash ring, fixed),
  `Flywheel` and `Crank` (one common axle — state its exact direction), `Belt` (fixed loop mesh; its UV U runs
  continuously ALONG the loop 0..N, V across, a stitched leather texture repeating along U — say which way +U goes),
  `Pulley` (on its own axle, state it), `GearA` and `GearB` (the two cogs, each on its own axle — state both axes,
  their tooth counts and which way each turns relative to the pulley), `DripCan` (fixed) with an empty `DripTip`
  exactly at the nozzle opening, the nozzle tip above the disc at about (0.45, 0.25, 0.35) — over the front-right
  working area.
- Make the drive consistent: the belt really wraps the flywheel's groove and the pulley (same plane), gear teeth mesh.
  Give the turn ratios in NOTES.md (flywheel : pulley : gears : disc) so the game turns them in step.
- Under 25 000 triangles; textures 1024 for the disc, 512 for the rest, JPEG inside the glb; file under 3 MB.
- Export `machine.glb`; render `preview_34.png`, `preview_front.png`, `preview_top.png` (Cycles, dark warm
  background, warm key from top-left), and `preview_game.png`: the camera of the game's cutting frame — a camera
  looking at the disc's front-right area from the front, slightly above (eye about 0.7 above the disc top, 2.6 in
  front), so we see the disc large, the nozzle over that area and the base front with the cogs below.
- Write NOTES.md: nodes, pivots, axes, ratios, belt U direction, DripTip position, triangle count, file size, what
  you could not do. Print DONE at the end.
