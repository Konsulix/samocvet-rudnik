## Olivine / peridot. The worker owns all geometry, uniforms and seeds.
extends RefCounted

const TITLE := "Olivine"
const Plan := preload("res://scripts/astra/olivine_plan.gd")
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
    var r := plan.stream(0xdeca73)
    var gems: Array[Crystal]=[]
    var frame := Basis(Vector3.BACK,plan.hand*r.randf_range(0.12,0.85))*Basis(Vector3.UP,r.randf_range(-0.49,0.49))
    frame*=Basis(Vector3.RIGHT,r.randf_range(-0.12,0.21))
    var size := Vector3(r.randf_range(0.55,0.89),1,r.randf_range(0.36,0.77))
    gems.append(Crystal.new(r.randi(),Vector3.ZERO,frame,size,plan.wear,r.randi_range(0,2)))
    var batch := Batch.new()
    for i in gems.size(): gems[i].emit(batch,i)
    var mat := _material(plan,gems)
    batch.finish(root,"Peridot",mat,"crystal")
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

static func _material(plan: Plan, gems: Array[Crystal]) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=_glass
    mat.set_shader_parameter("growth",GROWTH)
    mat.set_shader_parameter("dye",Plan.DYE[plan.palette]*(0.88+plan.tint*0.25))
    var size := PackedVector4Array()
    var pitch := PackedVector4Array()
    var stop := PackedVector4Array()
    var breaks := PackedVector4Array()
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
    mat.set_shader_parameter("radius",size)
    mat.set_shader_parameter("slopes",pitch)
    mat.set_shader_parameter("corner",stop)
    mat.set_shader_parameter("fracture",breaks)
    return mat
