## Skeleton in specimen space. Each sample stores the position and
## the outside radius. The path is directed from the mouth to the tip.
extends RefCounted

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")

class Bolt:
    var knots: PackedVector4Array
    var cleft: Vector3
    var mouth: bool
    var azimuth: float
    var flange: float
    var size: float
    var seed_v: int
    var ribs: int
    var fan_limb := false

var rng := RandomNumberGenerator.new()
var bolts: Array[Bolt] = []
var voids: Array[PackedVector4Array] = []
var badges := {}
var pins := {}
var dye := Vector3(3.6,0.46,0.72)
var sand := Vector3(0.52,0.34,0.19)
var glow := Color("548384")
enum Form { ROOT, FLUTE, FORK, TRACE, RETURN, STILL, PEAL, BALL, NEGATIVE, FAN }
var form: Form
var phase: float
var polish: float
var rock := -1
var share: Dictionary
var damage := 0
var hue: int
const PALETTE := ["sea","amber","olive","frost","dusk"]
const COLOUR := ["Sea glass","Honey","Olive","Frost","Dusk"]
const SIGNATURE := {
    Form.TRACE: ["fulgurite_scar","Strike scar"],
    Form.PEAL: ["fulgurite_peal","Peal"],
    Form.BALL: ["fulgurite_ball","Ball lightning"],
    Form.STILL: ["stillfall","Stillfall"],
    Form.NEGATIVE: ["fulgurite_negative","Negative"],
    Form.FAN: [Atypical.KEY,Atypical.LABEL],
}
var break_sites := PackedVector4Array()
var break_axes := PackedVector3Array()
var band := Vector4.ZERO
var alloy := Vector3.ZERO
var echo := false
var film := 0.0
const BODIES := [Vector3(2.94,0.46,0.81),Vector3(0.309,1.08,3.98),
        Vector3(1.13,0.72,3.36),Vector3(2.06,0.92,0.49),Vector3(1.34,2.26,0.73)]
var flip: float

func _init(sd: int, recipe_only := false, integrity := 100) -> void:
    rng.seed = sd ^ 0x7d06231
    phase = rng.randf_range(0.0,12.0)
    flip = -1.0 if rng.randf()<0.5 else 1.0
    var dice := rng.randf()
    form = Form.ROOT if dice<0.24 or dice>=0.90 else Form.FLUTE if dice<0.43 \
            else Form.FORK if dice<0.68 else Form.TRACE if dice<0.765 else Form.RETURN
    form = Atypical.choose(dice,0.90,0.085,[Form.FAN],form) as Form
    if dice>=0.935 and dice<0.951: form = Form.STILL
    # Keep subsets of the old intervals. Do not advance the stream
    # responsible for the glass or the shapes of the pressure fronts.
    var rare := RandomNumberGenerator.new()
    rare.seed = sd ^ 0x5ca4b
    var draw := rare.randf()
    if draw>=0.015 and draw<0.030: form = Form.PEAL
    elif draw>=0.043 and draw<0.060: form = Form.BALL
    elif draw>=0.060 and draw<0.077: form = Form.NEGATIVE
    var tone := rng.randf()
    hue = 0 if tone<0.29 else 1 if tone<0.52 else 2 if tone<0.70 else 3 if tone<0.89 else 4
    if SIGNATURE.has(form):
        var chip: Array = SIGNATURE[form]
        badges[chip[0]] = chip[1]
    if hue!=0 and hue!=2: badges[PALETTE[hue]] = COLOUR[hue]
    rare.seed = sd ^ 0x37913ab
    if rare.randf()<0.26: badges["zoned"] = "Zoned"
    if form==Form.FORK or form==Form.TRACE:
        var open := Vector3(0.34,0.49,0.68) if form==Form.FORK else Vector3(0.56,0.61,0.67)
        share = RockShare.roll(sd ^ 0x516cb,open)
        rare.seed = sd ^ 0xb119a
        if rare.randf()<0.048: badges["bubbles"] = "Bubbles"
    else:
        share = {"kind":"none","open":0.0}
    # A lingering discharge is most likely in arrested debris or above
    # pockets of suspended air. The two can also occur independently.
    rare.seed = sd ^ 0x2167f78
    echo = rare.randf()<(0.32 if form==Form.STILL or badges.has("bubbles") else 0.006)
    if echo: badges["fulgurite_echo"] = "Afterbolt"
    rare.seed = sd ^ 0x7f491ad
    if not echo and form!=Form.PEAL and rare.randf()<0.16:
        var full := rare.randf()<0.032
        film = rare.randf_range(0.10,0.27) if rare.randf()<0.79 else rare.randf_range(0.34,0.79)
        if full: film = 1.0
        var rainbow := Rainbow.new()
        rainbow.area = film
        badges["irid"] = rainbow.label()
    rare.seed = sd ^ 0x187fa
    if form!=Form.PEAL and form!=Form.STILL and badges.size()<5 and rare.randf()<0.11:
        badges["druzy"] = "Druzy"
    if recipe_only: return
    damage = 0 if integrity>=88 else 1 if integrity>=70 else 2 if integrity>=50 else 3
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
        Form.PEAL: peal()
        Form.BALL: ball()
        Form.NEGATIVE: negative()
        Form.FAN: fan()
        _: root()
    deform(sd)
    if form==Form.FORK or form==Form.TRACE:
        rock = rng.randi_range(0,2)
    if form!=Form.PEAL: tips(sd)
    if badges.has(PALETTE[hue]): aim(PALETTE[hue],bolts[0].knots[0])
    if badges.has("zoned"): strata(sd)
    # A fused slab fractures into its hollow channels, losing walls
    # rather than changing the length used to size the whole specimen.
    if damage>=2 and form!=Form.NEGATIVE:
        sever()
        if badges.has(PALETTE[hue]): aim(PALETTE[hue],bolts[0].knots[0])
    if form==Form.ROOT or form==Form.FLUTE or form==Form.RETURN:
        rng.seed = sd ^ 0x571839
        if rng.randf()<0.32:
            bolts[0].flange = rng.randf_range(0.78,1.14)*(-1.0 if rng.randf()<0.5 else 1.0)
    if echo: aim("fulgurite_echo",bolts[0].knots[1])
    if film>0.0:
        var k := bolts[0].knots
        var idx := 2 if k.size()>4 else 1
        aim("irid",k[idx].lerp(k[idx-1],0.44))

# Apply the same strain to all controls, including shared joints.
# Keep the stone's up direction obvious on a bed. On the fallen pieces
# the whole discharge can be sheared, tipped or stretched by the seed.
func warp(p: Vector3, lean: float, spin: float, length_v: float, wave: Vector2) -> Vector3:
    var height := p.y*length_v
    var u := Vector2(p.x+height*lean,height)
    if form==Form.TRACE:
        u = Vector2(u.x/1.23,u.y).rotated(spin)
        u.x *= 1.23
        return Vector3(u.x,u.y,p.z)
    if form==Form.FORK:
        p.z += 0.13*sin(3.0*p.x+wave.x)*smoothstep(0.0,0.5,p.y)
    else:
        u = u.rotated(spin)
        p.z += wave.y*sin(2.6*p.x+1.37*p.y+wave.x)
        if form==Form.NEGATIVE: p.z += dish(u)
    return Vector3(u.x,u.y,p.z)

func deform(sd: int) -> void:
    var g := RandomNumberGenerator.new()
    g.seed = sd ^ 0x1564991
    var spin := g.randf_range(-0.33,0.41)*flip
    var lean := g.randf_range(-0.21,0.14)*flip
    var length_v := g.randf_range(0.86,1.21)
    var wave := Vector2(g.randf()*TAU,g.randf_range(0.028,0.152))
    if form==Form.TRACE:
        length_v = g.randf_range(0.84,1.0)
        lean *= 0.22
        spin = g.randf_range(-0.66,1.21)*flip
    if form==Form.FORK:
        length_v = g.randf_range(0.91,1.14)
        lean *= 0.73
    if form==Form.FLUTE: spin -= 0.24*flip
    if form==Form.FAN:
        spin += 0.79*flip
        length_v = g.randf_range(0.99,1.18)
        lean *= 0.46
    if form==Form.PEAL:
        spin = (0.58+0.78*spin)*flip
        lean *= 0.54
        length_v = g.randf_range(0.94,1.14)
    if form==Form.BALL:
        spin = g.randf_range(0.19,0.73)*flip
        lean *= 0.28
        length_v = g.randf_range(0.89,1.06)
        wave.y *= 0.47
    if form==Form.NEGATIVE:
        wave.y *= 0.26
        length_v = g.randf_range(0.92,1.17)
        spin *= 1.59
        for line in voids:
            for i in line.size():
                var v := line[i]
                var loc := warp(Vector3(v.x,v.y,v.z),lean,spin,length_v,wave)
                line[i] = Vector4(loc.x,loc.y,loc.z,v.w)
    if form==Form.STILL:
        length_v = g.randf_range(0.93,1.21)
        spin *= 1.37
    var strength := g.randf_range(0.88,1.12)
    var expansion := g.randf_range(-0.14,0.12)
    for bolt in bolts:
        bolt.size = 0.0
        for i in bolt.knots.size():
            var point := bolt.knots[i]
            var p := warp(Vector3(point.x,point.y,point.z),lean,spin,length_v,wave)
            var gain := strength+expansion*cos(2.91*p.x-1.67*p.y+wave.x)
            var r := point.w*clampf(gain,0.79,1.15)
            bolt.knots[i] = Vector4(p.x,p.y,p.z,r)
            bolt.size = maxf(bolt.size,r)
    for key: String in pins:
        pins[key][0][0] = warp(pins[key][0][0],lean,spin,length_v,wave)
    for i in break_sites.size():
        var a := bolts[i].knots[-1]
        var b := bolts[i+1].knots[0]
        break_sites[i] = a.lerp(b,0.5)
        break_axes[i] = Vector3(b.x-a.x,b.y-a.y,b.z-a.z).normalized()

func strata(sd: int) -> void:
    rng.seed = sd ^ 0x37913ab
    rng.randf() # first draw already used by the recipe
    var a := bolts[0].knots[0]
    # The first sand includes the lip. Place the boundary between two
    # substantial limbs in the deformed specimen, not across the tips.
    var path_id := 2 if form==Form.STILL else 1 if form==Form.FORK else 0
    var points := bolts[path_id].knots
    var b := points[roundi((points.size()-1)*0.67)]
    match form:
        Form.FORK: b = points[0]
        Form.RETURN,Form.FLUTE: b = points[4]
        Form.STILL: b = points[1]
        Form.NEGATIVE: b = voids[0][-1]
    var gradient := Vector3(b.x-a.x,b.y-a.y,0.12*(b.z-a.z)).normalized()
    if form==Form.FORK: gradient = Vector3(-flip,0.27,0.006).normalized()
    var layer := a.lerp(b,rng.randf_range(0.53 if form==Form.FLUTE else 0.42,0.71))
    var v := gradient.rotated(Vector3.BACK,rng.randf_range(-0.31,0.31))
    band = Vector4(v.x,v.y,v.z,-v.dot(Vector3(layer.x,layer.y,layer.z)))
    var other: int = [1,3,0,1,0][hue] if rng.randf()<0.58 else [4,0,1,4,1][hue]
    alloy = BODIES[other]
    aim("zoned",points[2] if form==Form.FORK else b)

func aim(id: String, p: Vector4) -> void:
    pins[id] = [[Vector3(p.x,p.y,p.z+p.w),Vector3.BACK]]

# Break only free spans. A buried root, a joint shared by two vessels
# or a piece already facing a Stillfall gap must remain where it was.
func sever() -> void:
    var supported := {}
    for b in bolts:
        var a := b.knots[0]
        supported[Vector3(a.x,a.y,a.z)] = true
    for j in bolts.size():
        var b := bolts[j]
        var k := b.knots
        if damage==3 and b.mouth and (j==0 or form==Form.FORK):
            k[0] = k[0].lerp(k[1],0.63 if j==0 else 0.78)
            k[0].w *= 0.88
            b.cleft.x = 0.025
            b.cleft.z = maxf(1.33,b.cleft.z)
        if (form==Form.STILL and j<2) or (form==Form.FORK and j<2): continue
        if form==Form.BALL and b.ribs and j>0: continue
        if form==Form.RETURN and j==1: continue
        if damage==2 and (j==0 or b.seed_v%3!=0): continue
        if damage==3 and j>0 and b.seed_v%4==0: continue
        if k.size()<3 or supported.has(Vector3(k[-1].x,k[-1].y,k[-1].z)): continue
        if damage==3:
            while k.size()>3 and k[-1].w<0.08:
                if supported.has(Vector3(k[-2].x,k[-2].y,k[-2].z)): break
                k.resize(k.size()-1)
        k[-1] = k[-1].lerp(k[-2],0.62 if damage==3 else 0.52)
        if b.cleft.z>0.0: b.cleft.y = 1.27

# The very last, unbranched step can freeze blunt, fray into two
# hairlines or run out to its natural point. Never shorten a junction.
func tips(sd: int) -> void:
    var g := RandomNumberGenerator.new()
    g.seed = sd ^ 0x60b157
    var buds := 0
    for j in bolts.size():
        var bolt := bolts[j]
        var knots := bolt.knots
        if knots[-1].w>0.011 or knots.size()<3: continue
        var a := knots[-2]
        var b := knots[-1]
        var roll := g.randf()
        if roll<0.32:
            var end := a.lerp(b,g.randf_range(0.18,0.67))
            end.w = a.w*g.randf_range(0.62,1.04)
            knots[-1] = end
        elif roll<0.57 and a.w>=0.014 and form!=Form.TRACE and buds<4:
            var d := Vector3(b.x-a.x,b.y-a.y,b.z-a.z)
            if d.length()<0.078: continue
            var reach := d.rotated(Vector3.BACK,g.randf_range(0.43,1.03)*(-1 if g.randf()<0.5 else 1))
            reach *= g.randf_range(0.37,0.84)
            var mid := reach*0.52+d*g.randf_range(-0.15,0.11)
            var tip := Vector4(reach.x,reach.y,reach.z,0.0)+a
            path([child(a,a.w*0.58),Vector4(a.x+mid.x,a.y+mid.y,a.z+mid.z,a.w*0.29),child(tip,0.001)])
            buds += 1
        elif roll<0.81:
            knots[-1] = a.lerp(b,g.randf_range(0.74,0.93))
            knots[-1].w = g.randf_range(0.001,0.004)
            knots[-2].w *= g.randf_range(0.62,0.97)

# A discharge travelling along a wet seam opens into a folded fan.
# Ruptures leave several neighbouring troughs open right to their ends.
func fan() -> void:
    var mouth := pt(-0.066,1.294,0.409,0.362)
    var neck := pt(-0.053,0.915,0.014,0.304)
    var hinge := pt(-0.49,0.674,-0.113,0.238,0.04)
    var heel := pt(-0.274,0.322,-0.103,0.236,0.04)
    var lip := pt(0.016,0.429,0.038,0.207,0.03)
    var g := pt(0.161,0.589,0.037,0.174)
    var k := pt(0.398,0.658,-0.043,0.151)
    path([mouth,neck,hinge,heel,lip,g,k,pt(0.771,0.551,0.124,0.06)],
            Vector3(0.17,1.26,1.075),true)
    var roots := [hinge,heel,lip,g,k]
    if rng.randf()<0.72: roots.insert(2,heel)
    if rng.randf()<0.54: roots.insert(3,lip)
    var bend := rng.randf_range(-0.21,0.2)
    var fold := rng.randf_range(-0.51,0.53)
    var tip := rng.randi_range(2,roots.size()-2)
    for i in roots.size():
        var socket: Vector4 = roots[i]
        var u := (float(i)+rng.randf_range(-0.18,0.18))/(roots.size()-1)
        var angle := lerpf(-0.669,0.875,u)+bend
        var arc := Vector2(sin(angle),-cos(angle))
        var shoulder := Vector2(socket.x*flip,socket.y)
        var length_v := rng.randf_range(1.21,2.18)*(1.0-0.31*absf(2.0*u-1.0))
        var radius := rng.randf_range(0.15,0.221)
        var line := PackedVector4Array([child(socket,radius)])
        var torn := rng.randf()<0.56 or i==tip
        for j in range(1,6):
            var v := (j+rng.randf_range(-0.12,0.12))*0.2
            var lateral := (fold*v+0.07)*v+0.062*sin(phase+v*8.0)
            var p := shoulder+length_v*(arc*v+arc.orthogonal()*lateral)
            var z := lerpf(socket.z,0.66*sin(u*5.7+phase),v)+0.146*sin(3.1*v)
            var r := radius*(1.0-0.28*v)
            if j==5 and not torn: r = 0.006
            line.append(pt(p.x,p.y,z,r,0.06))
        var fold_v := path(line,Vector3(0.074,1.26 if torn else 0.85,rng.randf_range(1.11,1.47)))
        fold_v.fan_limb = true
        fold_v.flange = rng.randf_range(0.65,1.18)*(-1 if i%2 else 1)
        if i==tip: aim(Atypical.KEY,line[3])
        if i%2==0: spur(line[3],Vector3(arc.x*0.56+0.23,arc.y*0.56-0.12,-0.24),0.055,i==0)
    spur(hinge,Vector3(-0.72,-0.08,-0.11),0.092,true)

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
    var c := pt(0.25,0.405,-0.05,0.213)
    var d := pt(-0.127,-0.033,0.06,0.171)
    var e := pt(0.491,-0.274,-0.026,0.143)
    var drift := 0.235*sin(phase)+sweep
    var f := pt(0.149+drift*0.57,-0.757,-0.115,0.103)
    var tip := pt(0.554+drift,-1.05,0.035,0.058)
    path([a,b,c,d,e,f,tip,pt(0.361+drift*1.61,-1.53,0.03,0.002)],
            Vector3(rng.randf_range(0.118,0.191),0.925,rng.randf_range(0.91,1.26)),true)
    # The longest stepped leader runs past the rest. The second fan
    # departs from its shoulder or one full step farther downstream.
    var high := rng.randf()<0.58
    var dip := 0.189*cos(phase*0.71)
    var g := pt(-0.69,0.37,-0.103,0.126) if high else pt(-0.534,-0.319,-0.009,0.094)
    var h := pt(-0.58,0.056,0.028,0.088) if high else pt(-0.741,-0.195,0.16,0.075)
    var i := pt(-0.918,-0.087+dip,0.134,0.059) if high else pt(-1.012,-0.46+dip,0.102,0.046)
    var m := pt(-0.84,-0.39+dip,0.134,0.034) if high else pt(-0.933,-0.69+dip,0.114,0.028)
    var end := pt(-1.24,-0.58+dip,0.07,0.002) if high else pt(-1.29,-0.84+dip,0.072,0.002)
    path([child(b if high else d,0.16 if high else 0.121),g,h,i,m,end],
            Vector3(0.074,0.83,rng.randf_range(0.61,1.05)))
    spur(g,Vector3(-0.55,-0.27,-0.22) if high else Vector3(-0.077,-0.76,-0.25),0.051,rng.randf()<0.81)
    spur(i,Vector3(-0.39,-0.21,0.12),0.032,rng.randf()<0.59)
    if high: spur(d,Vector3(-0.47,-1.03,0.322),0.079,true)
    else: spur(b,Vector3(-0.66,-0.35,-0.16),0.051,true)
    if rng.randf()<0.49:
        var j := pt(0.66,0.28,0.026,0.081)
        var k := pt(0.84,-0.041,0.17,0.055)
        path([child(c,0.103),j,k,pt(1.13,-0.095,0.22,0.03),pt(1.23,-0.411,0.33,0.002)],
                Vector3(0.124,0.81,rng.randf_range(0.59,0.97)))
        spur(j,Vector3(0.53,0.02,0.17),0.044,true)
        spur(k,Vector3(-0.026,-0.33,0.08),0.032)
    else:
        spur(c,Vector3(0.75,-0.262,0.085),0.073,true)
    spur(e,Vector3(0.627,-0.58+dip,0.18),0.071,true)
    spur(f,Vector3(-0.287,-0.57,-0.09),0.047,true)
    if rng.randf()<0.66: spur(h,Vector3(-0.032,-0.77,-0.32),0.038)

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
            pt(0.59,0.074,0.39,0.06,0.026),pt(0.517,-0.127,0.317,0.003,0.026)],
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
    aim("fulgurite_scar",d)

# The leader divides at B, travels two discontinuous paths through
# cold sand and fuses back into the same outgoing channel at F.
func return_stroke() -> void:
    var span := rng.randf_range(0.83,1.19)
    var bend := sin(phase)*0.124
    var a := pt(-0.55,1.076,0.32,0.307)
    var b := pt(-0.158,0.66,0.045,0.216)
    var c := pt(0.524*span,0.531+bend,-0.124,0.203)
    var d := pt(0.08*span,0.103+bend*0.68,-0.304,0.181)
    var e := pt(0.768*span,-0.035+bend*0.5,-0.211,0.158)
    var f := pt(0.331+bend,-0.546,0.104,0.166)
    var g := pt(0.783,-0.711,0.217,0.119)
    var h := pt(0.433,-1.061,0.25,0.071)
    path([a,b,c,d,e,f,g,h,pt(0.71,-1.419,0.19,0.002)],Vector3(0.125,0.91,1.135),true)
    var left := pt(-0.728*span,0.404+bend,0.068,0.131)
    var elbow := pt(-0.829*span,0.146-bend,0.15,0.091)
    var heel := pt(-0.323*span,-0.278-bend*0.68,0.323,0.126)
    var toe := pt(-0.448,-0.719-bend*0.51,0.281,0.095)
    path([child(b,0.137),left,elbow,heel,toe,child(f,0.107)],Vector3(0.079,0.946,1.02))
    if rng.randf()<0.79: spur(left,Vector3(-0.664,-0.091,0.158),0.073,rng.randf()<0.68)
    spur(heel,Vector3(-0.87,-0.176,0.062),0.075,true)
    if rng.randf()<0.64: spur(toe,Vector3(-0.398,-0.588,-0.07),0.059,true)
    var bar := pt(0.898,0.632+bend*0.61,-0.021,0.079)
    path([child(c,0.107),bar,pt(1.08,0.33,0.119,0.038),pt(1.37,0.28,0.157,0.002)],
            Vector3(0.13,0.817,0.91))
    if rng.randf()<0.83: spur(e,Vector3(0.492,-0.358,0.105),0.071,true)
    spur(g,Vector3(0.51,-0.18,-0.019),0.056,true)
    if rng.randf()<0.72: spur(h,Vector3(-0.45,-0.42,0.14),0.039)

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
    aim("stillfall",d)
    break_sites.resize(2)
    break_axes.resize(2)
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

# The actual bends locate successive pressure fronts. A stem of
# exposed glass is visible between them, all the way down to the forks.
func peal() -> void:
    var lean := rng.randf_range(-0.14,0.16)
    var a := pt(-0.53,1.16,0.29,0.321)
    var b := pt(-0.42,0.82,-0.065,0.211,0.04)
    var c := pt(0.054+lean,0.65,-0.097,0.164,0.048)
    var d := pt(-0.176,0.256,0.049,0.145,0.035)
    var e := pt(0.153,0.085,0.083,0.151,0.035)
    var f := pt(-0.023-lean,-0.298,0.027,0.127,0.035)
    var g := pt(0.363,-0.485,-0.053,0.104,0.038)
    var h := pt(0.186,-0.97,0.097,0.069)
    var toe := pt(0.619,-1.23,0.065,0.038)
    path([a,b,c,d,e,f,g,h,toe,pt(0.54,-1.48,0.029,0.003)],
            Vector3(0.115,0.94,1.21),true)
    aim("fulgurite_peal",e)
    spur(b,Vector3(-0.77,-0.24,-0.12),0.091,true)
    spur(g,Vector3(0.81,-0.47,0.14),0.073,true)
    spur(h,Vector3(-0.65,-0.39,-0.091),0.059,true)
    if rng.randf()<0.63: spur(toe,Vector3(0.56,-0.19,-0.08),0.039)

# Ball lightning leaves only a rind. Leaders crawl around an empty
# volume, bifurcate, and occasionally strike another hot path sideways.
func ball() -> void:
    var entry := pt(-0.37,1.24,0.55,0.341,0.079)
    var north := pt(-0.08,0.989,0.149,0.228,0.043)
    var south := pt(0.145,-0.981,-0.03,0.128,0.057)
    var drop := pt(0.048,-1.27,0.078,0.074)
    var count := rng.randi_range(6,7)
    var around := TAU/count
    var turn := rng.randf_range(0.19,0.58)*flip
    var shear := rng.randf_range(0.34,0.61)*flip
    var storm: Array[PackedVector4Array] = []
    for i in count:
        var az := turn+around*i+rng.randf_range(-0.12,0.12)
        var width := 0.195 if i==0 else rng.randf_range(0.096,0.156)
        var nodes := PackedVector4Array([child(north,width)])
        var sign_p := -1.0 if rng.randf()<0.5 else 1.0
        for j in range(1,8):
            var u := (float(j)+rng.randf_range(-0.29,0.29))/8.0
            if rng.randf()<0.76: sign_p *= -1.0
            var phi := az+around*sign_p*rng.randf_range(0.056,0.265)+shear*sin(5.4*u+phase)
            var r := sin(PI*u)*rng.randf_range(0.921,1.099)
            var size := width*(1.0-0.45*u)
            nodes.append(pt(r*sin(phi),cos(PI*u),r*cos(phi),size,0.034))
        nodes.append(child(south,width*0.49))
        storm.append(nodes)
    var leader := storm[0].duplicate()
    leader.push_back(drop)
    leader.append(pt(0.541,-1.348,0.11,0.041))
    leader.append(pt(0.42,-1.653,0.139,0.003))
    leader.insert(0,entry)
    path(leader,Vector3(0.108,0.959,1.36),true).ribs = 38
    aim("fulgurite_ball",storm[0][4])
    for i in range(1,count):
        var limb := storm[i].duplicate()
        if i%2==0:
            limb.remove_at(0)
            limb[0] = child(storm[i-1][1],limb[0].w)
        if i%2==1 and i>1:
            limb.remove_at(limb.size()-1)
            limb[-1] = child(storm[i-1][7],limb[-1].w)
        path(limb,Vector3(0.021,0.985,rng.randf_range(1.09,1.46))).ribs = 17
    for i in count:
        var next := (i+1)%count
        var first := rng.randi_range(2,4)
        bridge(storm[i][first],storm[next][first+rng.randi_range(0,1)])
        if first<=3 and rng.randf()<0.79:
            bridge(storm[next][6],storm[i][rng.randi_range(5,6)])
        var root_v := storm[i][rng.randi_range(2,6)]
        var radial := Vector3(root_v.x,root_v.y,root_v.z).normalized()
        var direction := Vector3.UP.cross(radial).normalized()
        var stroke := direction*rng.randf_range(0.26,0.61)*(-1 if i%2 else 1)
        stroke += radial*rng.randf_range(-0.13,0.284)+Vector3.DOWN*rng.randf_range(0.11,0.49)
        stroke.x *= flip
        spur(root_v,stroke,rng.randf_range(0.039,0.068),rng.randf()<0.71)
    spur(drop,Vector3(-0.61,-0.25,0.23),0.053,true)
    if rng.randf()<0.77: spur(north,Vector3(0.64,0.31,-0.19),0.076,true)

func bridge(a: Vector4, b: Vector4) -> void:
    var width := minf(0.076,minf(a.w,b.w)*0.67)
    var nodes := PackedVector4Array([child(a,width)])
    for i in range(1,4):
        var mid := a.lerp(b,0.25*i)
        var point := Vector3(mid.x,mid.y,mid.z)
        point.y += rng.randf_range(-0.159,0.159)
        point = point.normalized()*rng.randf_range(0.955,1.064)
        nodes.append(Vector4(point.x,point.y,point.z,width*rng.randf_range(0.53,0.94)))
    nodes.append(child(b,width*0.81))
    path(nodes,Vector3(0.053,0.94,1.08)).ribs = 10

# The strike vanishes into its own negative, then becomes a glass tube
# again at the far end. The missing tree has width at every junction.
func hollow(x: float, y: float, width: float) -> Vector4:
    var p := pt(x,y,0.0,width,0.046)
    p.z = 0.0
    return p

func dish(p: Vector2) -> float:
    var run := p.x+0.32*cos(phase)*p.y
    return -0.145*p.y+0.24*sin(phase*3.1)*(run*run-0.25)+0.091*p.x*p.y

func fork_cut(at: Vector4, span: Vector2, width: float, steps: int, branch := Vector2.ZERO) -> void:
    span.x *= flip
    var across := span.orthogonal()/steps
    var nodes := PackedVector4Array([child(at,width)])
    var side := -1.0 if rng.randf()<0.5 else 1.0
    for j in range(1,steps+1):
        var t := (j+rng.randf_range(-0.19,0.19))/steps if j<steps else 1.0
        var step := span*t+across*rng.randf_range(0.027,0.51)*side
        if rng.randf()<0.83: side *= -1.0
        nodes.append(Vector4(at.x+step.x,at.y+step.y,0.0,width*pow(1.0-t,1.33)+0.006))
    voids.append(nodes)
    if branch!=Vector2.ZERO: fork_cut(nodes[2],branch,width*0.49,3)

func negative() -> void:
    var tilt := rng.randf_range(-0.14,0.11)
    var bend := 0.09*sin(phase*1.46)
    var a := hollow(-0.682,0.721,0.157)
    var b := hollow(-0.038+bend,0.541+tilt,0.123)
    var c := hollow(-0.356+bend,0.134,0.098)
    var d := hollow(0.418-bend,0.014+tilt,0.076)
    var e := hollow(0.064,-0.346,0.061)
    var f := hollow(0.718,-0.623,0.043)
    voids.append(PackedVector4Array([a,b,c,d,e,f]))
    if rng.randf()<0.5:
        fork_cut(c,Vector2(-0.477,-1.013),0.066,7,Vector2(-0.639,-0.131))
        fork_cut(a,Vector2(-0.511,-0.786),0.044,6)
        fork_cut(e,Vector2(-0.218,-0.728),0.036,5)
    else:
        fork_cut(b,Vector2(1.231,-0.193),0.063,7,Vector2(0.694,0.403))
        fork_cut(d,Vector2(0.937,-0.443+tilt),0.053,6)
        if rng.randf()<0.57: fork_cut(a,Vector2(0.634,0.301),0.038,5)
    var mouth := pt(-1.112,1.29,0.518,0.328,0.054)
    var elbow := pt(-0.902,1.021,0.222,0.233,0.053)
    var throat := pt(-0.575,1.036,0.108,0.186,0.031)
    # Bury the lip in the glass at the head of the cut. A full-radius
    # tube ending on its centreline would occlude the first opening.
    var seat := a.lerp(throat,0.54)
    seat.z *= 0.32
    path([mouth,elbow,throat,child(seat,0.092)],
            Vector3(0.19,1.21,1.21),true)
    var low := pt(0.571,-1.021,0.115,0.102)
    path([child(f,0.137),low,pt(1.105,-1.146,0.096,0.073),pt(1.061,-1.562,0.11,0.003)],
            Vector3(-0.21,0.91,1.11))
    spur(low,Vector3(-0.359,-0.53,-0.079),0.058,true)
    spur(elbow,Vector3(-0.573,-0.449,-0.117),0.071,rng.randf()<0.57)
    aim("fulgurite_negative",d)
