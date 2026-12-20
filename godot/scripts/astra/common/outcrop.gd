## Shared card options and a single roll for the three competing rock growths.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")

static func build(sd: int, opts: Dictionary, make: Callable) -> Node3D:
    var kinds: Array = opts.get("astra_life",[])
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("astra_life="):
            kinds = Array(arg.trim_prefix("astra_life=").split(",",false))
    var bridge: GDScript
    if not kinds.is_empty():
        bridge = load("res://scripts/astra/our_life.gd")
        if bridge.get("kinds")!=kinds: bridge.set("kinds",kinds)
    if Survey.prefetch.is_valid(): Survey.prefetch.call(sd)
    var root: Node3D = make.call(sd,opts)
    if bridge: bridge.call("grow",root,sd)
    return root

static func reserve(root: Node3D, sd: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x29da781
    var roll := rng.randf()
    if roll<0.21: root.set_meta("survey_growth",roll)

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
    else:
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
