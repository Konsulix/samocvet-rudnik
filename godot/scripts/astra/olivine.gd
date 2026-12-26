## Olivine / peridot. The worker owns all geometry, uniforms and seeds.
extends RefCounted

const TITLE := "Olivine"
const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Group := preload("res://scripts/astra/olivine_group.gd")
const Iron := preload("res://scripts/astra/olivine_iron.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const GROWTH := preload("res://assets/astra/olivine_growth.png")
static var _glass: Shader = load("res://shaders/astra/olivine.gdshader")

static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).badges

static func build(seed_v: int) -> Node3D:
    var plan := Plan.new(seed_v)
    var root := Node3D.new()
    root.name=TITLE
    if plan.form==Plan.Form.PALLASITE:
        var space := Iron.new(plan)
        space.finish(root)
    else:
        _land(root,plan)
    root.set_meta("composition",Plan.FORMS[plan.form])
    root.set_meta("palette",Plan.PALETTE[plan.palette])
    root.set_meta("astra_palette",Plan.LABEL[Plan.PALETTE[plan.palette]])
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.40)
    root.set_meta("glow",Plan.GLOW[plan.palette].darkened(0.32))
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",{})
    return root

static func _land(root: Node3D,plan: Plan) -> void:
    var group := Group.new(plan)
    var gems := group.gems
    if group.bed: group.bed.bake()
    var batch := Batch.new()
    for i in gems.size(): gems[i].emit(batch,i)
    var host := group.bed.material() if group.bed else null
    var mat := _material(plan,gems,host)
    if group.bed:
        group.bed.attach(mat)
        group.bed.slab.finish(root,"Mantle",host,"base")
    batch.finish(root,"Peridot",mat,"crystal")

static func _material(plan: Plan, gems: Array[Crystal], host: ShaderMaterial) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=_glass
    mat.set_shader_parameter("pair",plan.form==Plan.Form.FAULT)
    mat.set_shader_parameter("coil",plan.form==Plan.Form.VOLUTE)
    mat.set_shader_parameter("growth",GROWTH)
    mat.set_shader_parameter("dye",Plan.DYE[plan.palette]*(0.88+plan.tint*0.25))
    var size := PackedVector4Array()
    var pitch := PackedVector4Array()
    var stop := PackedVector4Array()
    var breaks := PackedVector4Array()
    var centres := PackedVector4Array()
    var spins := PackedVector4Array()
    centres.resize(Crystal.MAX_GEMS)
    spins.resize(Crystal.MAX_GEMS)
    var neighbours := PackedVector4Array()
    neighbours.resize(Crystal.MAX_GEMS*2)
    size.resize(Crystal.MAX_GEMS)
    pitch.resize(Crystal.MAX_GEMS)
    stop.resize(Crystal.MAX_GEMS)
    breaks.resize(2*Crystal.MAX_GEMS)
    for i in gems.size():
        var gem := gems[i]
        size[i]=Vector4(gem.size.x,gem.size.y,gem.size.z,gem.size.length())
        pitch[i]=gem.pitch
        stop[i]=gem.stops
        for j in gem.cuts.size(): breaks[2*i+j]=gem.cuts[j]
        var c := gem.centre
        var q := gem.axes.transposed().get_rotation_quaternion()
        centres[i]=Vector4(c.x,c.y,c.z,gem.size.length())
        spins[i]=Vector4(q.x,q.y,q.z,q.w)
        # Candidate occluders are bounded independently of total population.
        var nearby: Array[Vector2] = []
        for j in gems.size():
            if j==i: continue
            var dist := c.distance_to(gems[j].centre)
            var score := dist-0.67*gems[j].size.length()
            nearby.append(Vector2(score,j+1))
        nearby.sort()
        for j in mini(nearby.size(),8):
            var index := i*2+(j>>2)
            var ids := neighbours[index]
            ids[j%4]=nearby[j].y
            neighbours[index]=ids
    for m: ShaderMaterial in [mat,host]:
        if not m: continue
        m.set_shader_parameter("radius",size)
        m.set_shader_parameter("slopes",pitch)
        m.set_shader_parameter("corner",stop)
        m.set_shader_parameter("anchors",centres)
        m.set_shader_parameter("reverse_spin",spins)
    mat.set_shader_parameter("fracture",breaks)
    mat.set_shader_parameter("nearby",neighbours)
    return mat
