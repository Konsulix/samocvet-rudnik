## Surface material for a mixed batch. Codes 0–5 are reserved for the
## host's accessory minerals, 6 and 7 for druzy quartz and native silver.
extends RefCounted

static func material(centers: PackedVector4Array, tint: Vector3) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/common/grains.gdshader")
    var cores := centers.duplicate()
    cores.resize(10)
    mat.set_shader_parameter("cores",cores)
    if tint!=Vector3.ZERO:
        mat.set_shader_parameter("reflected_glass",tint)
    return mat
