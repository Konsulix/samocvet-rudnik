## Optical inputs shared by all crystal bodies. A negative roll disables
## Eclipse. A species keeps ownership of its own seed stream and badge cap.
extends RefCounted

static func bind(mat: ShaderMaterial, genes: Dictionary, hand: float, anomaly: float,
        chlorite: Dictionary, eclipse: Dictionary) -> void:
    mat.set_shader_parameter("limonite",genes.has("limonite"))
    if genes.has("limonite") or genes.has("enhydro"):
        mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("chlorite",genes.has("chlorite"))
    if genes.has("chlorite"):
        mat.set_shader_parameter("chlorite_zone",chlorite.zone)
    if genes.has("anomaly") or (genes.has("chlorite") and chlorite.flakes):
        mat.set_shader_parameter("growth",load("res://assets/astra/garnet_growth.png"))
        mat.set_shader_parameter("flank",hand)
    if genes.has("anomaly"):
        mat.set_shader_parameter("anomaly",anomaly)
        mat.set_shader_parameter("eclipse_tint",eclipse.tint)
        mat.set_shader_parameter("eclipse_scale",eclipse.scale)
        mat.set_shader_parameter("eclipse_density_scale",eclipse.density)
        mat.set_shader_parameter("eclipse_cube",eclipse.cubic)
        mat.set_shader_parameter("eclipse_shift",eclipse.shift)

static func tint(roll: float) -> Vector3:
    return Vector3(3.32,2.14,0.99).lerp(Vector3(1.95,3.08,0.91),roll)
