## A late generation of peach stilbite. Broad, thin books diverge from
## one pinched root in two uneven sheaves, sometimes with a smaller tuft.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Crag := preload("res://scripts/astra/quartz_crag.gd")
const Point := preload("res://scripts/astra/quartz_point.gd")
const ENABLE_COMPANIONS := false

var asset_quartz_stilbite := load("res://shaders/astra/quartz_stilbite.gdshader") as Shader
var asset_quartz_growth := load("res://assets/astra/quartz_growth.png") as Texture2D
var asset_inclusions := load("res://assets/astra/inclusions.png") as Texture2D
var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var site := Vector3.ZERO
var span := 0.0
var colour := 0.0
var pin := []

static func occurs(seed_v: int, kind: String) -> bool:
    if not ENABLE_COMPANIONS: return false
    var draw := RandomNumberGenerator.new()
    draw.seed = seed_v ^ 0x517bd291
    return draw.randf() < (0.06 if kind=="compact" else (0.36 if kind=="wide" else 0.18))

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func place(seed_v: int, crag: Crag, points: Array[Point], kind: String) -> void:
    if not occurs(seed_v,kind): return
    rng.seed = seed_v ^ 0x7324756a
    var hand := -1.0 if rng.randf()<0.5 else 1.0
    var best := -INF
    # Prefer the visible foot of the cluster with a sound margin beyond it.
    for i in 53:
        var side := hand if i<32 else -hand
        var q := Vector2(_f(0.12,0.68)*side,_f(0.37,0.82))*crag.extent
        var root := crag.pin(q)
        if not root.is_finite(): continue
        var space := 0.44
        for p in points:
            var rel := p.frame.transposed()*(root+Vector3.UP*0.13-p.origin)
            rel.y -= clampf(rel.y,0.0,p.height*p.radius)
            space = minf(space,rel.length()-0.94*p.radius)
        var slope := 0.0
        for j in 4:
            var around := crag.pin(q+Vector2.from_angle(0.5*PI*j)*0.103)
            if not around.is_finite():
                slope += 0.23
            else:
                slope += absf(around.y-root.y)
        var score := minf(0.218,space)+0.13*q.y-0.35*slope+0.14*absf(q.x)
        score -= 0.61*maxf(0,space-0.245)
        if side==hand: score += 0.068
        if score>best:
            best = score
            site = root
            span = clampf(0.194+0.30*space,0.153,0.276)
    if not is_finite(best): return
    span *= _f(0.87,1.07)
    colour = _f(0.03,0.96)
    var tilt := _f(-0.41,0.41)
    var lift := _f(0.36,0.99)
    var angle := _f(0.36,0.62)
    var taller := -1.0 if rng.randf()<0.5 else 1.0
    var symmetry := _f(0.49,1.02)
    var reach := -1.0
    for side: float in [-1,1]:
        var turn := tilt+side*lift+_f(-0.15,0.15)
        var width := _f(0.82,1.19)*angle
        var scale2 := _f(0.97,1.17)*(1.0 if side==taller else symmetry)
        # Layer the plates in depth. In profile the fans are still full.
        for layer in 3:
            var count := rng.randi_range(5,9)
            for i in count:
                var t := (2.0*i/(count-1.0))-1.0
                var yaw := turn+t*width+_f(-0.09,0.09)
                var front := layer*0.35+_f(-0.33,-0.084)
                var dir := Vector3(sin(yaw),cos(yaw),front).normalized()
                var size := span*scale2*_f(0.82,1.18)*(1.0-0.23*t*t-0.11*layer)
                var marker := _book(site,dir,size,_f(-0.69,0.69))
                var rank := (marker[0] as Vector3).y+front*span*0.45
                if rank>reach:
                    reach = rank
                    pin = marker
    crag.shadow(site,span*1.15,0.94)
    if rng.randf()<0.68:
        var q := Vector2(site.x,site.z)+Vector2(-signf(site.x)*_f(0.126,0.25),_f(-0.08,0.083))
        var anchor := crag.pin(q)
        if anchor.is_finite():
            for i in rng.randi_range(13,21):
                var yaw := _f(-0.65,0.65)-tilt
                var dir := Vector3(sin(yaw),cos(yaw),_f(0.08,0.72)).normalized()
                _book(anchor,dir,span*_f(0.34,0.75),_f(-0.94,0.88))
            crag.shadow(anchor,span*0.76,0.89)

func _book(origin: Vector3, dir: Vector3, length: float, roll: float) -> Array:
    var right := dir.cross(Vector3.BACK).normalized()
    var frame := Basis(right,dir,right.cross(dir))*Basis(Vector3.UP,roll)
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.origin = origin-dir*(length*0.084)
    batch.height = 1.0
    batch.scale = length
    var wide := _f(0.084,0.174)
    var thick := _f(0.028,0.064)
    var bias := _f(-0.041,0.042)
    var glaze := Color(_f(0.07,0.98),_f(0.14,0.99),0.0,colour)
    var uv := Vector2(wide,thick)
    var prev := PackedVector3Array()
    for j in 4:
        var t := [0.0,0.32,0.86,1.0][j] as float
        var w := wide*([0.49,0.83,1.0,0.56][j] as float)
        var d := thick*([0.83,1.0,1.0,0.62][j] as float)
        var ring := PackedVector3Array()
        for v: Vector2 in [Vector2(1,0.57),Vector2(0.82,1),Vector2(-0.81,1),Vector2(-1,0.43),
                Vector2(-1,-0.57),Vector2(-0.74,-1),Vector2(0.80,-1),Vector2(1,-0.47)]:
            ring.append(Vector3(w*v.x,t+bias*v.x*t,d*v.y))
        if j==0 or j==3:
            glaze.b = 1.0
            for i in range(2,ring.size()):
                batch.local_tri(ring[0],ring[i-1],ring[i],Vector3.UP if j==3 else Vector3.DOWN,glaze,uv)
        if j>0:
            glaze.b = 0.61 if j==3 else 0.0
            for i in ring.size():
                var n := (ring[i-1]+ring[i]).slide(Vector3.UP)
                batch.local_tri(prev[i-1],prev[i],ring[i],n,glaze,uv)
                batch.local_tri(prev[i-1],ring[i],ring[i-1],n,glaze,uv)
        prev = ring
    return [batch.origin+dir*length,frame.y]

func finish(parent: Node3D) -> void:
    if span<=0: return
    var mat := ShaderMaterial.new()
    mat.shader = asset_quartz_stilbite
    mat.set_shader_parameter("growth",asset_quartz_growth)
    mat.set_shader_parameter("layers",asset_inclusions)
    batch.finish(parent,"Stilbite",mat,"stilbite")
