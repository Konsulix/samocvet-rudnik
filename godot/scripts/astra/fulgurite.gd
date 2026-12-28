## Fulgurite · the void is the mould of a lightning strike.
extends RefCounted

const TITLE := "Fulgurite"

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Bed := preload("res://scripts/astra/fulgurite_bed.gd")
const Echo := preload("res://scripts/astra/fulgurite_echo.gd")
const Peal := preload("res://scripts/astra/fulgurite_peal.gd")
const Negative := preload("res://scripts/astra/fulgurite_negative.gd")
const Impact := preload("res://scripts/astra/fulgurite_impact.gd")
const Sites := preload("res://scripts/astra/fulgurite_sites.gd")
const Sand := preload("res://assets/astra/fulgurite_grit.png")
const Relief := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")
const Fields := preload("res://assets/astra/fulgurite_flow.png")
static var melt_shader := load("res://shaders/astra/fulgurite.gdshader") as Shader
static var negative_shader := load("res://shaders/astra/fulgurite_negative.gdshader") as Shader

static func genes(seed_v: int) -> Dictionary:
    return Stroke.new(seed_v,true).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Stroke.new(seed_v,true).share

static func material(strike: Stroke, negative := false) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = negative_shader if negative else melt_shader
    mat.set_shader_parameter("sand_map",Sand)
    mat.set_shader_parameter("rough_map",Relief)
    mat.set_shader_parameter("fields",Fields)
    mat.set_shader_parameter("base_dye",strike.dye)
    mat.set_shader_parameter("stratum",strike.band)
    mat.set_shader_parameter("alloy",strike.alloy)
    mat.set_shader_parameter("halo",Vector3(strike.glow.r,strike.glow.g,strike.glow.b))
    mat.set_shader_parameter("sand",strike.sand)
    mat.set_shader_parameter("phase",strike.phase)
    mat.set_shader_parameter("etch",strike.polish)
    return mat

static func build(seed_v: int, opts := {}) -> Node3D:
    var strike := Stroke.new(seed_v,false,clampi(int(opts.get("integ",100)),0,100))
    var shell := Shell.new(seed_v,strike)
    for bolt: Stroke.Bolt in strike.bolts:
        shell.sweep(bolt)
    var mat := material(strike,strike.form==Stroke.Form.NEGATIVE)
    if strike.form==Stroke.Form.PEAL:
        Peal.new(seed_v,strike,shell)
    elif strike.form==Stroke.Form.NEGATIVE:
        Negative.new(seed_v,strike,shell,mat)
    shell.burst(strike)
    var root := Node3D.new()
    root.name = TITLE
    var bed: Bed
    if strike.rock>=0:
        bed = Bed.new(seed_v,strike)
        if strike.form==Stroke.Form.FORK: Impact.new(seed_v,strike,shell,bed)
        bed.finish(root,strike)
        if bed.broad:
            for i in shell.verts.size():
                var p := shell.verts[i]
                var lift := bed.height(p.x,-p.y)
                shell.verts[i].z += lift
                shell.centers[4*i+2] += lift
            for i in shell.pores.size():
                var p := shell.pores[i]
                shell.pores[i].z += bed.height(p.x,-p.y)
    shell.pin_glass(strike,bed)
    shell.coat(strike,mat)
    shell.finish(root,mat)
    var metal := PackedVector3Array()
    if strike.echo:
        metal = Echo.new(seed_v,strike,shell,bed).finish(root,mat)
    if bed and bed.broad:
        for item: Node3D in root.get_children(): item.basis = bed.frame*item.basis
        for key: String in strike.pins:
            var p: Vector3 = strike.pins[key][0][0]
            var n: Vector3 = strike.pins[key][0][1]
            strike.pins[key] = [[bed.frame*p,bed.frame*n]]
    root.set_meta("palette",Stroke.PALETTE[strike.hue])
    root.set_meta("astra_palette",Stroke.COLOUR[strike.hue])
    root.set_meta("glow",strike.glow)
    root.set_meta("rock_share",strike.share)
    root.set_meta("irid_area",strike.film)
    var bounds := AABB()
    for item: MeshInstance3D in root.get_children():
        var box := item.transform*item.mesh.get_aabb()
        bounds = bounds.merge(box) if bounds.has_volume() else box
    var volume := shell.volume()
    root.set_meta("mass",{"rock":bed.piece.volume()*1.47 if bed else 0.0,
            "min":volume*2.20,"units":volume,"span":bounds.get_longest_axis_size()})
    var bubbles := Sites.publish(root,seed_v,shell,bed,metal,strike)
    if root.has_node("Druzy"):
        var mass: Dictionary = root.get_meta("mass")
        mass.span = bounds.merge(root.get_node("Druzy").mesh.get_aabb()).get_longest_axis_size()
    if not bubbles.is_empty(): strike.pins["bubbles"] = bubbles
    root.set_meta("astra_genes",strike.badges)
    root.set_meta("grown",strike.pins)
    return root
