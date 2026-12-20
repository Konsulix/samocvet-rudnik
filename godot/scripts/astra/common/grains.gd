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

# Sparse sites are reserved before the scatter. Check both pools against
# the final grains, silver wires and young crystals before publishing.
static func publish_life(root: Node3D, life: Array, area: Array, glass: Batch, carpets: Array) -> void:
    var faces := glass.positions.duplicate()
    for coat: Batch in carpets:
        faces.append_array(coat.positions)
    var cover := TriangleMesh.new()
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*faces)
    var bare := func(row: Array) -> bool:
        var p: Vector3 = row[0]*32.0
        return cover.intersect_segment(p-Vector3.UP*0.16,p+Vector3.UP*128.0).is_empty()
    root.set_meta("life_spots",life.filter(bare))
    var floor_points := area.filter(bare)
    # The survey follows the rock rings. Sample across the whole sequence
    # so the outer edge is still represented when the pool is large.
    var count := mini(540,floor_points.size())
    var dense := []
    for i in count:
        dense.append(floor_points[floori((i+0.5)*floor_points.size()/count)])
    root.set_meta("life_area",dense)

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
