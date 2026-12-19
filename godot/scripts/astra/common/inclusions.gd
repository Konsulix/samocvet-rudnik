## Optical inputs shared by all crystal bodies. A negative roll disables
## Eclipse. A species keeps ownership of its own seed stream and badge cap.
extends RefCounted

# The rock, mica and growth faces share the same deposit.
static func iron(mat: ShaderMaterial, style: Dictionary) -> void:
    mat.set_shader_parameter("limonite",not style.is_empty())
    if not style.is_empty():
        mat.set_shader_parameter("oxide_tint",style.tint)
        mat.set_shader_parameter("oxide_density",style.density)
        mat.set_shader_parameter("oxide_height",style.height)

static func bind(mat: ShaderMaterial, genes: Dictionary, hand: float, anomaly: float,
        chlorite: Dictionary, eclipse: Dictionary, rust: Dictionary) -> void:
    iron(mat,rust if genes.has("limonite") else {})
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
