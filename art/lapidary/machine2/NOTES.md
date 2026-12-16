# Gemcore lapidary machine · concept B

Import machine.glb as a scene. The file contains 11 mesh nodes, one empty and 15 embedded JPEGs. Total size is **1,882,432 bytes** for **24,618 triangles**. All nodes have identity rotation and unit scale at rest.

## Placement

Coordinates are in glTF / Godot space. +Y is up, +Z faces the player and the crank sits on the left. The steel working surface has radius 1.0 at Y = 0. The brass guard starts at radius 1.008 and rises to Y = 0.041. The paws rest at Y = −0.512.

| Node | Pivot in machine coordinates (X, Y, Z) | Axis and signed turns per crank turn | Triangles |
|---|---|---|---:|
| Base | (0, 0, 0) | Fixed chassis, feet and bearings | 9,606 |
| Disc | (0, 0, 0) | +Y, −238/31 | 1,024 |
| Hub | (0, 0, 0) | +Y, match Disc | 640 |
| Guard | (0, 0, 0) | Fixed | 2,112 |
| Flywheel | (−1.29, 0.45, −0.18) | +X, +1 | 3,136 |
| Crank | (−1.29, 0.45, −0.18) | +X, +1 | 644 |
| Belt | (−1.29, −0.305, 0.82) | Fixed mesh, scroll UVs | 624 |
| Pulley | (−1.29, −0.305, 0.82) | +X, +357/62 | 1,184 |
| GearA | (−0.999, −0.292, 0.86) | +Z, +357/62, 16 teeth | 692 |
| GearB | (−0.789, −0.292, 0.86) | +Z, −238/31, 12 teeth | 628 |
| DripCan | (−0.91, 0, −0.655) | Fixed swivel post and can | 4,328 |
| DripCan/DripTip | (0.45, 0.25, 0.35) | Empty at the nozzle mouth | 0 |

Use $DripCan/DripTip.global_position to spawn water. Its translation relative to DripCan is (1.36, 0.25, 1.005). A vertical drop lands at (0.45, 0, 0.35), radius 0.5701.

## Synchronization

Use right-handed angles around the positive axes in the table. The turn ratio for Flywheel, Pulley, GearA, GearB and Disc is **1 : 5.758065 : 5.758065 : −7.677419 : −7.677419**. The open belt runs in the plane X = −1.29. The groove floors have radii 0.708 and 0.118. With 0.012 leather thickness the pitch radii are 0.714 and 0.124. The cogs have pitch radii 0.120 and 0.090 and centre separation 0.210. Their rest phase is built into the meshes.

The concept leaves the enclosed transmission unspecified. For animation I assumed 1:1 right-angle drives from Pulley to GearA and from GearB to Disc, each preserving the signed angle on its new axis. The internal shafts and bevel gears are omitted. GearA follows the pulley and GearB reverses at 4/3 speed.

~~~gdscript
func set_crank(angle: float) -> void:
    var pulley := angle * 357.0 / 62.0
    var spindle := -pulley * 4.0 / 3.0
    $Flywheel.quaternion = Quaternion(Vector3.RIGHT, angle)
    $Crank.quaternion = $Flywheel.quaternion
    $Pulley.quaternion = Quaternion(Vector3.RIGHT, pulley)
    $GearA.quaternion = Quaternion(Vector3.BACK, pulley)
    $GearB.quaternion = Quaternion(Vector3.BACK, spindle)
    $Disc.quaternion = Quaternion(Vector3.UP, spindle)
    $Hub.quaternion = $Disc.quaternion
~~~

Vector3.BACK means +Z. Supply an accumulated angle in radians, including whole turns.

**Belt +U runs from flywheel to pulley on the upper/front span**, wraps around the pulley and returns to the flywheel on the lower span. This corresponds to positive +X rotation. U increases from 0 to 16 over a 5.421992245-unit circuit. V spans 0 to 1 across the leather. Keep repeat enabled and sample all three belt textures at UV minus vec2(travel, 0.0), where travel = angle * 0.714 * 16.0 / 5.421992245. Reduce travel modulo 1 for the shader.

## Materials and reproduction

The lap uses 1024 × 1024 cool steel maps with concentric normal and roughness variations, metallic set to 1 before JPEG compression and mean decoded roughness 0.220. Iron, brass, leather and wood use 512 × 512 maps. Colour is sRGB. Tangent normals and packed roughness (green) and metallic (blue) use linear data. Provide neutral environment reflections alongside warm game lights.

Run from this directory with Python, Pillow, NumPy and Blender 5.2 installed.

~~~powershell
python textures.py
& 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe' -b --factory-startup -P script.py
python verify.py
~~~

The Blender script exports before adding the studio and renders four Cycles PNGs. The cutting view uses eye (0.15, 0.7, 2.6) and target (−0.045, −0.055, 0.34) to keep both gears and the front-right work area in frame. The verifier reads the binary GLB directly, checks the budgets, transforms, map dimensions, belt path and lap dimensions, and tests the exported tooth outlines at 721 phases across one tooth pitch.

The paw castings and foliage are stylized. The plate is blank as in the reference. The model contains no animation clips, stone, water effects or game UI. I did not test Godot import or mobile performance.
