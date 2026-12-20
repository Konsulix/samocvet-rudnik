## One optical deposit. Species may restrict tones and branching independently.
extends RefCounted

const KEY := "inkspots"
const LABEL := "Dendrite"
enum Tone { SILVER, MANGANESE, BLACK, GOLD }
enum Habit { LACE, CORAL, PLUME, WIRE }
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
    mat.set_shader_parameter("dendrite_tile",Vector2(plate%2,floorf(plate*0.5)))
    mat.set_shader_parameter("dendrite_form",Vector4(scale_v.x*rng.randf_range(0.87,1.09),
        scale_v.y*rng.randf_range(0.91,1.07),rng.randf_range(-0.26,0.26),rng.randf_range(-0.15,0.15)))
