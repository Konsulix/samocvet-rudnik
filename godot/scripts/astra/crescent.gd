## A broken geode. A common angular coordinate drives the agate seams,
## chisel scars and the implantation sites of the crystals on the inner lip.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const LENGTH := 152
const PROFILE := 48

var batch := Batch.new()
var material := ShaderMaterial.new()
var margin := 0.0
var side: float
var first: float
var last: float
var phase: float
var width: float
var rise: float
var chisel := FastNoiseLite.new()

func _init(rng: RandomNumberGenerator, mirror: float) -> void:
    side = mirror
    first = rng.randf_range(0.76,1.49)
    last = rng.randf_range(5.85,6.45)
    phase = rng.randf_range(-PI,PI)
    width = rng.randf_range(0.93,1.1)
    rise = rng.randf_range(1.0,1.16)
    chisel.seed = rng.randi()
    chisel.frequency = 2.71
    chisel.fractal_octaves = 4

func inward(a: float) -> Vector3:
    return -Vector3(side * cos(a) / width, sin(a) / rise,0).normalized()

func profile(a: float, b: float) -> Vector3:
    var rim := minf(a - first,last - a)
    var taper := 0.36 + 0.64 * smoothstep(-0.02,0.67,rim)
    var turn := a + 0.031 * cos(b * 3.0 + phase) * (1.0 - smoothstep(0,0.22,rim))
    var normal := Vector3(side * width * cos(turn), rise * sin(turn), 0)
    var outer := 1.53 + 0.053 * sin(5*a + phase) + 0.043 * sin(9*a - phase)
    var inner := 0.96 + 0.090 * cos(3*a - phase) + 0.064 * sin(6*a + phase)
    var half := (outer - inner) * 0.5 * taper
    var wave := 0.083 * cos(2*a + phase) + 0.043 * sin(5*a)
    var r := 0.5 * (outer + inner) + half * signf(cos(b)) * pow(absf(cos(b)),0.77)
    var z := signf(sin(b)) * pow(absf(sin(b)),0.58)
    var p := normal * (r + 0.025 * sin(a * 14.0 + phase))
    p.z = wave + z * taper * (0.50 + 0.062 * sin(a * 4.0 - phase))
    # Broaden the outer rind only. The inner arc retains its original seats.
    var shelf := smoothstep(-0.55,0.70,cos(b))*margin*taper
    p += normal*shelf*0.25
    p.z += z*shelf
    var chip := chisel.get_noise_3dv(p)
    var heavy := 0.055 + 0.083 * maxf(0.0,cos(b))
    p += normal * chip * heavy
    p.z += (0.11 - absf(z) * 0.068) * chisel.get_noise_3dv(p + Vector3.ONE)
    return p

func seam(a: float, scatter: float) -> Vector3:
    var p := profile(a,0.0)
    var d := 0.29 * sin(p.y * 3.1 + phase + 0.49 * p.x) + 0.12 * sin(p.x * 6.2 + p.y * 4.8)
    return profile(a,asin(d + scatter))

func seat(angle: float, toward_camera: float) -> Vector3:
    return profile(angle, PI - toward_camera)

func _face(batch: Batch, a: Vector3, b: Vector3, c: Vector3, u: float, v: float, w: float) -> void:
    var n := (b - a).cross(c - a).normalized() * side
    batch.vertex(a,n,Color.WHITE,Vector2(cos(u),sin(u)))
    if side > 0.0:
        batch.vertex(c,n,Color.WHITE,Vector2(cos(w),sin(w)))
        batch.vertex(b,n,Color.WHITE,Vector2(cos(v),sin(v)))
    else:
        batch.vertex(b,n,Color.WHITE,Vector2(cos(v),sin(v)))
        batch.vertex(c,n,Color.WHITE,Vector2(cos(w),sin(w)))

func make(parent: Node3D, rng: RandomNumberGenerator) -> void:
    var previous := PackedVector3Array()
    var prev_angle := PackedFloat32Array()
    for i in LENGTH + 1:
        var cross_section := PackedVector3Array()
        var angles := PackedFloat32Array()
        var mid := Vector3.ZERO
        var end := i == 0 or i == LENGTH
        for j in PROFILE:
            var u := i + (0.0 if end else rng.randf_range(-0.31,0.31))
            var v := j + rng.randf_range(-0.26,0.26) + (i % 2) * 0.38
            var b := v * TAU / PROFILE
            var p := profile(lerpf(first,last,u / LENGTH),b)
            var k := 1.0 - smoothstep(0.1,1.0,absf(sin(b)))
            p += Vector3(rng.randfn(),rng.randfn(),rng.randfn()) * (0.003 + k * 0.013)
            cross_section.append(p)
            angles.append(b)
            mid += p
        if end:
            mid /= PROFILE
            var out := Vector3(-sin(first) * side,cos(first),0)
            if i == 0:
                out = -out
            else:
                out = Vector3(-sin(last) * side,cos(last),0)
            mid += out * 0.048
            for j in PROFILE:
                batch.triangle(mid,cross_section[j-1],cross_section[j],out,Color.WHITE,Vector2(1.0,0))
        if i > 0:
            for j in PROFILE:
                _face(batch, previous[j-1], cross_section[j-1], previous[j],
                        prev_angle[j-1], angles[j-1], prev_angle[j])
                _face(batch, previous[j], cross_section[j-1], cross_section[j],
                        prev_angle[j], angles[j-1], angles[j])
        previous = cross_section
        prev_angle = angles
    var mat := material
    mat.shader = load("res://shaders/astra/crescent.gdshader")
    mat.set_shader_parameter("stone",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("phase",phase)
    batch.finish(parent,"Geode shell",mat,"base")
