## A late generation of iron blades. The game still owns the burst,
## cancellation and replay through the common sprout interface.
extends RefCounted

const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const TENT := preload("res://assets/astra/hematite_light.png")
const STEPS := preload("res://assets/astra/hematite_steps.png")
static var program := load("res://shaders/astra/hematite_bud.gdshader") as Shader

var plan: Roll
var name_index := 0

func grow(root: Node3D, sd: int, roll: Roll, pins: Dictionary) -> void:
    plan = roll
    var span: float = root.get_meta("mass").span
    var pool: Array = root.get_meta("life_area")
    var ready := []
    for row: Array in pool:
        if row[2]<span*0.024: continue
        ready.append([row[0],Vector3.UP.lerp(row[1],0.19).normalized(),row[2]])
    if ready.is_empty(): ready=pool
    root.set_meta("life_area",ready)
    var color := Color(0.47,0.055,0.015)
    var site := Sprout.grow(root,sd,_blade,span*0.051,color)
    root.set_meta("life_area",pool)
    if site.is_empty(): return
    pins["sprout"] = [site]
    # The corona may be wider than its foot. Reserve the full projection
    # for the vegetation and supply the actual faces to the flight survey.
    for child in root.get_children():
        if not child is MeshInstance3D or not child.has_meta("sprout"): continue
        var blade := child as MeshInstance3D
        var points := PackedVector2Array()
        var radius := 0.0
        var pos := Vector2(blade.position.x,blade.position.z)
        var verts: PackedVector3Array = blade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        for p: Vector3 in blade.transform*verts:
            var q := Vector2(p.x,p.z)
            points.append(q)
            radius = maxf(radius,q.distance_to(pos))
        Ground.reserve(root,blade.position,radius+span*0.006)
        if root.has_meta("life_field"):
            root.get_meta("life_field").outlines.append(Geometry2D.convex_hull(points))

func _blade(root: Node3D, rng: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    var cut := Cut.new(rng.randi(),plan)
    var axis := Basis(Vector3.BACK,rng.randf_range(-0.027,0.027))
    var rise := length*0.81
    var p := axis.y*rise*0.45
    var w := r*0.64
    cut.plate(p,axis,w,0.53*rise,r*0.18,Cut.Shape.LANCE,2)
    for i in 6:
        var side := -1.0 if i%2 else 1.0
        var tilt := rng.randf_range(0.035,0.17)*side
        var frame := axis.rotated(axis.z,tilt).rotated(axis.y,rng.randf_range(-0.84,0.86))
        var h := rise*rng.randf_range(0.18,0.42)
        var seat := frame.z*r*rng.randf_range(-0.16,0.16)+frame.x*w*side*0.28
        cut.plate(seat+frame.y*h,frame,w*rng.randf_range(0.34,0.77),h,r*0.11,Cut.Shape.LANCE,1)
    var mat := ShaderMaterial.new()
    mat.shader = program
    mat.set_shader_parameter("tent",TENT)
    mat.set_shader_parameter("steps",STEPS)
    mat.set_shader_parameter("bud_veil",0.0)
    var label := "NewIron%d" % name_index
    name_index+=1
    cut.body.finish(root,label,mat,"sprout")
    var body := root.get_node(label) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",cut.body.positions)
    return body
