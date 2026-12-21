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

# Diameter relative to the card's longest stone axis. This is a target,
# never a licence to clip the Moon, a ring or a flare at a crystal face.
const CARD_DIAMETER := 0.10

# Retain a little extra clearance even at the card floor.
const RESERVE := 0.96

class CrystalWindow:
    var surface := TriangleMesh.new()
    var faces := {}
    var shells := {}
    var mesh: Batch
    var eye := VIEW.normalized()
    var up := eye.cross(Vector3.RIGHT)
    var smoky: bool
    var frame: AABB
    var center: Vector3
    var host := -1
    var pin := []
    var clearance := 0.0
    var goal: float
    var preferred := 0.0
    var axis := 0.5

    func _init(root: Node3D, batch: Batch, smoke: bool, fraction: float) -> void:
        mesh = batch
        smoky = smoke
        var vs := mesh.positions
        frame = AABB(vs[0],Vector3.ZERO)
        for i in range(0,vs.size(),3):
            var id := _id(i)
            for k in 3: frame = frame.expand(vs[i+k])
            if id<0 or id>7: continue
            if not faces.has(id): faces[id]=[]
            faces[id].append(i)
        for part in root.get_children():
            if part is MeshInstance3D: frame = frame.merge(part.transform*part.get_aabb())
        goal = frame.get_longest_axis_size()*0.5*CARD_DIAMETER/fraction
        surface.create_from_faces(vs)

    func _id(i: int) -> int:
        return floori(mesh.coords[i].x*0.5+0.0625) if smoky else roundi(mesh.coords[i].x)

    # Measure distance to finite triangles. Extending the plane of a
    # nick across a whole calcite spear can cut straight through its core.
    func _room(p: Vector3, id: int, limit: float) -> float:
        var vs := mesh.positions
        var r2 := limit*limit
        for i: int in faces[id]:
            var a := vs[i]
            var b := vs[i+1]
            var c := vs[i+2]
            var n := (b-a).cross(c-a).normalized()
            var d := (p-a).dot(n)
            if d*d>=r2: continue
            if n!=Vector3.ZERO and (b-a).cross(p-a).dot(n)>=0.0 \
                    and (c-b).cross(p-b).dot(n)>=0.0 and (a-c).cross(p-c).dot(n)>=0.0:
                r2 = d*d
            else:
                r2 = minf(r2,p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,a,b)))
                r2 = minf(r2,p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,b,c)))
                r2 = minf(r2,p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,c,a)))
            if r2<=clearance*clearance: return 0.0
        return sqrt(r2)

    # Stay in the first continuous chord of the visible crystal, even
    # where several bodies overlap or a neck opens into a cavity.
    func probe(target: Vector3, original := -1, fraction := 0.5) -> void:
        var hit := surface.intersect_ray(target+eye*8.0,-eye)
        if hit.is_empty(): return
        var id := _id(hit.face_index*3)
        if not faces.has(id): return
        var front: Vector3 = hit.position
        var back := surface.intersect_ray(front-eye*0.0005,-eye)
        # A buried tip of another crystal can lie just behind this
        # face. It does not mark the rear wall of the visible host.
        if not back.is_empty() and _id(back.face_index*3)!=id:
            if not shells.has(id):
                var shell := TriangleMesh.new()
                var triangles := PackedVector3Array()
                for i: int in faces[id]:
                    for j in 3: triangles.append(mesh.positions[i+j])
                shell.create_from_faces(triangles)
                shells[id] = shell
            back = shells[id].intersect_ray(front-eye*0.0005,-eye)
        if back.is_empty(): return
        var depth := front.distance_to(back.position)
        if depth*0.5<=clearance: return
        var p := front-eye*(depth*fraction)
        var along := (front-target).dot(eye)
        if original==id and along>0.0 and along<depth: p=target
        var room := _room(p,id,minf(front.distance_to(p),p.distance_to(back.position)))
        if room<=clearance: return
        # A neighbour can hide part of a perfectly safe orbit. Check
        # the projected rim before moving the callout to a new face.
        for k in 12:
            var offset := Vector2.from_angle(k*TAU/12.0)
            var aim := front+(up*offset.y+Vector3.RIGHT*offset.x)*minf(room,goal)*0.82
            var test := surface.intersect_ray(aim+eye*8.0,-eye)
            if test.is_empty() or _id(test.face_index*3)!=id:
                room *= 0.67
                if room<=clearance: return
        axis = front.distance_to(p)/depth
        center = p
        clearance = room
        host = id
        pin = [front,hit.normal]

    func find_window(origin: Vector3, owner: int, radius: float) -> void:
        probe(origin,owner)
        # Preserve the old size in a generous central window.
        if host>=0:
            preferred = radius
            for i: int in faces[host]:
                var gap := (mesh.positions[i]-center).dot(mesh.normals[i])
                if gap>0.0: preferred = minf(preferred,gap)
            preferred *= 0.75
        if clearance*RESERVE>=goal: return
        probe(origin)
        # Revisit the old upper windows before relocating the inclusion.
        for uv: Vector2 in [Vector2(0,0.64),Vector2(-0.49,0.29),Vector2(0.49,0.29),Vector2(0,1.14)]:
            if clearance*RESERVE>=goal: return
            probe(origin+Vector3(uv.x,uv.y,0)*radius,-1,0.45)
        for k in 8:
            if clearance*RESERVE>=goal: return
            var off := Vector2.from_angle(k*PI/4.0)
            probe(origin+(up*off.y+Vector3.RIGHT*off.x)*goal*0.68)
        # Try the centres of substantial neighbours before scanning
        # empty space in an arch, fan or druse.
        var vs := mesh.positions
        for id: int in faces:
            if clearance*RESERVE>=goal: return
            var bounds := AABB(vs[faces[id][0]],Vector3.ZERO)
            for i: int in faces[id]:
                for k in 3: bounds = bounds.expand(vs[i+k])
            if bounds.get_shortest_axis_size()>2.0*clearance: probe(bounds.get_center())
        var step := frame.get_longest_axis_size()*0.10
        for y in range(4,-5,-1):
            for x: int in [0,-1,1,-2,2,-3,3,-4,4]:
                if clearance*RESERVE>=goal: return
                probe(frame.get_center()+(up*y+Vector3.RIGHT*x)*step)
        # A very narrow arch may sit between all the grid lines.
        if host<0:
            for i: int in faces[owner]:
                probe((vs[i]+vs[i+1]+vs[i+2])/3.0)
                if host>=0: break
        # On an oblique spear the widest section can be away from
        # the midpoint. Refine both the projection and the depth.
        var shift := 0.16
        for pass_v in 5:
            if clearance*RESERVE>=goal: return
            step *= 0.5
            var at := center
            var depth := axis
            probe(at)
            for sign_v in [-1.0,1.0]:
                probe(at,-1,clampf(depth+sign_v*shift,0.2,0.8))
            shift *= 0.5
            for k in 8:
                if clearance*RESERVE>=goal: return
                var offset := Vector2.from_angle(k*PI/4.0)
                var next := at+(up*offset.y+Vector3.RIGHT*offset.x)*step
                probe(next)
                if absf(axis-0.5)>0.05: probe(next,-1,axis)

static func bind(root: Node3D, sd: int, draw: Dictionary, badges: Dictionary, grown: Dictionary,
        mat: ShaderMaterial, mesh: Batch, center: Vector3, radius: float, owner := 0,
        smoky := false) -> void:
    if draw.is_empty(): return
    var body := achievement_body(draw.planet)
    var index := NAMES.find(body)
    var pair: bool = draw.planet==PAIR
    # The ring, Moon and flares reach 2.02, 1.93 and 1.42 radii.
    var window_fraction := 0.48 if index==6 else 0.71
    if pair: window_fraction = 0.50
    if index==0: window_fraction = 0.70
    var window := CrystalWindow.new(root,mesh,smoky,window_fraction)
    window.find_window(center,owner,radius)
    if window.host<0: return
    center = window.center
    owner = window.host
    # Keep the existing three-quarter scale in generous windows. In a
    # narrow one spend only as much of the reserve as the card needs.
    var scale_v := minf(window.clearance*RESERVE,maxf(window.preferred,window.goal))*window_fraction
    mat.set_shader_parameter("planet_noise",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("planet_id",index+1)
    mat.set_shader_parameter("planet_host",owner)
    mat.set_shader_parameter("orbit",Vector4(center.x,center.y,center.z,scale_v))
    var rotation := Spin.new(mat,index,pair,sd)
    root.add_child(rotation)
    root.set_meta("planet",body)
    badges.planet = draw.planet
    grown.planet = [window.pin]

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
