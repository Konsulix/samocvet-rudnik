## Fulgurite · the void is the mould of a lightning strike.
extends RefCounted

const TITLE := "Fulgurite"

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Sand := preload("res://assets/astra/fulgurite_grit.png")
const Relief := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")
const Fields := preload("res://assets/astra/fulgurite_flow.png")
static var melt_shader := load("res://shaders/astra/fulgurite.gdshader") as Shader

static func build(seed_v: int) -> Node3D:
    var strike := Stroke.new(seed_v)
    var shell := Shell.new(seed_v)
    for bolt: Stroke.Bolt in strike.bolts:
        shell.sweep(bolt)
    var root := Node3D.new()
    root.name = TITLE
    var mat := ShaderMaterial.new()
    mat.shader = melt_shader
    mat.set_shader_parameter("sand_map",Sand)
    mat.set_shader_parameter("rough_map",Relief)
    mat.set_shader_parameter("fields",Fields)
    mat.set_shader_parameter("dye",strike.dye)
    mat.set_shader_parameter("sand",strike.sand)
    mat.set_shader_parameter("phase",strike.phase)
    mat.set_shader_parameter("etch",strike.polish)
    shell.finish(root,mat)
    root.set_meta("astra_genes",strike.badges)
    root.set_meta("grown",strike.pins)
    root.set_meta("glow",strike.glow)
    return root
