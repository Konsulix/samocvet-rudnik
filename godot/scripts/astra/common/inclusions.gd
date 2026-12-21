## Optical inputs shared by all crystal bodies. A negative roll disables
## Eclipse. A species keeps ownership of its own seed stream and badge cap.
extends RefCounted

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Planet := preload("res://scripts/astra/common/planet.gd")

# One draw per gene, in catalogue order, even for an ineligible host.
# Fluorite reserves silver earlier in its Iris roll. Badge limits and
# the choice of a particular supporting crystal stay with the host.
static func draw(rng: RandomNumberGenerator, style: Dictionary, wear: float,
        optical_depth: Vector3, allow_eclipse: bool, roll_phantom := false,
        window: Planet.OpticalWindow = null) -> Array[String]:
    var selected: Array[String] = []
    # Alexandrite draws Phantom here. Amethyst already drew it in its own stream.
    for key in ["druzy","phantom" if roll_phantom else "chlorite","limonite","anomaly","enhydro","silver"]:
        if not style.has(key): continue
        var settings: Dictionary = style[key]
        if settings.get("reserved",false): continue
        var roll := rng.randf()
        if window and not window.allows(key): continue
        if key=="anomaly" and not allow_eclipse: continue
        if key=="enhydro":
            if not Enhydro.eligible(roll,settings,wear,optical_depth): continue
        elif roll>=settings.chance:
            continue
        selected.append(key)
    return selected

# The rock, mica and growth faces share the same deposit.
static func iron(mat: ShaderMaterial, style: Dictionary) -> void:
    mat.set_shader_parameter("limonite",not style.is_empty())
    if not style.is_empty():
        mat.set_shader_parameter("oxide_tint",style.tint)
        mat.set_shader_parameter("oxide_density",style.density)
        mat.set_shader_parameter("oxide_height",style.height)

static func bind(mat: ShaderMaterial, genes: Dictionary, hand: float, anomaly: float,
        style: Dictionary) -> void:
    var eclipse: Dictionary = style.anomaly
    iron(mat,style.limonite if genes.has("limonite") else {})
    if genes.has("limonite") or genes.has("enhydro"):
        mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    if style.has("chlorite"): mat.set_shader_parameter("chlorite",genes.has("chlorite"))
    if genes.has("chlorite"):
        mat.set_shader_parameter("chlorite_zone",style.chlorite.zone)
    if genes.has("anomaly") or (genes.has("chlorite") and style.chlorite.flakes):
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
