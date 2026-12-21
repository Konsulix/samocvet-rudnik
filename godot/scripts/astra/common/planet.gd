## Seed-only lottery. The name is both the card label and the collection id.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const NAMES := ["Sun","Mercury","Venus","Earth","Mars","Jupiter","Saturn","Uranus","Neptune"]
const VIEW := Vector3(0,0.215,1)

static func genes(sd: int, species: String) -> Dictionary:
    if species not in ["quartz","smoky","amethyst2","garnet","fluorite","calcite","alexandrite"]: return {}
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ species.hash() ^ 0x4ab17
    if rng.randf() >= (0.028 if species=="smoky" else 0.0245): return {}
    # One solar ticket and five for each planet.
    var index := ceili(rng.randi_range(0,40)/5.0)
    return {"planet":NAMES[index]}

# The sphere lives in specimen space. Measure clearance against this
# crystal's faces and pin the window where the viewing ray leaves it.
static func bind(root: Node3D, draw: Dictionary, badges: Dictionary, grown: Dictionary,
        mat: ShaderMaterial, mesh: Batch, center: Vector3, radius: float, owner := 0,
        smoky := false) -> void:
    if draw.is_empty(): return
    var index := NAMES.find(draw.planet)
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
    var scale_v := maxf(choice[1],radius*0.24)*(0.48 if index==6 else 0.71)
    mat.set_shader_parameter("planet_noise",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("planet_id",index+1)
    mat.set_shader_parameter("planet_host",owner)
    mat.set_shader_parameter("orbit",Vector4(center.x,center.y,center.z,scale_v))
    var rotation := Spin.new()
    rotation.material = mat
    root.add_child(rotation)
    root.set_meta("planet",draw.planet)
    badges.planet = draw.planet
    grown.planet = [choice[3]]

# Start every reveal at the same longitude, regardless of shader warm-up.
class Spin extends Node:
    var material: ShaderMaterial
    var angle := -0.36

    func _process(delta: float) -> void:
        angle = fmod(angle+delta*0.072,TAU)
        material.set_shader_parameter("planet_angle",angle)
