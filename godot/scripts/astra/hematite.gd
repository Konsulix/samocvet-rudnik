## Ferric oxide. All per-find resources are local to the worker.
extends RefCounted

const TITLE := "Hematite"
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Growth := preload("res://scripts/astra/hematite_growth.gd")
const Shadow := preload("res://scripts/astra/hematite_shadow.gd")
const LIGHT := preload("res://assets/astra/hematite_light.png")
const STEPS := preload("res://assets/astra/hematite_steps.png")
static var metal := load("res://shaders/astra/hematite.gdshader") as Shader

static func genes(seed_v: int) -> Dictionary:
    return Roll.new(seed_v).badges

static func build(seed_v: int) -> Node3D:
    var plan := Roll.new(seed_v)
    var cut := Cut.new(seed_v,plan)
    var group := Growth.new(seed_v,cut)
    match plan.form:
        Roll.Form.TABLES: group.tables()
        Roll.Form.PLUME: group.plume()
        _: group.rose()
    var root := Node3D.new()
    root.name = TITLE
    var field := Shadow.new([cut.body])
    var mat := ShaderMaterial.new()
    mat.shader = metal
    mat.set_shader_parameter("tent",LIGHT)
    mat.set_shader_parameter("steps",STEPS)
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("steel",plan.shade)
    field.bind(mat)
    cut.body.finish(root,"Specularite",mat,"crystal")
    var points := {}
    for key in plan.badges:
        points[key] = [[group.main_position,group.main_normal]]
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",points)
    root.set_meta("composition",Roll.NAMES[plan.form])
    root.set_meta("glow",Color("694035") if plan.sanguine else Color("374961"))
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.46)
    return root
