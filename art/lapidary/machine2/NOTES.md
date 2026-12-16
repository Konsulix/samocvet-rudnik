# Concept B · fifth iteration

Import **machine.glb** as a scene. The file is **2,191,916 bytes** with **24,913 triangles**, 14 mesh nodes, one empty and 18 embedded JPEGs. All scales are one. Only Hand has a nonidentity rest rotation. There are no baked animation clips. The lap has radius 1 with its working face at Y = 0. +Y is up, +Z faces the player, and the feet stand at Y = **−0.760**. The fixed guard spans radii 1.008–1.054 and reaches Y = 0.041.

For a tabletop at world Y = 0, place the machine origin at Y = 0.760 at unit scale. This raises the origin by 0.248 relative to v2. The drum extends from Y = −0.108 down to −0.596. Its mouldings continue around the left drive housing. The broad shoulders narrow into short iron legs with brass ribs. Each diagonal paw has four rounded toes with flat soles at the same height. The gear opening retains its original bounds. All working pivots remain at their v2 positions.

## Pivots and drive

Coordinates below are glTF machine coordinates. Positive rotations follow the right-hand rule about the listed positive axis. Apply the signed multiple of the accumulated crank angle to each node independently.

| Node | Pivot (X, Y, Z) | Axis | Turns per crank turn | Triangles |
|---|---|---|---:|---:|
| Base | (0, 0, 0) | fixed | 0 | 6,875 |
| Guard | (0, 0, 0) | fixed | 0 | 1,408 |
| Crank | (−1.29, 0.45, −0.34) | +X | 1 | 756 |
| Hand | (−1.670000, 0.11958155, −0.17349575) | translate | 0 | 2,400 |
| Flywheel | (−1.29, 0.45, −0.34) | +X | 1 | 3,132 |
| Belt | (−1.29, −0.305, 0.765) | UV scroll only | 0 | 624 |
| Pulley | (−1.29, −0.305, 0.765) | +X | 357/62 | 1,264 |
| GearA | (−0.93, −0.305, 0.882) | +Z | −357/62 | 1,800 |
| GearB | (−0.714, −0.305, 0.882) | +Z | 399/62 | 1,720 |
| Shaft | (−0.714, −0.305, 0) | +X | −399/62 | 1,328 |
| Spindle | (0, 0, 0) | +Y | −399/62 | 688 |
| Disc | (0, 0, 0) | +Y | −399/62 | 576 |
| Hub | (0, 0, 0) | +Y | −399/62 | 288 |
| DripCan | (−0.936, 0, −0.665) | fixed | 0 | 2,054 |
| DripCan/DripTip | (0.18, 0.27, 0.55) | fixed empty | 0 | 0 |

The casting wraps around the lap and extends left to the drive. The inspection port opens directly into that shell. Its recessed brass wheels are the 19- and 17-tooth spur pair. Three straight bevel pairs route torque between the offset axes. Each shaft, its keyed wheels and any end fasteners are part of the corresponding rotating mesh. The journal sleeves and their supports belong to Base.

1. The open belt turns Pulley in the same sense as Flywheel. The input miter pair meets at (−0.93, −0.305, 0.765), with cones extending along −X and −Z. GearA turns opposite the pulley in the positive-axis convention.
2. GearA and GearB have pitch radii 0.114 and 0.102, module 0.012, circular pitch 0.012π and centre distance 0.216. The external mesh multiplies speed by −19/17.
3. GearB carries a rear bevel at (−0.714, −0.305, 0). Its +Z cone drives the +X cone of Shaft at −1.
4. At (0, −0.305, 0), the −X cone of Shaft drives the +Y spindle cone at +1. The spindle ends at the underside of the steel lap. The output is −399/62, approximately −6.435484 revolutions per crank revolution.

All miter meshes are 16:16 with 45° pitch cones, outer pitch radius 0.083, outer module 0.010375 and inner scale 0.61. Tooth flanks sample a 20° involute with backlash. Bevel teeth use the equivalent back-cone tooth count 16√2 and taper toward the shared apex. Rest phases are modeled. These are polygonal approximations for a game, without load, wear or lubrication simulation.

## Moving the hand

Hand is a top-level sibling of Crank. Its origin is the centre of the gripping area on the tapered wood, 0.380 out from the crank plane through the axle pivot. At angle zero the grip centre is **(−1.670000, 0.11958155, −0.17349575)**. The axle passes through **(−1.29, 0.45, −0.34)** with positive axis **(1, 0, 0)**. The orbit radius is **0.370**.

Keep the imported hand basis (180° around Y). Local +X points away from the wheel along machine −X, +Y points up and local −Z points toward the player. The forearm rises back toward the player. Set position in machine space every frame using the code below. Keep the basis constant for the tested motion. Any optional wrist roll should be applied relative to the rest basis around local X. The bare Spirit material is opaque. Apply the ghost shader in the game.

## Belt and water

The open belt is centred in X = −1.29. The strap retains its v3 width of 0.030. Both wheels have a 0.036-wide groove floor with sloping sides. The large wheel has a maximum diameter of 1.468 including the brass trim. Groove floors are 0.708 and 0.118. Nominal leather thickness is 0.012, giving pitch radii 0.714 and 0.124. Straight spans are common external tangents. The inside skin has up to 0.0007 radial relief to clear the chord approximation. The analytical pitch length is 5.57384510. U runs 0–16 per loop with +U travelling down the front span from flywheel to pulley, around the small pulley, and back along the lower span. V crosses the width. Enable repeat and sample all three belt maps at UV minus vec2(travel, 0.0).

~~~gdscript
func set_crank(angle: float) -> float:
    var input_angle := angle * 357.0 / 62.0
    var output_angle := angle * 399.0 / 62.0
    $Crank.quaternion = Quaternion(Vector3.RIGHT, angle)
    var grip0 := Vector3(-1.67, 0.11958155, -0.17349575)
    $Hand.position = $Crank.position + $Crank.quaternion * (grip0 - $Crank.position)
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

The physical post stands on a rear socket at X = −0.403, Z = −1.080. The fixed DripCan node retains its original origin for scene compatibility. The can axis is at X = −0.524, Z = −0.240. The spout reaches 1.058 units horizontally from this point.

Spawn at $DripCan/DripTip.global_position. The empty's **local** translation is (1.116, 0.27, 1.215). In machine space the mouth is **(0.18, 0.27, 0.55)** and the vertical landing point is **(0.18, 0, 0.55)**. The drop line is 0.3534 units horizontally from the stone centre, leaving 0.1334 beyond a radius of 0.22. The arm stays entirely to the left of the stone.

## Reproduction and tests

Run build.ps1 here with Python, NumPy, Pillow and Blender 5.2. textures.py generates the maps. The lap uses 1024² textures, the plate 1024 × 512 and the other four textured materials 512². Base colour is sRGB. Normals and packed roughness (G) and metallic (B) are linear. The decoded lap averages 0.220 roughness and 0.994 metallic. script.py exports before adding the studio, water and stone, then renders seven Cycles views. The game camera looks from (0.3, 0.7, 2.6) at (0.35, 0, 0.45). Its pale radius-0.2 octahedron is centred on (0.50, 0.26, 0.40).

verify.py reads the GLB and checks transforms, budgets, maps, lap, belt, spur outlines, nozzle and PNG integrity. collision.py reimports the GLB in Blender. It checks each gear mesh at 241 positions across one tooth pitch, verifies that half a pitch of intentional misalignment causes interference, and samples each rotating mesh against the fixed parts at 72 angles. The three flush mounting interfaces are excluded from the rest-pose pair test (disc/hub, crank/flywheel, post/base). These are sampled surface checks. Godot import and mobile frame time have not been tested.

## Fifth iteration and visual review

hand.py fuses the palm, opposed thumb, four curling fingers and capped forearm into a single smooth mesh. verify.py checks connectedness, paired directed edges, normals and triangle count. collision.py checks for hand self-intersections and tests the translated hand against the machine at 144 crank angles with the original wrist orientation. Both tests passed. Optional wrist rotations have not been tested.

The four paws carry 16 curved, darker brass claws. Tips reach Y = −0.759, just above the soles. The plate uses logo_ref.png for the lettering and ruby O. Its dark outlines, inset rule and four domed corner rivets are baked into the colour and relief maps. See preview_plate.png and preview_hand.png. The small in-game plate will lose fine details at the supplied screenshot size.

To fit the hand, I reduced subdivisions on the castings, toes, rim trim, hub and reservoir. The gear teeth, belt path and handle profile are unchanged.

## Comparison with concept B

The exposed arc of the drum now uses 39 intervals over approximately 226 degrees. Its wall swells to radius 0.993 at Y = -0.315, narrows to 0.939 above the plinth and steps out to 1.042 at the crown. The wall, cornice and plinth share continuous contours with the inspection housing. Bright bands follow both mouldings. The raised brass frame, stepped plate, iron casting and crank ferrule use the revised metal maps. A polished strip in the brass texture supplies brighter highlights on the beads and handling surfaces. The flywheel has eight swept, tapered spokes, a stepped brass boss and bronze edging around the iron rim.

I checked the close-ups and reframed the paw to include the claw tips. The hand is shown opaque in the comparison so its grip can be inspected. The final cmp_concept.png places the illustration on the left and preview_34.png on the right at similar lap diameters. comparison.png includes preview_front.png, preview_top.png, preview_gears.png and preview_game.png. Both verify.py and collision.py passed on this export, including all four engagement tests and all nine moving-part clearance sweeps.

Remaining differences from concept B

- The fixed axle and rim drive put the handle lower and the wheel slightly farther forward in projection. The narrow leather spans separate as they leave the rim. The illustration shows two nearly parallel strips leaving the hub.
- The rectangular port and pulley still require a flat left projection, visible especially from above. Its top shoulder is broader and the opening shallower than in the drawing. The high viewing angle hides part of the upper teeth. The close-up shows the recessed, spoked gear faces.
- The tucked rear left paw is partly hidden by the drive in the three-quarter view. The toes, leaf folds and scroll tips have simpler contours than the painted relief. The left scroll is compressed between the shoulder and maker’s plate.
- The post is farther back, the reservoir projects over the lap and the tube slopes more steeply to preserve the nozzle coordinates. The game camera crops most of the can and drive. Only the game preview includes the drop and placeholder stone. No workshop, interface or ripple effect is included.

