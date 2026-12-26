## Skeleton in specimen space. Each sample stores the position and
## the outside radius. The path is directed from the mouth to the tip.
extends RefCounted

class Bolt:
    var knots: PackedVector4Array
    var cleft: Vector3
    var mouth: bool
    var azimuth: float
    var size: float
    var seed_v: int

var rng := RandomNumberGenerator.new()
var bolts: Array[Bolt] = []
var badges := {}
var pins := {}
var dye := Vector3(3.6,0.46,0.72)
var sand := Vector3(0.52,0.34,0.19)
var glow := Color("548384")
var phase: float
var flip: float

func _init(sd: int) -> void:
    rng.seed = sd ^ 0x7d06231
    phase = rng.randf_range(0.0,12.0)
    flip = -1.0 if rng.randf()<0.5 else 1.0
    var tone := rng.randf()
    if tone<0.25:
        dye = Vector3(0.35,1.42,4.35)
        sand = Vector3(0.32,0.31,0.32)
        glow = Color("ad6635")
    elif tone<0.48:
        dye = Vector3(0.94,0.55,3.8)
        sand = Vector3(0.41,0.26,0.17)
        glow = Color("8ba551")
    root()

func badge(id: String, label: String, p: Vector4) -> void:
    badges[id] = label
    pins[id] = [[Vector3(p.x,p.y,p.z+p.w),Vector3.BACK]]

func path(knots: PackedVector4Array, cleft := Vector3.ZERO, mouth := false) -> Bolt:
    var b := Bolt.new()
    b.knots = knots
    b.cleft = cleft
    b.mouth = mouth
    b.azimuth = rng.randf_range(-0.25,0.25)
    b.seed_v = rng.randi()
    for v in knots: b.size = maxf(b.size,v.w)
    bolts.append(b)
    return b

func pt(x: float, y: float, z: float, r: float, delta := 0.075) -> Vector4:
    return Vector4(flip*(x+rng.randf_range(-delta,delta)), y+rng.randf_range(-delta,delta),
            z+rng.randf_range(-delta,delta),r*rng.randf_range(0.88,1.13))

func root() -> void:
    var a := pt(-0.36,0.93,0.31,0.32)
    var b := pt(-0.23,0.52,0.03,0.224)
    var c := pt(0.095,0.29,0.0,0.20)
    var d := pt(-0.015,-0.065,-0.032,0.166)
    var e := pt(0.30,-0.34,0.035,0.11)
    var f := pt(0.27,-0.65,0.11,0.079)
    path([a,b,c,d,e,f,pt(0.51,-0.83,0.15,0.042),pt(0.61,-1.13,0.25,0.008)],
            Vector3(0.14,0.91,1.30),true)
    badge("fulgurite_root","Root",a)
    var g := pt(0.57,0.185,-0.06,0.118)
    var h := pt(0.77,-0.098,-0.145,0.069)
    path([Vector4(c.x,c.y,c.z,c.w*0.69), g,h,pt(1.09,-0.19,-0.22,0.037),pt(1.22,-0.41,-0.27,0.009)],
            Vector3(0.18,0.88,0.97))
    path([Vector4(g.x,g.y,g.z,0.066),pt(0.86,0.40,0.01,0.042),pt(1.09,0.37,0.015,0.009)])
    var i := pt(-0.49,-0.20,0.13,0.10)
    path([Vector4(d.x,d.y,d.z,d.w*0.76),i,pt(-0.63,-0.57,0.13,0.06),
            pt(-0.9,-0.78,0.20,0.027),pt(-0.92,-0.95,0.23,0.007)],Vector3(0.22,0.82,1.12))
    path([Vector4(i.x,i.y,i.z,0.058),pt(-0.86,-0.18,0.039,0.041),pt(-1.11,-0.29,-0.013,0.009)])
    path([Vector4(e.x,e.y,e.z,0.064),pt(0.56,-0.36,0.29,0.034),pt(0.75,-0.56,0.41,0.008)])
    path([Vector4(f.x,f.y,f.z,0.042),pt(-0.02,-0.81,0.005,0.025),pt(-0.11,-1.03,-0.13,0.008)])
