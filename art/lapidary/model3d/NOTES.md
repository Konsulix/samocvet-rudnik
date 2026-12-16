# Gemcore lapidary machine

Import machine.glb directly. The seven independent mesh nodes have identity rotations and unit scales. Coordinates below are in glTF / Godot space, with +Y up and the brass plate facing +Z. The lap has radius 1.0, its working surface is at Y = 0 and the lowest feet are at Y = -0.45.

| Node | Pivot (X, Y, Z) | Motion | Triangles |
| --- | --- | --- | ---: |
| Base | (0, 0, 0) | Fixed chassis and bearings | 10,582 |
| Disc | (0, 0, 0) | Rotate about +Y | 892 |
| Hub | (0, 0, 0) | Match Disc | 500 |
| Flywheel | (1.245, 0.382, -0.240) | Rotate about the inclined horizontal axle | 3,560 |
| Crank | (1.245, 0.382, -0.240) | Match Flywheel | 820 |
| Belt | (1.037545, -0.213, 0.520649) | Lower pulley centre. Keep the loop stationary | 208 |
| DripCan | (-1.15, 0, -0.095) | Fixed at the support post | 4,232 |
| DripCan/DripTip | (-0.734, 0.174, -0.095) | Empty at the centre of the spout opening | 0 |

**20,794 triangles** across eight glTF primitives, **2,406,268 bytes** including textures. The wheel axle points along Vector3(0.916, 0, 0.401).normalized(). Apply the same angle to both nodes in their common parent space. For example, in Godot 4 with the imported root as the script owner

```gdscript
func set_angles(lap_angle: float, wheel_angle: float) -> void:
    var axle := Vector3(0.916, 0.0, 0.401).normalized()
    $Flywheel.quaternion = Quaternion(axle, wheel_angle)
    $Crank.quaternion = $Flywheel.quaternion
    $Disc.quaternion = Quaternion(Vector3.UP, lap_angle)
    $Hub.quaternion = $Disc.quaternion
```

## Belt and water

The belt has a dedicated stitched leather material. U increases continuously from 0 to 8 in proportion to distance along the loop. V spans 0 to 1 across the width. **+U runs toward the flywheel on the upper span** and back to the lower pulley on the bottom span. Keep texture repeat enabled. To move the stitches in the +U direction, sample all three belt maps at `UV - vec2(travel, 0.0)`. Increase `travel` by 1 for one texture repeat or 8 for a full circuit.

Spawn drops at `$DripCan/DripTip.global_position`. The marker sits at local (0.416, 0.174, 0) relative to DripCan, 0.174 above the working surface and 0.740 from the disc axis horizontally.

## Materials and build

The 1024 × 1024 lap maps use cool steel with metallic 1 and roughness near 0.22. Concentric grooves vary the normals and roughness. A faint wet grit band sits near radius 0.49. The 512 × 512 foundry atlas includes the steel rim and brass hub. The belt maps are also 512 × 512. Each material embeds three opaque JPEGs with sRGB colour, linear tangent-space normals and linear packed MR (green roughness, blue metallic). No external images are needed at runtime.

From this directory run `python textures.py` with NumPy and Pillow to regenerate editable PNGs and the JPEG inputs. Run Blender 5.2 in background mode with `--factory-startup -P script.py` to rebuild the GLB and both Cycles previews. Run `python verify.py` to check the exported geometry, pivots, belt UVs, spout marker, texture formats and size budgets.

## Scope and checks

The scrollwork and wear are approximations of the painted references. The maker plate is blank. The file contains no animation clips, moving water or simulated belt motion. The studio floor, lights and cameras appear only in the previews. The exported GLB was checked for geometry, dimensions, node count, texture dimensions and finite vertex attributes. Godot import and performance on a phone were not tested.
