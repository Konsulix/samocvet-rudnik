# Concept B · second machine

Import **machine.glb** as a scene. The file is **1,801,212 bytes** with **21,922 triangles**, 13 mesh nodes, one empty and 15 embedded JPEGs. All rest rotations are identity and scales are one. There are no baked animation clips. The lap has radius 1 with its working face at Y = 0. +Y is up, +Z faces the player, and the feet stand at Y = −0.512. The fixed guard spans radii 1.008–1.054 and reaches Y = 0.041.

## Pivots and drive

Coordinates below are glTF machine coordinates. Positive rotations follow the right-hand rule about the listed positive axis. Apply the signed multiple of the accumulated crank angle to each node independently.

| Node | Pivot (X, Y, Z) | Axis | Turns per crank turn | Triangles |
|---|---|---|---:|---:|
| Base | (0, 0, 0) | fixed | 0 | 6,590 |
| Guard | (0, 0, 0) | fixed | 0 | 1,584 |
| Crank | (−1.29, 0.45, −0.34) | +X | 1 | 644 |
| Flywheel | (−1.29, 0.45, −0.34) | +X | 1 | 2,560 |
| Belt | (−1.29, −0.305, 0.765) | UV scroll only | 0 | 624 |
| Pulley | (−1.29, −0.305, 0.765) | +X | 357/62 | 1,344 |
| GearA | (−0.93, −0.305, 0.882) | +Z | −357/62 | 1,380 |
| GearB | (−0.714, −0.305, 0.882) | +Z | 399/62 | 1,324 |
| Shaft | (−0.714, −0.305, 0) | +X | −399/62 | 944 |
| Spindle | (0, 0, 0) | +Y | −399/62 | 496 |
| Disc | (0, 0, 0) | +Y | −399/62 | 1,024 |
| Hub | (0, 0, 0) | +Y | −399/62 | 384 |
| DripCan | (−0.936, 0, −0.665) | fixed | 0 | 3,024 |
| DripCan/DripTip | (0.18, 0.27, 0.55) | fixed empty | 0 | 0 |

The casting wraps around the lap and extends left to the drive. The inspection port opens directly into that shell. Its recessed brass wheels are the 19- and 17-tooth spur pair. Three straight bevel pairs route torque between the offset axes. Each shaft, its keyed wheels and any end fasteners are part of the corresponding rotating mesh. The journal sleeves and their supports belong to Base.

1. The open belt turns Pulley in the same sense as Flywheel. The input miter pair meets at (−0.93, −0.305, 0.765), with cones extending along −X and −Z. GearA turns opposite the pulley in the positive-axis convention.
2. GearA and GearB have pitch radii 0.114 and 0.102, module 0.012, circular pitch 0.012π and centre distance 0.216. The external mesh multiplies speed by −19/17.
3. GearB carries a rear bevel at (−0.714, −0.305, 0). Its +Z cone drives the +X cone of Shaft at −1.
4. At (0, −0.305, 0), the −X cone of Shaft drives the +Y spindle cone at +1. The spindle ends at the underside of the steel lap. The output is −399/62, approximately −6.435484 revolutions per crank revolution.

All miter meshes are 16:16 with 45° pitch cones, outer pitch radius 0.083, outer module 0.010375 and inner scale 0.61. Tooth flanks sample a 20° involute with backlash. Bevel teeth use the equivalent back-cone tooth count 16√2 and taper toward the shared apex. Rest phases are modeled. These are polygonal approximations for a game, without load, wear or lubrication simulation.

## Belt and water

The open belt is centred in X = −1.29. Groove floors are 0.708 and 0.118. Nominal leather thickness is 0.012, giving pitch radii 0.714 and 0.124. Straight spans are common external tangents. The inside skin has up to 0.0007 radial relief to clear the chord approximation. The analytical pitch length is 5.57384510. U runs 0–16 per loop with +U travelling down the front span from flywheel to pulley, around the small pulley, and back along the lower span. V crosses the width. Enable repeat and sample all three belt maps at UV minus vec2(travel, 0.0).

~~~gdscript
func set_crank(angle: float) -> float:
    var input_angle := angle * 357.0 / 62.0
    var output_angle := angle * 399.0 / 62.0
    $Crank.quaternion = Quaternion(Vector3.RIGHT, angle)
    $Flywheel.quaternion = $Crank.quaternion
    $Pulley.quaternion = Quaternion(Vector3.RIGHT, input_angle)
    $GearA.quaternion = Quaternion(Vector3.BACK, -input_angle)
    $GearB.quaternion = Quaternion(Vector3.BACK, output_angle)
    $Shaft.quaternion = Quaternion(Vector3.RIGHT, -output_angle)
    $Spindle.quaternion = Quaternion(Vector3.UP, -output_angle)
    $Disc.quaternion = $Spindle.quaternion
    $Hub.quaternion = $Spindle.quaternion
    return fposmod(angle * 0.714 * 16.0 / 5.57384510, 1.0)
~~~

Supply unwrapped radians. Vector3.BACK is +Z. The return value is the belt shader's travel uniform.

Spawn at $DripCan/DripTip.global_position. The empty's **local** translation is (1.116, 0.27, 1.215). In machine space the mouth is **(0.18, 0.27, 0.55)** and the vertical landing point is **(0.18, 0, 0.55)**. The drop line is 0.3534 units horizontally from the stone centre, leaving 0.1334 beyond a radius of 0.22. The arm stays entirely to the left of the stone.

## Reproduction and tests

Run build.ps1 here with Python, NumPy, Pillow and Blender 5.2. textures.py generates the maps. The lap uses 1024² textures, the other four materials 512². Base colour is sRGB. Normals and packed roughness (G) and metallic (B) are linear. The decoded lap averages 0.220 roughness and 0.994 metallic. script.py exports before adding the studio, water and stone, then renders five Cycles views. The game camera looks from (0.3, 0.7, 2.6) at (0.35, 0, 0.45). Its pale radius-0.2 octahedron is centred on (0.50, 0.26, 0.40).

verify.py reads the GLB and checks transforms, budgets, maps, lap, belt, spur outlines, nozzle and PNG integrity. collision.py reimports the GLB in Blender. It checks each gear mesh at 241 positions across one tooth pitch, verifies that half a pitch of intentional misalignment causes interference, and samples each rotating mesh against the fixed parts at 72 angles. The three flush mounting interfaces are excluded from the rest-pose pair test (disc/hub, crank/flywheel, post/base). These are sampled surface checks. Godot import and mobile frame time have not been tested.

## Side-by-side review against concept_b.png

I compared the concept with the final three-quarter, front, gear, top and game views in comparison.png.

- The new casting has a broader, flatter left shoulder and straighter lower moulding. The recessed wheels have openwork-style dark inlays and more nearly equal diameters than the solid-faced illustrated cogs. The miter stages are enclosed.
- The leather wraps the outside of the wheel in a single plane. More leather is visible around the rim, and the two straight runs diverge farther than the near-parallel strips drawn beside the hub. The wheel hides more of the rear foot and post from the three-quarter camera.
- The broad three-toed paws have smoother caps and less ankle carving. The reference has more individually sculpted knuckles, scrollwork and distressed metal. The front plate is blank.
- The reservoir is farther inboard and the spout reaches farther toward the player than in the concept's top view. The game view shows a clear gap between the nozzle and the stone, with the drop just to the right of the hub in projection. The specified close camera crops the drive on the left.
- The studio has a plain warm backdrop. The workshop, UI, ripples and finished gemstone are absent. The drop and octahedron appear only in preview_game.png.
