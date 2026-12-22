## Optical inputs shared by all crystal bodies. A negative roll disables
## Eclipse. A species keeps ownership of its own seed stream and badge cap.
extends RefCounted

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Planet := preload("res://scripts/astra/common/planet.gd")

# (22.12, owner) an anomaly on at most 5 % of any species: the seeds that drew one keep it by this share, on a stream
# of their own. A seed that loses it is built to the end as if it had it (the other draws, badges and layout stay as
# they were) and only then goes without: `kept` leaves the shader's uniform at -1, `settle` drops the badge.
# Metals and opaque stones have none at all (owner, 22.12): 0 for gold and pyrite.
const KEEP := {"garnet":0.56,"gold":0.0,"pyrite":0.0,"smoky":0.62,"fluorite":0.71,"quartz":0.81}
static var thin := true   # (off: as it was before, tests/astra_scene.gd)

static func kept(sd: int, species: String) -> bool:
    if not thin or not KEEP.has(species): return true
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ species.hash() ^ 0x5a17c3
    return rng.randf()<KEEP[species]

static func settle(root: Node3D, sd: int, species: String) -> void:
    if kept(sd,species): return
    for key in ["astra_genes","grown"]:
        var record: Dictionary = root.get_meta(key)
        if not record.has("anomaly"): continue
        record = record.duplicate()
        record.erase("anomaly")
        root.set_meta(key,record)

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
