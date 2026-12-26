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

# Smaller paths break twice as often per unit length. Spurs branch late
# and choose a different step angle from the larger descending leader.
func child(knot: Vector4, radius: float) -> Vector4:
    return Vector4(knot.x,knot.y,knot.z,radius)

func spur(knot: Vector4, reach: Vector3, r: float, fork := false) -> void:
    var direction := Vector3(reach.x*flip,reach.y,reach.z)
    var cross_dir := direction.cross(Vector3.BACK).normalized()
    var sign_bend := -1.0 if rng.randf()<0.5 else 1.0
    var nodes := PackedVector4Array([child(knot,r)])
    var count := rng.randi_range(4,6)
    for i in range(1,count+1):
        var t := float(i)/count
        var jump := direction.length()/count*rng.randf_range(0.13,0.56)*sign_bend
        var n := direction*t+cross_dir*jump+Vector3.BACK*rng.randf_range(-r,r)
        nodes.append(Vector4(knot.x+n.x,knot.y+n.y,knot.z+n.z,r*pow(1.0-t,1.05)+0.0015))
        sign_bend *= -1.0
    path(nodes)
    if fork:
        var side := reach.rotated(Vector3.BACK,rng.randf_range(0.54,1.15)*sign_bend)
        spur(nodes[2],side*rng.randf_range(0.41,0.69),r*0.49)

func root() -> void:
    var swing := rng.randf_range(-0.15,0.10)
    var a := pt(-0.28+swing,0.89,0.36,0.366)
    var b := pt(-0.17+swing,0.50,0.015,0.266)
    var c := pt(0.23,0.19,-0.05,0.202)
    var d := pt(0.02,-0.20,0.075,0.165)
    var e := pt(0.49,-0.44,0.005,0.105)
    var f := pt(0.45,-0.79,-0.115,0.066)
    var tip := pt(0.71,-0.98,0.035,0.027)
    path([a,b,c,d,e,f,tip,pt(0.74,-1.23,0.03,0.002)],
            Vector3(0.23,0.89,1.03),true)
    badge("fulgurite_root","Root",a)
    var g := pt(-0.67,0.16,-0.05,0.147)
    var h := pt(-0.57,-0.25,0.016,0.094)
    var i := pt(-0.91,-0.51,0.099,0.054)
    path([child(b,0.178),g,h,i,pt(-0.95,-0.74,0.073,0.031),pt(-1.11,-0.93,0.065,0.002)],
            Vector3(0.18,0.82,rng.randf_range(0.51,0.98)))
    spur(g,Vector3(-0.52,-0.12,-0.2),0.066,rng.randf()<0.52)
    spur(i,Vector3(0.26,-0.53,0.12),0.039,rng.randf()<0.56)
    var j := pt(0.72,0.26,0.08,0.101)
    var k := pt(0.94,-0.06,0.18,0.065)
    path([child(c,0.123),j,k,pt(1.18,-0.10,0.25,0.027),pt(1.27,-0.29,0.29,0.002)],
            Vector3(0.18,0.74,rng.randf_range(0.51,1.0)))
    if rng.randf()<0.64: spur(j,Vector3(0.41,0.32,0.06),0.046,true)
    if rng.randf()<0.64: spur(k,Vector3(-0.046,-0.41,0.21),0.033)
    spur(d,Vector3(-0.35,-0.83,0.112),0.083,true)
    if rng.randf()<0.67: spur(e,Vector3(0.52,-0.38,0.39),0.052,true)
    spur(f,Vector3(-0.18,-0.41,-0.09),0.032)
