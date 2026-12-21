## Shared card options and a single roll for the competing rock growths.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")

static func build(sd: int, opts: Dictionary, make: Callable) -> Node3D:
    var kinds: Array = opts.get("astra_life",[])
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("astra_life="):
            kinds = Array(arg.trim_prefix("astra_life=").split(",",false))
    var bridge: GDScript
    if not kinds.is_empty():
        bridge = load("res://scripts/astra/our_life.gd")
        if bridge.get("kinds")!=kinds: bridge.set("kinds",kinds)
        bridge.set("forced",true)
    if Survey.prefetch.is_valid(): Survey.prefetch.call(sd)
    var root: Node3D = make.call(sd,opts)
    if bridge: bridge.call("grow",root,sd)
    return root

static func reserve(root: Node3D, sd: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x29da781
    var roll := rng.randf()
    if roll<0.37: root.set_meta("survey_growth",roll)

# Run after the final clearance survey, while the host can still bake
# contact shadows. Each fibre starts on the highest rock triangle at XZ.
static func tufts(root: Node3D, sd: int, genes: Dictionary, grown: Dictionary,
        style: Dictionary, rock: PackedVector3Array, shadow := Callable()) -> void:
    if root.get_meta("survey_growth",-1.0)<0.21: return
    root.remove_meta("survey_growth")
    if genes.size()>=5: return
    var top := TriangleMesh.new()
    if root.has_meta("life_top"):
        top = root.get_meta("life_top")[0]
    else:
        top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*rock)
    var pin := func(p: Vector2) -> Vector3:
        var ray := Vector3(p.x,0,p.y)*32.0
        var hit := top.intersect_segment(ray+Vector3.UP*128,ray-Vector3.UP*128)
        return Vector3.INF if hit.is_empty() else hit.position/32.0
    var fibres := Tufts.new()
    var anchor := fibres.grow(root,sd,style,pin,shadow)
    if anchor.is_empty(): return
    genes[Tufts.KEY] = Tufts.LABEL
    grown[Tufts.KEY] = [anchor]
    fibres.finish(root)

static func grow(root: Node3D, sd: int, genes: Dictionary, grown: Dictionary,
        bud: Callable, light: Color, coral: Color) -> void:
    if not root.has_meta("survey_growth"): return
    var roll: float = root.get_meta("survey_growth")
    root.remove_meta("survey_growth")
    if genes.size()>=5: return
    if roll<0.052:
        var pin := Sprout.grow(root,sd,bud,0.154,light)
        if not pin.is_empty():
            genes.sprout = "Living druse"
            grown.sprout = [pin]
    elif roll<0.13:
        var pin := Coral.new().grow(root,sd,0.21,coral,3)
        if not pin.is_empty():
            genes.coral = "Coral"
            grown.coral = [pin]
    elif roll<0.21:
        var pins := Bubbles.place(root,sd,root.get_meta("mass").span)
        if not pins.is_empty():
            genes.bubbles = "Bubbles"
            grown.bubbles = pins

static func finish_bud(root: Node3D, batch: RefCounted, tint: Vector3, area: float) -> MeshInstance3D:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/common/bud.gdshader")
    mat.set_shader_parameter("tint",tint)
    mat.set_shader_parameter("irid_area",area)
    batch.finish(root,"Bud",mat)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",batch.positions)
    return body
