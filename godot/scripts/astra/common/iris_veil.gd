## The host chooses the inclusion slot and passes its own optical axes.
extends RefCounted

const KEY := "iris_veil"
const LABEL := "Iris veil"

static func bind(mat: ShaderMaterial, clouds: StringName, scratches: StringName) -> void:
    mat.set_shader_parameter(clouds,load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter(scratches,load("res://assets/astra/quartz_growth.png"))
