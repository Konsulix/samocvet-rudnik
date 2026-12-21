## Seed-only lottery. The name is both the card label and the collection id.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const NAMES := ["Sun","Mercury","Venus","Earth","Mars","Jupiter","Saturn","Uranus","Neptune"]
const PAIR := "Earth & Moon"
const VIEW := Vector3(0,0.215,1)

static func achievement_body(label: String) -> String:
    return "Earth" if label==PAIR else label

# One optical window per specimen. Only exterior deposits in the mixed
# inclusion catalogue can share it with a planet. Species also use roll()
# for their own interior-only tables. Consume the reserved random slot so
# subsequent habit, pigment and companion draws stay on the same seeds.
class OpticalWindow:
    var draw: Dictionary

    func _init(result: Dictionary) -> void:
        draw = result

    func allows(key := "") -> bool:
        return draw.is_empty() or key in ["druzy","limonite","silver"]

    func roll(rng: RandomNumberGenerator) -> float:
        var value := rng.randf()
        return value if allows() else 1.0

static func genes(sd: int, species: String) -> Dictionary:
    if species not in ["quartz","smoky","amethyst2","garnet","fluorite","calcite","alexandrite"]: return {}
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ species.hash() ^ 0x4ab17
    if rng.randf() >= (0.028 if species=="smoky" else 0.0245): return {}
    # One solar ticket and five for each planet.
    var index := ceili(rng.randi_range(0,40)/5.0)
    if index==3 and rng.randi_range(0,2)==0: return {"planet":PAIR}
    return {"planet":NAMES[index]}

# The sphere lives in specimen space. Measure clearance against this
# crystal's faces and pin the window where the viewing ray leaves it.
static func bind(root: Node3D, sd: int, draw: Dictionary, badges: Dictionary, grown: Dictionary,
        mat: ShaderMaterial, mesh: Batch, center: Vector3, radius: float, owner := 0,
        smoky := false) -> void:
    if draw.is_empty(): return
    var body := achievement_body(draw.planet)
    var index := NAMES.find(body)
    var pair: bool = draw.planet==PAIR
    var groups := {}
    var vs := mesh.positions
    for i in range(0,vs.size(),3):
        var id := int(mesh.coords[i].x*0.5) if smoky else roundi(mesh.coords[i].x)
        if id<0 or id>7: continue
        if not groups.has(id): groups[id]=[]
        groups[id].append(i)
    var eye := VIEW.normalized()
    var best := -INF
    var choice := []
    # Try the original axis first. In a twin or a crowded group the
    # centre can lie behind a neighbouring crystal. In that case look
    # through a nearby face and use the actual chord of its owner.
    for offset: Vector2 in [Vector2.ZERO,Vector2(0,0.64),Vector2(-0.49,0.29),
            Vector2(0.49,0.29),Vector2(0,1.14)]:
        var target := center+Vector3(offset.x,offset.y,0)*radius
        var start := target+eye*8.0
        var top := -INF
        var host := -1
        var pin := []
        for id: int in groups:
            for i: int in groups[id]:
                var n := mesh.normals[i]
                if n.dot(eye)<0.02 or vs[i].dot(eye)<=top and vs[i+1].dot(eye)<=top and vs[i+2].dot(eye)<=top: continue
                var hit = Geometry3D.ray_intersects_triangle(start,-eye,vs[i],vs[i+1],vs[i+2])
                if hit!=null and hit.dot(eye)>top:
                    top = hit.dot(eye)
                    host = id
                    pin = [hit,n]
        if host<0: continue
        var pos := center
        var primary := host==owner and offset==Vector2.ZERO
        if not primary:
            var far := top
            for i: int in groups[host]:
                var hit = Geometry3D.ray_intersects_triangle(start,-eye,vs[i],vs[i+1],vs[i+2])
                if hit!=null: far = minf(far,hit.dot(eye))
            pos = pin[0]-eye*(top-far)*0.45
        var room := radius
        for i: int in groups[host]:
            var gap := (vs[i]-pos).dot(mesh.normals[i])
            if gap>0.0: room = minf(room,gap)
        var score := room*(1.0 if primary else 0.88)
        if score>best:
            best=score
            choice=[pos,room,host,pin]
        if primary and room>=radius*0.40: break
    if choice.is_empty():
        # A hole at an open neck may miss all five probe rays.
        var first: int = groups[owner][0]
        choice=[center,radius*0.41,owner,[vs[first],mesh.normals[first]]]
    center = choice[0]
    owner = choice[2]
    # From about a third of the host to a quarter. Scale by measured
    # clearance, including narrow windows, without a minimum size floor.
    # The ring, Moon and flares reach 2.02, 1.93 and 1.42 radii.
    var window_fraction := 0.48 if index==6 else 0.71
    if pair: window_fraction = 0.50
    if index==0: window_fraction = 0.70
    var scale_v: float = choice[1]*window_fraction*0.75
    mat.set_shader_parameter("planet_noise",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("planet_id",index+1)
    mat.set_shader_parameter("planet_host",owner)
    mat.set_shader_parameter("orbit",Vector4(center.x,center.y,center.z,scale_v))
    var rotation := Spin.new(mat,index,pair,sd)
    root.add_child(rotation)
    root.set_meta("planet",body)
    badges.planet = draw.planet
    grown.planet = [choice[3]]

# Start every reveal at the same longitude, regardless of shader warm-up.
class Spin extends Node:
    # Radians per second, then tilt and the bearing of the pole in degrees.
    # Venus uses the opposite spin sign, Uranus tips past horizontal.
    const ROTATION := [
        Vector3(0.25,7.25,0), Vector3(0.21,0.03,0), Vector3(-0.15,2.6,0),
        Vector3(0.32,23.44,12), Vector3(0.29,25.2,32), Vector3(0.50,3.1,10),
        Vector3(0.45,26.7,30), Vector3(0.37,97.8,4), Vector3(0.41,28.3,-12)
    ]
    var material: ShaderMaterial
    var tilt: Basis
    var rate: float
    var angle := -0.64
    var clouds := 0.0
    var earth: bool
    var moon := false
    var phase := 0.34
    var solar: RandomNumberGenerator
    # Independent clocks, at most two arcs. Both run on the CPU.
    class Flare:
        var age: float
        var limb := Vector2.ZERO
        var strength := 1.0
        var speed := 1.0
        var interval := 0.0

        func _init(delay: float) -> void:
            age = -delay

        func emit(rng: RandomNumberGenerator, other: Flare, small: bool) -> void:
            age -= interval
            interval = rng.randf_range(5.4,10.6) if small else rng.randf_range(4.0,9.0)
            var bearing := rng.randf_range(0.0,TAU)
            # Subtract overshoot to test the other loop at ignition.
            if other.limb!=Vector2.ZERO and (other.age-age)*other.speed<1.96:
                # The bases and the widest loops must stay distinct.
                bearing = other.limb.angle()+lerpf(1.15,TAU-1.15,bearing/TAU)
            limb = Vector2.from_angle(bearing)
            strength = rng.randf_range(0.62,0.89) if small else rng.randf_range(0.87,1.0)
            speed = rng.randf_range(1.02,1.26) if small else rng.randf_range(0.93,1.09)

        func pulse() -> Vector4:
            var t := age*speed
            if t<=0.0 or t>=1.96: return Vector4.ZERO
            var flash := smoothstep(0.0,0.15,t)*(1.0-smoothstep(0.15,0.86,t))
            var lift := smoothstep(0.0,0.68,t)*(1.0-smoothstep(0.68,1.96,t))
            return Vector4(limb.x,limb.y,lift*strength,flash*strength)

    var primary: Flare
    var secondary: Flare
    var boil := 0.0

    func _init(mat: ShaderMaterial, index: int, pair: bool, sd: int) -> void:
        material = mat
        var spin: Vector3 = ROTATION[index]
        rate = spin.x
        var bearing := deg_to_rad(spin.z)
        tilt = Basis(Vector3(sin(bearing),0,cos(bearing)),deg_to_rad(spin.y))
        earth = index==3
        moon = pair
        if index==0:
            solar = RandomNumberGenerator.new()
            solar.seed = sd ^ mat.shader.resource_path.hash() ^ 0x51a7
            primary = Flare.new(solar.randf_range(1.0,4.0))
            boil = solar.randf_range(0.0,TAU)
            secondary = Flare.new(solar.randf_range(1.8,6.8))
        _process(0.0)

    func _ready() -> void:
        # The card wraps the built stone and copies its badges. Expose the
        # nine-body id there too, without changing the collection label.
        var stone := get_parent()
        var card := stone.get_parent()
        var label: String = stone.get_meta("astra_genes",{}).get("planet","")
        if card and not label.is_empty() and card.get_meta("astra_genes",{}).get("planet","")==label:
            card.set_meta("planet",stone.get_meta("planet"))

    func _process(delta: float) -> void:
        angle = fmod(angle+delta*rate,TAU)
        material.set_shader_parameter("planet_frame",tilt*Basis(Vector3.UP,angle))
        if earth:
            clouds = fmod(clouds+delta*0.048,TAU)
            material.set_shader_parameter("cloud_turn",Vector2.from_angle(clouds))
            if moon:
                phase = fmod(phase+delta*0.26,TAU)
                var satellite := tilt*Vector3(-cos(phase),0,sin(phase))*1.66
                material.set_shader_parameter("moon_center",satellite)
        elif solar:
            _sun(delta)

    func _sun(delta: float) -> void:
        boil = fmod(boil+delta*1.72,TAU)
        material.set_shader_parameter("solar_flow",Vector2.from_angle(boil))
        primary.age += delta
        secondary.age += delta
        # Resolve both clocks in chronological order even after a pause.
        while primary.age>=primary.interval or secondary.age>=secondary.interval:
            if primary.age-primary.interval>=secondary.age-secondary.interval:
                primary.emit(solar,secondary,false)
            else:
                secondary.emit(solar,primary,true)
        material.set_shader_parameter("solar_flare",primary.pulse())
        material.set_shader_parameter("solar_flare_b",secondary.pulse())
