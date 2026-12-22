## Keeper's loom. Each row of the pattern is a wire, with nine knots in
## (across, fraction of height, towards viewer). The fourth component is
## its radius in prism units. Up to four wires, eight spans per wire.
extends RefCounted

const KEY := "keepers_loom"
const LABEL := "Keeper's loom"
const SPANS := 8
const LIMIT := 4

static func bind(mat: ShaderMaterial, sd: int, frame: Basis, height: float, hand: float,
        pattern: Array, opts := {}) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([sd,0x765ae12])
    var count := ceili(mini(LIMIT,pattern.size())*clampf(opts.get("density",1.0),0.0,1.0))
    var low := float(opts.get("low",0.0))
    var high := float(opts.get("high",1.0))
    var width := float(opts.get("width",1.0))
    var thick := float(opts.get("thick",1.0))
    var shift := Vector2(opts.get("side",0.0),opts.get("depth",0.0))
    var front := (frame.transposed()*Vector3.BACK).slide(Vector3.UP)
    if front.length_squared()<0.001: front = Vector3.BACK
    front = front.normalized().rotated(Vector3.UP,rng.randf_range(-0.41,0.41))
    var across := Vector3.UP.cross(front)*hand
    var knots := PackedVector4Array()
    knots.resize(LIMIT*(SPANS+3))
    var phase := rng.randf()
    for j in count:
        var path: Array = pattern[j]
        assert(path.size()==SPANS+1)
        var off := j*(SPANS+3)+1
        var breadth := width*rng.randf_range(0.82,1.04)
        var lean := rng.randf_range(-0.17,0.17)
        for i in SPANS+1:
            var k: Vector4 = path[i]
            var x := k.x+(k.y-0.5)*lean+rng.randf_range(-0.048,0.048)
            var z := k.z+rng.randf_range(-0.066,0.066)
            var p := across*(shift.x+breadth*x)+front*(shift.y+width*z)
            p.y = height*lerpf(low,high,k.y)
            knots[off+i] = Vector4(p.x,p.y,p.z,k.w*thick)
        # Extrapolate endpoints so the tangent stays finite at the tips.
        knots[off-1] = knots[off]*2.0-knots[off+1]
        knots[off+SPANS+1] = knots[off+SPANS]*2.0-knots[off+SPANS-1]
    mat.set_shader_parameter("loom_knots",knots)
    mat.set_shader_parameter("loom_count",count)
    mat.set_shader_parameter("loom_metal",opts.get("metal",Vector3(1.0,0.68,0.25)))
    mat.set_shader_parameter("loom_flow",Vector2(phase,opts.get("speed",0.12)))
