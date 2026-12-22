## Both beryls keep ten individual optical frames. The last six slots
## describe small prisms by aspect ratio. Reuse their real supporting planes
## and flat faces, without repeating subpixel bevels at every tooth and root.
extends "res://scripts/astra/skull_mineral.gd"

const MAIN := 10
const LENGTHS := [1.76,2.50,3.32,4.24,5.32,6.52]
var profiles: Array[Batch] = []

func priority(s: Site) -> float:
    if s==lead.form: return 10.0
    if not s.main: return 0.0
    if s.focus!=Vector3.ZERO: return 2.0
    return (0.6 if s.region=="vault" else 0.0)+s.r+0.32*s.h

func profile(faces: Array[PackedVector3Array], planes: Array[Plane]) -> void:
    var mesh := Batch.new()
    for i in faces.size():
        var poly := faces[i]
        for j in range(2,poly.size()):
            mesh.triangle(poly[0],poly[j-1],poly[j],planes[i].normal,Color.WHITE)
    profiles.append(mesh)

func young(foot: Vector3, dir: Vector3, length: float, r: float, spin: float, tint: Color, centred: bool) -> void:
    var ratio := length/r
    var style := 0
    for i in range(1,LENGTHS.size()):
        if absf(ratio-LENGTHS[i])<absf(ratio-LENGTHS[style]): style=i
    var shape := profiles[style]
    batch.frame=Basis(Quaternion(Vector3.UP,dir))*Basis(Vector3.UP,spin)
    batch.rotation=batch.frame.get_rotation_quaternion()
    batch.height=LENGTHS[style]*(0.5 if centred else 1.0)
    batch.scale=r*clampf(0.52+0.48*ratio/LENGTHS[style],0.74,1.31)
    batch.origin=foot+dir*batch.height*batch.scale if centred else foot
    var uv := Vector2(MAIN+style,batch.scale)
    for i in shape.positions.size():
        batch.local_vertex(shape.positions[i],batch.frame*shape.normals[i],tint,uv)
