## Cross-section shared by the two halves of Stillfall. Four facets
## touch exactly along three parallel folds. Each band is convex, but
## their union need not be. No artificial wall is drawn at a fold.
extends RefCounted

const Solid := preload("res://scripts/astra/olivine_solid.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Batch := preload("res://scripts/astra/batch.gd")

var axis: Vector3
var knots: Vector3
var incline: Vector4
var rise: Vector4

func _init(r: RandomNumberGenerator, u: Vector3, size: Vector3) -> void:
    axis=u*size
    knots=size.x*Vector3(r.randf_range(-0.74,-0.41),r.randf_range(-0.29,0.07),r.randf_range(0.26,0.59))
    var h := Vector3(r.randf_range(0.031,0.092),-r.randf_range(0.044,0.102),r.randf_range(0.01,0.084))
    if r.randf()<0.5: h= -h
    incline=Vector4(r.randf_range(-0.35,0.29),(h.y-h.x)/(knots.y-knots.x),
            (h.z-h.y)/(knots.z-knots.y),r.randf_range(-0.27,0.36))
    rise=Vector4(h.x,h.x,h.z,h.z)-incline*Vector4(knots.x,knots.x,knots.z,knots.z)

func height(x: float) -> float:
    var i := 0 if x<knots.x else (1 if x<knots.y else (2 if x<knots.z else 3))
    return incline[i]*x+rise[i]

func attach(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("scar_axis",axis)
    mat.set_shader_parameter("folds",knots)
    mat.set_shader_parameter("incline",incline)
    mat.set_shader_parameter("rise",rise)

func emit(gem: Crystal, id: int, dst: Batch) -> void:
    dst.origin=gem.centre
    dst.frame=gem.axes
    dst.rotation=gem.axes.get_rotation_quaternion()
    dst.scale=1.0
    dst.height=float(id)
    var side := 1.0 if id==0 else -1.0
    var joint := gem.cuts[0]
    var corner := gem.cuts[1]
    var normal := Vector3(joint.x,joint.y,joint.z)
    var uv := Vector2(dst.height,gem.fleck)
    for k in 4:
        var piece := Solid.new()
        # Replay the parent shoulders and the chip before cutting the
        # joint. The flat reference plane is used only for layout.
        for j in range(6,gem.crest):
            var plane := gem.solid.planes[j]
            piece.slice(plane.normal,plane.d)
        var smooth_count := piece.faces.size()
        piece.slice(Vector3(corner.x,corner.y,corner.z),corner.w)
        for chip in gem.wounds:
            piece.slice(Vector3(chip.x,chip.y,chip.z),chip.w)
        piece.slice(normal+side*incline[k]*axis,joint.w-side*rise[k])
        var exposed := piece.faces.size()
        if k>0: piece.slice(-axis,-knots[k-1])
        if k<3: piece.slice(axis,knots[k])
        for j in exposed:
            var loop := piece.faces[j]
            if loop.size()<3: continue
            var n := (piece.planes[j].normal/gem.size).normalized()
            var color := Color(gem.surface,gem.age,float(j>=smooth_count),0)
            for i in range(2,loop.size()):
                dst.local_tri(loop[0]*gem.size,loop[i-1]*gem.size,loop[i]*gem.size,n,color,uv)
