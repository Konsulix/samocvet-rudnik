## Surface material for a mixed batch. Codes 0–5 are reserved for the
## host's accessory minerals, 6 and 7 for druzy quartz and native silver.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")

# Coatings are appended in runs. Keep one CPU list for visibility tests,
# then give each distinct deposit its own gene on the card.
static func finish(root: Node3D, grains: Batch, mat: Material) -> void:
    var start := 0
    var names := ["Mica","Druzy","Silver"]
    while start < grains.positions.size():
        var kind := maxi(5,roundi(grains.coords[start].x))
        var stop := start+3
        while stop < grains.positions.size() and maxi(5,roundi(grains.coords[stop].x)) == kind:
            stop += 3
        var part := grains
        if start>0 or stop<grains.positions.size():
            part = Batch.new()
            part.positions = grains.positions.slice(start,stop)
            part.normals = grains.normals.slice(start,stop)
            part.tints = grains.tints.slice(start,stop)
            part.coords = grains.coords.slice(start,stop)
        var label: String = names[kind-5]
        part.finish(root,label,mat,label.to_lower())
        start = stop

static func material(centers: PackedVector4Array, tint: Vector3,
        druzy: Dictionary, silver: Dictionary) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/common/grains.gdshader")
    var cores := centers.duplicate()
    cores.resize(10)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("reflected_glass",tint)
    mat.set_shader_parameter("quartz_tint",druzy.tint)
    mat.set_shader_parameter("quartz_bounce",druzy.bounce)
    mat.set_shader_parameter("silver_shine",silver.shine)
    mat.set_shader_parameter("silver_bounce",silver.bounce)
    return mat
