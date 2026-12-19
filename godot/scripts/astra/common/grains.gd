## Surface material for a mixed batch. Codes 0–5 are reserved for the
## host's accessory minerals, 6 and 7 for druzy quartz and native silver.
extends RefCounted

static func material(centers: PackedVector4Array, tint: Vector3,
        druzy: Dictionary, silver: Dictionary) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/common/grains.gdshader")
    var cores := centers.duplicate()
    cores.resize(10)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("reflected_glass",tint)
    mat.set_shader_parameter("quartz_tint",druzy.tint)
    mat.set_shader_parameter("quartz_bounce",druzy.bounce)
    mat.set_shader_parameter("silver_shine",silver.shine)
    mat.set_shader_parameter("silver_bounce",silver.bounce)
    return mat
