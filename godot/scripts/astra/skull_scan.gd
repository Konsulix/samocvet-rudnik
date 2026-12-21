## Read the original centimetre / normalized scans without mutating a cached mesh.
extends RefCounted

const IDS := ["", "wolf", "bear", "alligator", "mouflon", "trex", "spoonbill", "ram",
    "longhorn", "musk_ox", "fox", "raven", "hornbill", "horse", "deer", "lion", "triceratops"]
# The frill scan has no eye landmarks in its JSON.
const FRILL_EYE := [0.225,-0.103,-0.003]
const FRILL_RADIUS := 0.079
const LIGHT := "res://assets/astra/skull_light.res"

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var faces := PackedInt32Array()
var horn := PackedFloat32Array()

static func read_scan(id: String) -> Dictionary:
    var path := "skull" if id == "" else "beasts/" + id
    var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/specimen/" + path + ".json"))
    var parts := {}
    for key: String in raw.parts:
        var scan := new()
        var src: Dictionary = raw.parts[key]
        var xyz := PackedFloat32Array(src.v)
        scan.verts = xyz.to_byte_array().to_vector3_array()
        if id == "":
            for i in scan.verts.size():
                scan.verts[i] = (scan.verts[i] - Vector3.UP * 4.4) * 0.15
        scan.faces = PackedInt32Array(src.f)
        scan.faces.reverse() # CCW to Godot
        if key == "horns": scan.horn = PackedFloat32Array(src.u)
        scan.recompute()
        parts[key] = scan
    return {parts = parts, lm = raw.get("lm", {})}

func recompute() -> void:
    normals.resize(verts.size())
    normals.fill(Vector3.ZERO)
    for i in range(0, faces.size(), 3):
        var a := faces[i]
        var b := faces[i+1]
        var c := faces[i+2]
        var n := (verts[c] - verts[a]).cross(verts[b] - verts[a])
        normals[a] += n
        normals[b] += n
        normals[c] += n
    for i in normals.size(): normals[i] = normals[i].normalized()
