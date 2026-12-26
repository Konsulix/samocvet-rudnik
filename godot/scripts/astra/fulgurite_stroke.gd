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
enum Form { ROOT, FLUTE, FORK, TRACE, RETURN, STILL }
var form: Form
var phase: float
var polish: float
var rock := -1
var hue: int
var break_sites: Array[Vector4] = []
var pin_target := Vector4.ZERO
var flip: float

func _init(sd: int) -> void:
    rng.seed = sd ^ 0x7d06231
    phase = rng.randf_range(0.0,12.0)
    flip = -1.0 if rng.randf()<0.5 else 1.0
    var dice := rng.randf()
    form = Form.ROOT if dice<0.24 else Form.FLUTE if dice<0.43 else Form.FORK if dice<0.63 \
            else Form.TRACE if dice<0.78 else Form.RETURN if dice<0.90 else Form.STILL
    var tone := rng.randf()
    hue = 0 if tone<0.29 else 1 if tone<0.52 else 2 if tone<0.70 else 3 if tone<0.89 else 4
    match hue:
        0:
            dye = Vector3(3.35,0.54,0.72)
            sand = Vector3(0.55,0.37,0.225)
            glow = Color("527f7c")
        1:
            dye = Vector3(0.35,1.39,4.14)
            sand = Vector3(0.39,0.368,0.34)
            glow = Color("945931")
        2:
            dye = Vector3(0.99,0.64,3.8)
            sand = Vector3(0.46,0.29,0.168)
            glow = Color("88994c")
        3:
            dye = Vector3(1.81,0.82,0.33)
            sand = Vector3(0.47,0.294,0.16)
            glow = Color("406ba7")
        4:
            dye = Vector3(1.35,2.38,0.82)
            sand = Vector3(0.524,0.428,0.322)
            glow = Color("73518f")
    dye *= Vector3(rng.randf_range(0.88,1.16),rng.randf_range(0.87,1.16),rng.randf_range(0.9,1.11))
    sand *= rng.randf_range(0.69,1.16)
    polish = 0.21+0.79*pow(rng.randf(),0.55)
    match form:
        Form.FLUTE: flute()
        Form.RETURN: return_stroke()
        Form.STILL: stillfall()
        _: root()
    var t := bolts[0].knots[0] if pin_target==Vector4.ZERO else pin_target
    badge(["sea","amber","olive","frost","dusk"][hue],
            ["Sea glass","Honey","Olive","Frost","Dusk"][hue],t)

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
    var nodes := PackedVector4Array([child(knot,r)])
    var count := rng.randi_range(3,5)
    for i in range(1,count+1):
        var t := float(i)/count
        var jump := direction.length()/count*rng.randf_range(-0.88,0.88)
        var n := direction*t+cross_dir*jump+Vector3.BACK*rng.randf_range(-r,r)
        nodes.append(Vector4(knot.x+n.x,knot.y+n.y,knot.z+n.z,r*pow(1.0-t,1.05)+0.0015))
    path(nodes)
    if fork:
        var side := reach.rotated(Vector3.BACK,rng.randf_range(0.54,1.15)*(-1 if rng.randf()<0.5 else 1))
        spur(nodes[2],side*rng.randf_range(0.41,0.69),r*0.49)

func root() -> void:
    var swing := rng.randf_range(-0.15,0.06)
    var a := pt(-0.59+swing,0.91,0.29,0.337)
    var b := pt(-0.24+swing,0.53,0.015,0.24)
    var c := pt(0.19,0.40,-0.05,0.201)
    var d := pt(-0.025,-0.055,0.06,0.17)
    var e := pt(0.49,-0.35,-0.026,0.116)
    var f := pt(0.47,-0.76,-0.115,0.075)
    var tip := pt(0.79,-1.03,0.035,0.035)
    path([a,b,c,d,e,f,tip,pt(0.88,-1.34,0.03,0.002)],
            Vector3(0.16,0.91,rng.randf_range(0.94,1.26)),true)
    badge("fulgurite_root","Storm root",d)
    var g := pt(-0.53,-0.22,-0.069,0.117)
    var h := pt(-0.47,-0.62,0.016,0.073)
    var i := pt(-0.83,-0.93,0.099,0.042)
    path([child(d,0.127),g,h,i,pt(-0.84,-1.19,0.064,0.002)],
            Vector3(0.15,0.82,rng.randf_range(0.71,1.02)))
    spur(g,Vector3(-0.61,-0.39,-0.2),0.066,rng.randf()<0.54)
    spur(h,Vector3(0.21,-0.56,0.12),0.039,rng.randf()<0.49)
    var j := pt(0.67,0.52,0.08,0.104)
    var k := pt(0.94,0.17,0.18,0.059)
    path([child(c,0.123),j,k,pt(1.19,0.14,0.25,0.03),pt(1.28,-0.15,0.29,0.002)],
            Vector3(0.18,0.79,rng.randf_range(0.66,1.1)))
    if rng.randf()<0.64: spur(j,Vector3(0.48,0.27,0.06),0.044,true)
    if rng.randf()<0.64: spur(k,Vector3(-0.035,-0.41,0.21),0.031)
    if rng.randf()<0.52: spur(b,Vector3(-0.53,-0.58,0.01),0.081,true)
    if rng.randf()<0.67: spur(e,Vector3(0.66,-0.42,0.39),0.054,true)
    spur(f,Vector3(-0.23,-0.51,-0.09),0.035)

# An oblique fragment with a missing wall. A second old vent is often
# cut right across. The shard has a broad silhouette, even in profile.
func flute() -> void:
    var slope := rng.randf_range(0.0,0.39)
    var a := pt(0.84,0.5+slope,0.33,0.42)
    var b := pt(0.54,0.23+slope*0.68,0.02,0.346)
    var c := pt(0.093,0.21,-0.105,0.29)
    var d := pt(-0.22,-0.19,-0.047,0.302)
    var e := pt(-0.81,-0.21-slope*0.7,0.02,0.249)
    var f := pt(-1.17,-0.51-slope,0.08,0.21)
    var body := path([a,b,c,d,e,f],Vector3(0.18,1.20,rng.randf_range(1.14,1.66)),true)
    body.azimuth = flip*rng.randf_range(-0.42,0.29)
    badge("fulgurite_split","Split",d)
    var g := pt(-0.44,0.56,-0.154,0.144)
    var h := pt(-0.84,0.47,-0.092,0.108)
    var i := pt(-1.19,0.68,-0.112,0.036)
    if rng.randf()<0.64:
        path([child(c,0.189),g,h,i,pt(-1.36,0.69,-0.10,0.003)],Vector3(0.26,0.92,0.8))
        spur(h,Vector3(-0.24,0.39,-0.12),0.046)
    else:
        path([child(c,0.192),g,child(h,0.165)],Vector3(0.23,1.3,1.07))
    var j := pt(0.24,-0.42,0.16,0.115)
    path([child(d,0.15),j,pt(0.31,-0.79,0.21,0.069),pt(0.62,-0.91,0.27,0.006)],
            Vector3(0.24,0.8,0.72))
    if rng.randf()<0.74: spur(e,Vector3(-0.08,-0.47,-0.28),0.081,true)
    if rng.randf()<0.57: spur(b,Vector3(0.46,-0.57,-0.34),0.075)

# The leader divides at B, travels two discontinuous paths through
# cold sand and fuses back into the same outgoing channel at F.
func return_stroke() -> void:
    var span := rng.randf_range(0.82,1.17)
    var a := pt(-0.32,1.04,0.28,0.293)
    var b := pt(-0.085,0.64,0.0,0.212)
    var c := pt(0.61*span,0.49,-0.07,0.167)
    var d := pt(0.65*span,0.012,-0.11,0.148)
    var e := pt(0.39*span,-0.34,-0.073,0.133)
    var f := pt(0.072,-0.52,0.027,0.19)
    var g := pt(0.34,-0.88,0.20,0.112)
    var h := pt(0.17,-1.24,0.29,0.053)
    path([a,b,c,d,e,f,g,h,pt(0.28,-1.44,0.27,0.002)],
            Vector3(0.14,0.88,1.13),true)
    var left := pt(-0.64*span,0.42,-0.085,0.159)
    var elbow := pt(-0.80*span,-0.08,0.11,0.137)
    var heel := pt(-0.39*span,-0.24,0.199,0.144)
    path([child(b,0.18),left,elbow,heel,child(f,0.149)],Vector3(0.093,0.935,1.21))
    badge("fulgurite_return","Return",f)
    spur(left,Vector3(-0.46,0.39,0.26),0.063,rng.randf()<0.42)
    spur(elbow,Vector3(-0.39,-0.57,-0.11),0.061,rng.randf()<0.44)
    spur(heel,Vector3(-0.21,-0.72,0.17),0.076,true)
    if rng.randf()<0.73: spur(c,Vector3(0.59,0.21,0.17),0.068)
    var bar := pt(1.01,-0.26,-0.036,0.064)
    path([child(d,0.093),bar,pt(1.00,-0.64,0.015,0.038),pt(1.25,-0.82,0.11,0.002)],
            Vector3(0.21,0.85,0.84))
    spur(g,Vector3(0.56,-0.34,-0.03),0.048,true)

# Quenched halfway through a shock. The fragments retain their positions
# and share a common oblique fracture direction across the gaps.
func stillfall() -> void:
    var a := pt(-0.64,0.86,0.33,0.36,0.054)
    var b := pt(-0.43,0.67,-0.01,0.296,0.039)
    var c := pt(-0.074,0.60,0.033,0.258,0.024)
    var d := pt(0.18,0.47,0.035,0.23,0.028)
    var e := pt(0.29,0.23,0.06,0.226,0.054)
    var f := pt(0.07,-0.085,0.031,0.172,0.03)
    var g := pt(0.18,-0.35,0.031,0.154,0.025)
    var h := pt(0.56,-0.52,0.01,0.133,0.05)
    var j := pt(0.61,-0.84,-0.06,0.068,0.05)
    path([a,b,c],Vector3(0.51,1.21,0.87),true)
    path([d,e,f],Vector3(-0.26,1.3,1.21),true)
    path([g,h,j,pt(0.91,-1.04,-0.04,0.043),pt(1.04,-1.25,-0.06,0.003)],Vector3(-0.22,0.94,1.16),true)
    badge("fulgurite_still","Stillfall",d)
    break_sites = [c.lerp(d,0.48),f.lerp(g,0.57)]
    var k := pt(-0.81,0.16,0.11,0.12)
    path([child(b,0.17),k,pt(-0.76,-0.17,0.14,0.065),pt(-1.12,-0.36,0.19,0.009)],
            Vector3(0.26,0.87,0.91))
    spur(k,Vector3(-0.44,-0.19,-0.15),0.062)
    var v := pt(0.76,0.14,-0.08,0.115)
    path([child(e,0.148),v,pt(0.96,0.38,0.11,0.073),pt(1.26,0.33,0.18,0.005)],
            Vector3(0.15,0.86,0.94))
    spur(v,Vector3(0.36,-0.36,0.04),0.045)
    spur(g,Vector3(-0.64,-0.61,0.14),0.082,true)
    if rng.randf()<0.61: spur(j,Vector3(-0.17,-0.44,0.14),0.044)
