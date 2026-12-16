# Concept B · v11 front-left paw clearance

Import **machine.glb** as a scene. The file is **2,114,424 bytes** with **24,934 triangles**, 14 mesh nodes, two empties and 18 embedded JPEGs. All scales are one. Only Hand has a nonidentity rest rotation. There are no baked animation clips. The lap has radius 1 with its working face at Y = 0. +Y is up, +Z faces the player, and the feet stand at Y = **−0.760**. The fixed guard spans radii 1.008–1.054 and reaches Y = 0.041.

For a tabletop at world Y = 0, place the machine origin at Y = 0.760 at unit scale. This raises the origin by 0.248 relative to v2. The drum extends from Y = −0.108 down to −0.596. Its mouldings continue around the left drive housing. The broad shoulders narrow into short iron legs with brass ribs. Each diagonal paw has four rounded toes with flat soles at the same height. The complete left drive moved 0.590 along −Z from v10. The window still faces +Z and spans X = −1.545 to −0.928 at Z = 0.421. The back edge of the front-left shoulder is at Z = 0.583092, leaving 0.162092 in depth to the housing face. The projecting trim ends at Z = 0.439. The drum curves into the wing between the two left legs.

## Pivots and drive

Coordinates below are glTF machine coordinates. Positive rotations follow the right-hand rule about the listed positive axis. Apply the signed multiple of the accumulated crank angle to each node independently.

| Node | Pivot (X, Y, Z) | Axis | Turns per crank turn | Triangles |
|---|---|---|---:|---:|
| Base | (0, 0, 0) | fixed | 0 | 6,636 |
| Guard | (0, 0, 0) | fixed | 0 | 1,408 |
| Crank | (−1.69, 0.45, −0.930) | +X | 1 | 756 |
| Hand | (−2.070000, 0.11958155, −0.76349575) | translate | 0 | 3,470 |
| Hand/ArmTop | (−2.192, 1.62458155, −1.03749575) | follows Hand | 0 | 0 |
| Flywheel | (−1.69, 0.45, −0.930) | +X | 1 | 2,426 |
| Belt | (−1.69, −0.305, 0.220) | UV scroll only | 0 | 624 |
| Pulley | (−1.69, −0.305, 0.220) | +X | 357/62 | 1,264 |
| GearA | (−1.33, −0.305, 0.337) | +Z | −357/62 | 1,800 |
| GearB | (−1.114, −0.305, 0.337) | +Z | 399/62 | 1,720 |
| Shaft | (−1.114, −0.305, 0) | +X | −399/62 | 1,328 |
| Spindle | (0, 0, 0) | +Y | −399/62 | 688 |
| Disc | (0, 0, 0) | +Y | −399/62 | 576 |
| Hub | (0, 0, 0) | +Y | −399/62 | 224 |
| DripCan | (−0.936, 0, −0.665) | fixed | 0 | 2,014 |
| DripCan/DripTip | (0.18, 0.27, 0.55) | fixed empty | 0 | 0 |

The casting wraps around the lap and extends left to the drive. The inspection port opens directly into that shell. Its recessed brass wheels are the 19- and 17-tooth spur pair. Three straight bevel pairs route torque between the offset axes. Each shaft, its keyed wheels and any end fasteners are part of the corresponding rotating mesh. The journal sleeves and their supports belong to Base.

1. The open belt turns Pulley in the same sense as Flywheel. The input miter pair meets at (−1.33, −0.305, 0.220), with cones extending along −X and −Z. GearA turns opposite the pulley in the positive-axis convention.
2. GearA and GearB have pitch radii 0.114 and 0.102, module 0.012, circular pitch 0.012π and centre distance 0.216. The external mesh multiplies speed by −19/17.
3. GearB carries a rear bevel at (−1.114, −0.305, 0). Its +Z cone drives the +X cone of Shaft at −1.
4. At (0, −0.305, 0), the −X cone of Shaft drives the +Y spindle cone at +1. The spindle ends at the underside of the steel lap. The output is −399/62, approximately −6.435484 revolutions per crank revolution.

All miter meshes are 16:16 with 45° pitch cones, outer pitch radius 0.083, outer module 0.010375 and inner scale 0.61. Tooth flanks sample a 20° involute with backlash. Bevel teeth use the equivalent back-cone tooth count 16√2 and taper toward the shared apex. Rest phases are modeled. These are polygonal approximations for a game, without load, wear or lubrication simulation.

## Moving the hand

Hand is a top-level sibling of Crank. Its origin is the centre of the gripping area on the tapered wood, 0.380 out from the crank plane through the axle pivot. At angle zero the grip centre is **(−2.070000, 0.11958155, −0.76349575)**. The axle passes through **(−1.69, 0.45, −0.930)** with positive axis **(1, 0, 0)**. The orbit radius is **0.370**.

Keep the imported hand basis (180° around Y). Local +X points away from the wheel along machine −X, +Y points up and local −Z points toward the player. The forearm rises to a bent elbow. The upper arm extends up, left and away from the player. Set position in machine space every frame using the code below. Keep the basis constant for the tested motion. The bare Spirit material is opaque. Apply the ghost shader in the game.

Attach the ghost flame to **$Hand/ArmTop**. Its local translation is **(0.122, 1.505, 0.274)**. At crank angle zero its machine position is **(−2.192, 1.62458155, −1.03749575)**. The anchor sits in the mouth of the torn end. The rim folds into a recessed cap to keep the surface closed. The highest point is 1.6064 above the grip.

## Belt and water

The open belt is centred in X = −1.69. The strap retains its v3 width of 0.030. Both wheels have a 0.036-wide groove floor with sloping sides. The large wheel has a maximum diameter of 1.468 including the brass trim. Groove floors are 0.708 and 0.118. Nominal leather thickness is 0.012, giving pitch radii 0.714 and 0.124. Straight spans are common external tangents. The inside skin has up to 0.0007 radial relief to clear the chord approximation. The analytical pitch length is 5.64118472. U runs 0–16 per loop with +U travelling down the front span from flywheel to pulley, around the small pulley, and back along the lower span. V crosses the width. Enable repeat and sample all three belt maps at UV minus vec2(travel, 0.0).

~~~gdscript
func set_crank(angle: float) -> float:
    var input_angle := angle * 357.0 / 62.0
    var output_angle := angle * 399.0 / 62.0
    $Crank.quaternion = Quaternion(Vector3.RIGHT, angle)
    var grip0 := Vector3(-2.07, 0.11958155, -0.76349575)
    $Hand.position = $Crank.position + $Crank.quaternion * (grip0 - $Crank.position)
    $Flywheel.quaternion = $Crank.quaternion
    $Pulley.quaternion = Quaternion(Vector3.RIGHT, input_angle)
    $GearA.quaternion = Quaternion(Vector3.BACK, -input_angle)
    $GearB.quaternion = Quaternion(Vector3.BACK, output_angle)
    $Shaft.quaternion = Quaternion(Vector3.RIGHT, -output_angle)
    $Spindle.quaternion = Quaternion(Vector3.UP, -output_angle)
    $Disc.quaternion = $Spindle.quaternion
    $Hub.quaternion = $Spindle.quaternion
    return fposmod(angle * 0.714 * 16.0 / 5.64118472, 1.0)
~~~

Supply unwrapped radians. Vector3.BACK is +Z. The return value is the belt shader's travel uniform.

The physical post stands on a rear socket at X = −0.403, Z = −1.080. The fixed DripCan node retains its original origin for scene compatibility. The can axis is at X = −0.524, Z = −0.240. The spout reaches 1.058 units horizontally from this point.

Spawn at $DripCan/DripTip.global_position. The empty's **local** translation is (1.116, 0.27, 1.215). In machine space the mouth is **(0.18, 0.27, 0.55)** and the vertical landing point is **(0.18, 0, 0.55)**. The drop line is 0.3534 units horizontally from the stone centre, leaving 0.1334 beyond a radius of 0.22. The arm stays entirely to the left of the stone.

## Reproduction and tests

Run build.ps1 here with Python, NumPy, Pillow and Blender 5.2. textures.py generates the maps. The lap uses 1024² textures, the plate 1024 × 512 and the other four textured materials 512². Base colour is sRGB. Normals and packed roughness (G) and metallic (B) are linear. The decoded lap averages 0.220 roughness and 0.994 metallic. script.py exports before adding the studio, water and stone, then renders thirteen Cycles views. panels.py joins the two crank views and the two foot views into inspection pairs. The game camera looks from (0.3, 0.7, 2.6) at (0.35, 0, 0.45). Its pale radius-0.2 octahedron is centred on (0.50, 0.26, 0.40).

verify.py reads the GLB and checks transforms, budgets, maps, lap, belt, spur outlines, nozzle and PNG integrity. collision.py reimports the GLB in Blender. It checks each gear mesh at 241 positions across one tooth pitch, verifies that half a pitch of intentional misalignment causes interference, and samples each rotating mesh against the fixed parts at 72 angles. The three flush mounting interfaces are excluded from the rest-pose pair test (disc/hub, crank/flywheel, post/base). These are sampled surface checks. Godot import and mobile frame time have not been tested.

## Front layout and visual review

Hand is one connected, smooth, closed surface with a single plain Spirit material. The wider palm, four curled fingers, thumb, wrist, elbow and torn upper arm share 3,470 triangles. The arm is shown opaque in preview_hand.png at 0 and 180 degrees. Both views follow the grip. The game supplies the flame and transparency.

The tablet has a stepped brass frame, sloped letter walls and raised faces 0.017 above the field. The faces and field share the same worn brass maps. Grime in the field follows the letter contours in lettering.py. The O is a hexagonal brilliant with a flat table facing +Z, six star facets, six kites and twelve outer facets. Six glossy red shades (roughness 0.105) simulate internal reflections in opaque glTF. The thin brass bezel measures 0.10566 high, within the 0.1088 lettering height. See preview_plate.png for the updated close-up. All views use the v7 ruby. Fine wear and letter counters will lose detail at the size in ingame_v5.webp.

All four feet are reflections of one casting. The vertical shoulder axes stand at radius 1.012 and point outward at 45° from the front or rear axis (|X| = |Z| = 1.012/√2). The soles have 40 matching points per foot at Y = −0.760. Claw tips reach −0.759. preview_paws.png isolates the four castings from below-front and removes the upper legs for a top view of the pads.

The pulley, input bevels, spur pair, flywheel, belt, crank, hand and their supports moved together. GearB's longitudinal axle now runs from Z = 0.047 to 0.358. The rear bevel intersection, transverse shaft and spindle stayed fixed. The belt centre distance, pitch length, wheel diameters and signed speed ratios are unchanged.

preview_paw.png uses a +0.5 radian rotation about machine +Y. The camera looks from (0, 3.90625, 10.625) toward (0, 0.375, −0.46875). The 840 x 510 film crop uses width 3.08 at the target and Blender shifts (−0.117, −0.34) to match the supplied framing. cmp_paw.png pairs the original game capture on the left with the new Cycles render on the right. The lighting, floor and placeholder stone are from the Blender preview scene.

preview_close.png widens the close-up to include the full window and both front paws. cmp_room.png shows crowded_close.png on the left and the new render on the right. preview_ingame.png adds a wider front view with the stone and water. preview_game.png retains the original game camera.

verify.py checks the ArmTop parent and offset, paired hand edges, connectivity, normals, mirrored soles, texture data, drive dimensions, budgets and preview integrity. collision.py also checks hand self-intersections and the translating hand at 144 crank angles. All clearance and engagement tests passed on the exported GLB.

## Comparison with concept B

cmp_concept.png pairs the illustration with the three-quarter render. comparison.png includes the front, overhead, gear and game views. The fixed drive puts the handle lower than in the illustration. The belt separates into two tangent runs and the flat inspection housing projects beyond the drum. The rear post and steep tube preserve the existing nozzle position. The taller framing includes the whole arm. The original game camera still crops much of the drive and reservoir. Both game previews include the drop and placeholder stone.
