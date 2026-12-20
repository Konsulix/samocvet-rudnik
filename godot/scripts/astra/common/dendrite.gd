## One optical deposit. Species may restrict tones and branching independently.
extends RefCounted

const KEY := "inkspots"
const LABEL := "Dendrite"
enum Tone { SILVER, MANGANESE, BLACK, GOLD }
enum Habit { LACE, CORAL, PLUME, WIRE, MOSS, FRACTURE }
# Linear reflectance and the strength of the metallic highlights.
const TINT := [Vector4(0.61,0.78,1.0,1.0),Vector4(0.071,0.023,0.006,0.11),
    Vector4(0.006,0.009,0.015,0.06),Vector4(1.0,0.43,0.048,0.92)]

static func bind(mat: ShaderMaterial, sd: int, style: Dictionary) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x7c9f113a
    var colors: Array = style.tones
    var forms: Array = style.habits
    var tone: int = colors[rng.randi_range(0,colors.size()-1)]
    var plate: int = forms[rng.randi_range(0,forms.size()-1)]
    var scale_v: Vector2 = style.scale
    mat.set_shader_parameter("dendrite_map",load("res://assets/astra/dendrite.png"))
    mat.set_shader_parameter("dendrite_tint",TINT[tone])
    # Each channel has two independent colonies, one in each atlas row.
    var channel := Vector3.ZERO
    channel[plate%3]=1.0
    mat.set_shader_parameter("dendrite_channel",channel)
    mat.set_shader_parameter("dendrite_form",Vector4(scale_v.x*rng.randf_range(0.87,1.09),
        scale_v.y*rng.randf_range(0.91,1.07),rng.randf_range(-0.39,0.39),rng.randf_range(-0.17,0.17)))
    var wing := 0.0 if plate in [Habit.PLUME,Habit.FRACTURE,Habit.WIRE] else rng.randf_range(0.43,0.69)
    if plate==Habit.LACE: wing*=0.56
    mat.set_shader_parameter("dendrite_tile",Vector4(floorf(plate/3.0),rng.randi_range(0,1),
        -1.0 if rng.randf()<0.5 else 1.0,wing))
    mat.set_shader_parameter("dendrite_slope",rng.randf_range(-0.41,0.41))
