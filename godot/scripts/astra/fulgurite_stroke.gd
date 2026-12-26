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
var break_sites := PackedVector4Array()
var break_axes := PackedVector3Array()
var band := Vector4.ZERO
var alloy := Vector3.ZERO
var echo := false
const BODIES := [Vector3(2.94,0.46,0.81),Vector3(0.309,1.08,3.98),
        Vector3(1.13,0.72,3.36),Vector3(2.06,0.92,0.49),Vector3(1.34,2.26,0.73)]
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
            sand = Vector3(0.55,0.37,0.225)
            glow = Color("527f7c")
        1:
            sand = Vector3(0.39,0.368,0.34)
            glow = Color("945931")
        2:
            sand = Vector3(0.46,0.29,0.168)
            glow = Color("88994c")
        3:
            sand = Vector3(0.47,0.294,0.16)
            glow = Color("406ba7")
        4:
            sand = Vector3(0.524,0.428,0.322)
            glow = Color("73518f")
    dye = BODIES[hue]
    dye *= Vector3(rng.randf_range(0.88,1.16),rng.randf_range(0.87,1.16),rng.randf_range(0.9,1.11))
    sand *= rng.randf_range(0.69,1.16)
    polish = 0.21+0.79*pow(rng.randf(),0.55)
    match form:
        Form.FLUTE: flute()
        Form.FORK: vents()
        Form.TRACE: trace()
        Form.RETURN: return_stroke()
        Form.STILL: stillfall()
        _: root()
    if form==Form.FORK or form==Form.TRACE:
        rock = rng.randi_range(0,2)
    var t := bolts[0].knots[0]
    badge(["sea","amber","olive","frost","dusk"][hue],
            ["Sea glass","Honey","Olive","Frost","Dusk"][hue],t)
    strata(sd)
    rng.seed = sd ^ 0x2167f78
    echo = rng.randf()<(0.43 if form==Form.STILL else 0.177)
    if echo:
        badge("fulgurite_echo","Afterbolt",bolts[0].knots[1])

func strata(sd: int) -> void:
    rng.seed = sd ^ 0x37913ab
    if rng.randf()>=0.26: return
    var a := bolts[0].knots[0]
    var path_id := 2 if form==Form.STILL else 1 if form==Form.FORK or form==Form.RETURN else 0
    var points := bolts[path_id].knots
    var b := points[roundi((points.size()-1)*0.67)]
    if form==Form.FORK: b = points[0]
    if form==Form.RETURN: b = points[2]
    var gradient := Vector3(b.x-a.x,b.y-a.y,0.12*(b.z-a.z)).normalized()
    if form==Form.RETURN: gradient = -Vector3.RIGHT*flip
    if form==Form.FORK: gradient = Vector3(-flip,0.27,0.006).normalized()
    var layer := a.lerp(b,rng.randf_range(0.42,0.71))
    var v := gradient.rotated(Vector3.BACK,rng.randf_range(-0.31,0.31))
    band = Vector4(v.x,v.y,v.z,-v.dot(Vector3(layer.x,layer.y,layer.z)))
    var other: int = [1,3,0,1,0][hue] if rng.randf()<0.58 else [4,0,1,4,1][hue]
    alloy = BODIES[other]
    badge("fulgurite_strata","Two sands",b)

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
    var sweep := rng.randf_range(-0.15,0.12)
    var a := pt(-0.53+sweep,0.97,0.29,0.314)
    var b := pt(-0.24+sweep,0.59,0.015,0.251)
    var c := pt(0.27,0.40,-0.05,0.181)
    var d := pt(-0.041,-0.054,0.06,0.159)
    var e := pt(0.52,-0.31,-0.026,0.123)
    var f := pt(0.47,-0.76,-0.115,0.068)
    var tip := pt(0.79,-1.03,0.035,0.035)
    path([a,b,c,d,e,f,tip,pt(0.88,-1.34,0.03,0.002)],
            Vector3(rng.randf_range(0.118,0.191),0.925,rng.randf_range(0.84,1.22)),true)
    badge("fulgurite_root","Storm root",d)
    # A staggered front of descending leaders. Only one secondary
    # discharge ever competes with the primary for apparent thickness.
    var high := rng.randf()<0.58
    var g := pt(-0.69,0.22,-0.098,0.131) if high else pt(-0.48,-0.18,-0.009,0.101)
    var h := pt(-0.54,-0.19,0.052,0.095) if high else pt(-0.76,-0.46,0.16,0.079)
    var i := pt(-0.86,-0.49,0.17,0.064) if high else pt(-0.67,-0.87,0.102,0.036)
    var m := pt(-0.82,-0.89,0.16,0.038) if high else pt(-0.89,-1.02,0.114,0.023)
    path([child(b if high else d,0.165 if high else 0.126),g,h,i,m,pt(-1.082,-1.13,0.064,0.002)],
            Vector3(0.074,0.83,rng.randf_range(0.6,1.03)))
    spur(g,Vector3(-0.52,-0.45,-0.2),0.065,rng.randf()<0.81)
    spur(i,Vector3(0.21,-0.62,0.12),0.035,rng.randf()<0.59)
    if high: spur(d,Vector3(-0.28,-1.05,0.332),0.085,true)
    else: spur(b,Vector3(-0.66,-0.24,-0.16),0.064,true)
    if rng.randf()<0.49:
        var j := pt(0.69,0.32,0.026,0.079)
        var k := pt(0.84,-0.04,0.17,0.057)
        path([child(c,0.101),j,k,pt(1.09,-0.21,0.22,0.03),pt(1.16,-0.56,0.33,0.002)],
                Vector3(0.124,0.81,rng.randf_range(0.59,0.97)))
        spur(j,Vector3(0.53,-0.11,0.17),0.044,true)
        spur(k,Vector3(-0.057,-0.41,0.08),0.032)
    else:
        spur(c,Vector3(0.84,-0.43,0.085),0.086,true)
    spur(e,Vector3(0.56,-0.63,0.18),0.054,true)
    spur(f,Vector3(-0.24,-0.56,-0.09),0.034)
    if rng.randf()<0.66: spur(h,Vector3(0.014,-0.72,-0.32),0.034)

# An oblique fragment with a missing wall. A second old vent is often
# cut right across. The shard has a broad silhouette, even in profile.
func flute() -> void:
    var slope := rng.randf_range(-0.15,0.49)
    var a := pt(0.84,0.5+slope,0.33,0.42)
    var b := pt(0.54,0.23+slope*0.68,0.02,0.346)
    var c := pt(0.093,0.21,-0.105,0.29)
    var d := pt(-0.22,-0.19,-0.047,0.302)
    var e := pt(-0.81,-0.21-slope*0.7,0.02,0.249)
    var f := pt(-1.17,-0.51-slope,0.08,0.21)
    var body := path([a,b,c,d,e,f],Vector3(rng.randf_range(0.12,0.244),1.20,rng.randf_range(1.07,1.71)),true)
    body.azimuth = flip*rng.randf_range(-0.42,0.29)
    badge("fulgurite_split","Split",d)
    var g := pt(-0.41,0.48,-0.074,0.114)
    var h := pt(-0.81,0.44,-0.106,0.094)
    var i := pt(-1.19,0.59,-0.112,0.036)
    if rng.randf()<0.64:
        path([child(c,0.189),g,h,i,pt(-1.36,0.69,-0.10,0.003)],Vector3(0.26,0.92,0.8))
        spur(h,Vector3(-0.24,0.39,-0.12),0.046)
    else:
        path([child(c,0.192),g,child(h,0.165)],Vector3(0.23,1.3,1.07))
    var j := pt(-0.09,-0.57,0.023,0.091)
    path([child(d,0.11),j,pt(-0.45,-0.83,0.16,0.063),pt(-0.54,-1.07,0.23,0.006)],
            Vector3(0.24,0.8,0.72))
    if rng.randf()<0.74: spur(e,Vector3(-0.08,-0.47,-0.28),0.081,true)
    if rng.randf()<0.57: spur(b,Vector3(0.46,-0.57,-0.34),0.075)

# Two unequal vents converge in a blasted patch of sandstone.
func vents() -> void:
    var height := rng.randf_range(1.38,1.72)
    var a := pt(0.52,height,0.25,0.331)
    var b := pt(0.48,height*0.76,-0.109,0.247)
    var c := pt(0.11,height*0.55,-0.19,0.194)
    var d := pt(0.29,0.46,-0.068,0.166)
    var e := pt(0.034,0.22,0.057,0.149)
    path([a,b,c,d,e,pt(0.065,-0.18,0.12,0.22,0.024)],
            Vector3(0.18,0.931,1.21),true)
    var arm := rng.randf_range(0.41,0.82)*height
    var g := pt(-0.81,arm,0.36,0.217)
    var h := pt(-0.53,arm*0.78,0.024,0.177)
    var j := pt(-0.65,arm*0.41,-0.019,0.137)
    var k := pt(-0.29,0.20,0.06,0.155)
    path([g,h,j,k,pt(-0.24,-0.14,0.20,0.163,0.047)],
            Vector3(0.27,0.92,rng.randf_range(0.55,0.94)),true)
    badge("fulgurite_vents","Twin vents",g)
    var y := pt(0.633,0.43,0.04,0.103)
    var z := pt(0.81,0.68,0.16,0.064)
    path([child(d,0.122),y,z,pt(1.075,0.82,0.11,0.004)],Vector3(0.16,0.89,0.98))
    spur(y,Vector3(0.45,-0.17,-0.11),0.057,rng.randf()<0.5)
    if rng.randf()<0.58: spur(h,Vector3(0.43,0.23,0.036),0.064)
    if rng.randf()<0.51: spur(b,Vector3(0.57,0.13,-0.14),0.075,true)
    else: spur(c,Vector3(-0.39,0.61,-0.18),0.082,true)
    spur(j,Vector3(-0.38,0.18,-0.12),0.08)
    # A thin, partially buried fork in front of the vents.
    path([child(e,0.107),pt(0.20,0.068,0.34,0.096,0.023),
            pt(0.59,0.074,0.39,0.06,0.026),pt(0.68,-0.112,0.51,0.003,0.026)],
            Vector3(0.11,0.79,1.17))

func on_face(x: float, y: float, radius: float, jitter := 0.045) -> Vector4:
    var p := pt(x,y,0.0,radius,jitter)
    p.z = p.w*0.79
    return p

func streamer(a: Vector4, dx: float, dy: float, r: float, fork := false) -> void:
    var span := Vector2(dx,dy)
    var cross_dir := span.orthogonal()
    var nodes := PackedVector4Array([child(a,r)])
    var count := rng.randi_range(4,6)
    for i in range(1,count+1):
        var t := float(i)/count
        var v := span*t+cross_dir*rng.randf_range(-0.13,0.13)
        var width := r*(1.0-t)+0.002
        nodes.append(Vector4(a.x+v.x*flip,a.y+v.y,width*0.73,width))
    path(nodes,Vector3(0.095,0.92,1.31) if r>0.042 else Vector3.ZERO)
    if fork:
        var v := span.rotated(rng.randf_range(0.61,1.27))*0.54
        streamer(nodes[2],v.x,v.y,r*0.43)

# On the tilted plate, XY is the broken face. The height field used by
# the rock is applied to the entire network before the slab is turned.
func trace() -> void:
    var shift := rng.randf_range(-0.11,0.08)
    var a := pt(-0.56,0.51,0.33,0.233,0.065)
    var b := on_face(-0.41,0.29,0.177)
    var c := on_face(0.04+shift,0.19,0.137)
    var d := on_face(-0.074+shift,-0.084,0.115)
    var e := on_face(0.46,-0.24,0.089)
    var f := on_face(0.33,-0.56,0.057)
    path([a,b,c,d,e,f,on_face(0.627,-0.69,0.035),on_face(0.75,-0.91,0.004)],
            Vector3(0.131,0.97,1.29),true)
    var left := on_face(-0.41,-0.029,0.095)
    var left_2 := on_face(-0.71,-0.17,0.064)
    var left_3 := on_face(-0.62,-0.54,0.048)
    path([child(b,0.12),left,left_2,left_3,on_face(-0.84,-0.73,0.004)],
            Vector3(0.064,0.94,1.13))
    var right := on_face(0.37,0.479,0.089)
    var right_2 := on_face(0.69,0.282,0.067)
    path([child(c,0.098),right,right_2,on_face(0.987,0.37,0.039),on_face(1.21,0.29,0.003)],
            Vector3(0.062,0.948,1.28))
    streamer(right,0.33,0.27,0.051,true)
    streamer(right_2,0.49,-0.31,0.048,true)
    streamer(left_2,-0.42,-0.18,0.042,true)
    streamer(left_3,0.28,-0.37,0.039)
    streamer(f,-0.28,-0.42,0.041,true)
    streamer(e,0.53,-0.35,0.057,true)
    streamer(e,0.63,0.16,0.049,true)
    streamer(b,-0.64,-0.23,0.061,true)
    streamer(b,-0.57,0.14,0.039)
    streamer(c,-0.044,0.61,0.053,true)
    streamer(d,-0.16,-0.81,0.074,true)
    streamer(d,-0.43,-0.35,0.044)
    if rng.randf()<0.71: streamer(c,0.57,-0.213,0.043,true)
    badge("fulgurite_scar","Strike scar",d)

# The leader divides at B, travels two discontinuous paths through
# cold sand and fuses back into the same outgoing channel at F.
func return_stroke() -> void:
    var span := rng.randf_range(0.74,1.13)
    var a := pt(-0.49,1.04,0.28,0.273)
    var b := pt(-0.085,0.64,0.0,0.212)
    var c := pt(0.69*span,0.54,-0.07,0.153)
    var d := pt(0.54*span,0.076,-0.179,0.159)
    var e := pt(0.83*span,-0.22,-0.084,0.129)
    var f := pt(0.093,-0.49,0.058,0.18)
    var g := pt(0.34,-0.88,0.20,0.112)
    var h := pt(0.17,-1.24,0.29,0.053)
    path([a,b,c,d,e,f,g,h,pt(0.28,-1.44,0.27,0.002)],
            Vector3(0.14,0.88,1.13),true)
    var left := pt(-0.64*span,0.27,-0.016,0.135)
    var elbow := pt(-0.49*span,-0.12,0.144,0.113)
    var heel := pt(-0.61*span,-0.42,0.216,0.117)
    path([child(b,0.18),left,elbow,heel,child(f,0.149)],Vector3(0.093,0.935,1.21))
    badge("fulgurite_return","Return",f)
    if rng.randf()<0.57: spur(left,Vector3(-0.46,0.204,0.26),0.063,rng.randf()<0.42)
    spur(elbow,Vector3(-0.62,-0.35,-0.11),0.065,rng.randf()<0.66)
    spur(heel,Vector3(-0.21,-0.72,0.17),0.076,true)
    if rng.randf()<0.73: spur(c,Vector3(0.59,0.21,0.17),0.068)
    var bar := pt(1.046,0.089,-0.036,0.064)
    path([child(d,0.093),bar,pt(1.12,-0.27,0.039,0.038),pt(1.25,-0.45,0.16,0.002)],
            Vector3(0.21,0.85,0.84))
    spur(g,Vector3(0.56,-0.34,-0.03),0.048,true)

# Quenched halfway through a shock. The fragments retain their positions
# and share a common oblique fracture direction across the gaps.
func stillfall() -> void:
    var a := pt(-0.81,0.96,0.33,0.384,0.054)
    var b := pt(-0.57,0.69,-0.01,0.293,0.039)
    var c := pt(-0.18,0.53,0.033,0.236,0.024)
    var d := pt(0.185,0.41,0.035,0.224,0.028)
    var e := pt(0.46,0.19,0.06,0.215,0.054)
    var f := pt(0.07,-0.106,0.031,0.168,0.03)
    var g := pt(0.09,-0.48,0.05,0.16,0.02)
    var h := pt(0.53,-0.642,0.01,0.127,0.05)
    var j := pt(0.57,-0.968,-0.06,0.078,0.05)
    path([a,b,c],Vector3(0.42,1.21,1.27),true)
    path([d,e,f],Vector3(-0.26,1.3,1.21),true)
    path([g,h,j,pt(0.87,-1.16,-0.04,0.037),pt(1.04,-1.42,-0.06,0.003)],Vector3(-0.22,0.94,1.16),true)
    badge("fulgurite_still","Stillfall",d)
    break_sites = PackedVector4Array([c.lerp(d,0.48),f.lerp(g,0.57)])
    break_axes = PackedVector3Array([Vector3(d.x-c.x,d.y-c.y,d.z-c.z).normalized(),
            Vector3(g.x-f.x,g.y-f.y,g.z-f.z).normalized()])
    var k := pt(-0.97,0.34,0.11,0.12)
    path([child(b,0.17),k,pt(-0.90,-0.083,0.14,0.082),pt(-1.21,-0.36,0.19,0.009)],
            Vector3(0.26,0.87,0.91))
    spur(k,Vector3(-0.44,-0.19,-0.15),0.062)
    var v := pt(0.853,0.16,-0.08,0.115)
    path([child(e,0.148),v,pt(1.05,0.46,0.11,0.073),pt(1.33,0.39,0.18,0.005)],
            Vector3(0.15,0.86,0.94))
    spur(v,Vector3(0.36,-0.36,0.04),0.045)
    var foot := pt(-0.34,-0.77,-0.095,0.096)
    path([child(g,0.112),foot,pt(-0.36,-1.05,0.008,0.052),pt(-0.61,-1.29,0.17,0.005)],
            Vector3(0.025,0.88,1.047))
    spur(foot,Vector3(-0.53,-0.19,0.07),0.058,true)
    if rng.randf()<0.61: spur(j,Vector3(-0.17,-0.44,0.14),0.044)
