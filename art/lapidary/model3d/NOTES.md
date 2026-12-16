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
| DripCan | (-1.15, 0, -0.095) | Fixed at the support post | 4,180 |

**20,742 triangles** across eight glTF primitives. The wheel axle points along Vector3(0.916, 0, 0.401).normalized(). Apply the same angle to both nodes in their common parent space. For example, in Godot 4 with the imported root as the script owner

```gdscript
func set_angles(lap_angle: float, wheel_angle: float) -> void:
    var axle := Vector3(0.916, 0.0, 0.401).normalized()
    $Flywheel.quaternion = Quaternion(axle, wheel_angle)
    $Crank.quaternion = $Flywheel.quaternion
    $Disc.quaternion = Quaternion(Vector3.UP, lap_angle)
    $Hub.quaternion = $Disc.quaternion
```

## Materials and build

Two procedural texture sets are baked to 1024 x 1024 PNGs. The lap set carries the concentric tool marks in tangent-space normals. The foundry atlas covers the remaining finishes. Each material embeds sRGB color, linear normal and packed linear MR (green roughness, blue metallic). Separate grayscale maps are included for editing. No external images are needed at runtime.

Run textures.py with Python, NumPy and Pillow to regenerate the PNGs. Run Blender 5.2 in background mode with --factory-startup -P script.py to rebuild the GLB and both Cycles previews. Run python verify.py from this directory to check the exported mesh data and embedded PNGs.

## Scope and checks

The scrollwork and wear are approximations of the painted references. The maker plate is blank. The file contains no animation clips, moving water or simulated belt motion. The studio floor, lights and cameras appear only in the previews. The exported GLB was checked for geometry, dimensions, node count, texture dimensions and finite vertex attributes. Godot import and performance on a phone were not tested.
