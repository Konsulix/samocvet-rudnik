## Calcite on a fractured carbonate or ore vein. All geometry and lookup
## data belong to this build, including the anchors used by the card.
extends RefCounted

const TITLE := "Calcite"
const Batch := preload("res://scripts/astra/batch.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Growth := preload("res://scripts/astra/calcite_growth.gd")
const Companion := preload("res://scripts/astra/calcite_companion.gd")
const Labels := preload("res://scripts/astra/calcite_labels.gd")

var seam: Seam
var growth: Growth
var guest: Companion
var labels: Labels
var cores := PackedVector4Array()
var spins := PackedVector4Array()
var axes := PackedVector4Array()
var chips := PackedVector4Array()

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _make(seed_v: int) -> Node3D:
    seam = Seam.new(seed_v)
    var root := Node3D.new()
    root.name = TITLE
    var grit := FastNoiseLite.new()
    grit.seed = seed_v ^ 0x7d21295
    grit.frequency = 3.2
    grit.fractal_octaves = 2
    var glass := Batch.new()
    for i in seam.gems.size():
        var gem := seam.gems[i]
        _pack(gem)
        gem.emit(glass,i,grit)
    growth = Growth.new(seed_v,seam)
    if seam.companion!=Seam.Companion.NONE:
        guest = Companion.new(seed_v,growth)
        guest.finish(root)
    growth.grow()
    labels = Labels.new(glass,growth,guest)
    seam.bed.bake(growth.young)
    var host := ShaderMaterial.new()
    host.shader = load("res://shaders/astra/calcite_host.gdshader")
    _bind(host)
    seam.bed.finish(root,host)
    var late := ShaderMaterial.new()
    late.shader = load("res://shaders/astra/calcite_growth.gdshader")
    _bind(late)
    late.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    late.set_shader_parameter("terraces",load("res://assets/astra/calcite_etch.png"))
    late.set_shader_parameter("water",seam.core)
    late.set_shader_parameter("rim",seam.rim)
    growth.young.finish(root,"Druse",late)
    glass.finish(root,"Spar",_optics())
    root.set_meta("astra_genes",labels.genes)
    root.set_meta("grown",labels.grown)
    root.set_meta("glow",seam.glow)
    return root

func _pack(gem: Habit) -> void:
    var o := gem.center
    var q := gem.frame.transposed().get_rotation_quaternion()
    cores.append(Vector4(o.x,o.y,o.z,gem.radius))
    spins.append(Vector4(q.x,q.y,q.z,q.w))
    var span := gem.spacing
    var attr := Vector3(gem.footprint,span.x/span.y,span.x/span.z)
    for k in 3:
        var v := gem.axes[k]
        axes.append(Vector4(v.x,v.y,v.z,attr[k]))
    chips.append_array(gem.cuts)

func _bind(mat: ShaderMaterial) -> void:
    cores.resize(Seam.MAX_GEMS)
    spins.resize(Seam.MAX_GEMS)
    axes.resize(3*Seam.MAX_GEMS)
    chips.resize(2*Seam.MAX_GEMS)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("axes",axes)
    mat.set_shader_parameter("chips",chips)
    mat.set_shader_parameter("count",seam.gems.size())

func _optics() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/calcite.gdshader")
    _bind(mat)
    seam.bed.bind(mat)
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("terraces",load("res://assets/astra/calcite_etch.png"))
    if seam.deposit==Seam.Deposit.OXIDE:
        mat.set_shader_parameter("oxide",load("res://assets/astra/calcite_oxide.png"))
    if guest:
        guest.bind(mat)
    mat.set_shader_parameter("wall",seam.bed.hollow)
    mat.set_shader_parameter("water",seam.core)
    mat.set_shader_parameter("rim",seam.rim)
    mat.set_shader_parameter("density",seam.density)
    mat.set_shader_parameter("ink",seam.ink)
    mat.set_shader_parameter("plume",labels.plume)
    mat.set_shader_parameter("focus",labels.focus)
    mat.set_shader_parameter("group",seam.group)
    mat.set_shader_parameter("deposit",seam.deposit)
    return mat
