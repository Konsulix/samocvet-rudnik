## Channels of vitrified sand run from the exposed mouths back into
## the fault. The last, tapering section passes through the scan.
extends "res://scripts/astra/skull_fire.gd"

const Fulgurite := preload("res://scripts/astra/fulgurite.gd")
const Stroke := Fulgurite.Stroke
var strike: Stroke
var anchors := {}
var fins: float

static func knot(p: Vector3, r: float) -> Vector4:
    return Vector4(p.x,p.y,p.z,r)

func _channel(s: Site) -> void:
    var axis := outward(s)
    var frame := facing(axis,s.spin)
    var h := s.h
    var w := s.r
    var vault := s.region=="vault"
    var iris := s.focus!=Vector3.ZERO
    var cleft := Vector3.ZERO
    var path := PackedVector4Array()
    if vault:
        w*=f(0.59,0.83)
        if s==lead.form: w*=1.46
        var bend := facing(axis,f(-0.65,0.65)).x*signf(s.spin)
        var lean := bend*f(0.68,1.46)
        var tip := s.p+axis*h+lean*w*0.41
        # The oblique split shows the colour of the bore from the card.
        var wind := VIEW.slide(axis).normalized()*f(0.41,1.08)
        path.append(knot(tip+wind*w,w*f(0.88,1.18)))
        path.append(knot(s.p+axis*h*0.64-lean*w*0.74,w*f(0.47,0.84)))
        path.append(knot(s.p+axis*h*0.32+lean*w*0.69,w*f(0.56,0.85)))
        cleft=Vector3(f(-0.06,0.28),f(0.68,0.97),f(0.61,1.23))
    elif iris:
        # A folded lip, broken away towards one cheek. The lumen turns
        # before it reaches the back wall of the socket.
        var across := facing(s.axis,s.spin).x*signf(s.spin)
        var bevel := sin(s.spin*2.7)
        path.append(knot(s.focus+s.axis*w*0.37+across*w*0.25,w*(0.92+0.12*bevel)))
        path.append(knot(s.p.lerp(s.focus,0.61)-across*w*0.22,w*0.75))
        cleft=Vector3(-0.11,0.69,0.91+0.22*bevel)
    else:
        w*=f(0.63,0.81)
        h*=0.48 if s.broken else f(0.77,1.06)
        if s.region=="tooth" and not s.broken:
            var bend := frame.x*w*0.46
            path.append(knot(s.p+axis*h+bend,w*f(0.32,0.68)))
            path.append(knot(s.p+axis*h*0.49-bend*0.61,w*0.95))
        else:
            path.append(knot(s.p+axis*h,w*f(0.47,0.91)))
            path.append(knot(s.p+axis*h*0.37+frame.x*w*0.26,w))
        if rng.randf()<0.67: cleft=Vector3(-0.06,0.69,f(0.54,1.19))
    path.append(knot(s.p-axis*w*0.91,w*0.73))
    var bolt := strike.path(path,cleft,true)
    anchors[bolt]=s
    if not vault or h<0.24: return
    if s==lead.form: bolt.flange=fins
    # Shell.sweep welds a lateral to this exact knot on the main wall.
    var start := path[1] if rng.randf()<0.57 else path[2]
    var pos := Vector3(start.x,start.y,start.z)
    var side := facing(axis,0.3).x*signf(axis.x+0.001)
    var elbow := pos+(axis*0.51+side)*h*f(0.24,0.41)
    var fork := elbow+(axis-side*0.45)*h*f(0.12,0.24)
    var tip := fork+(axis*0.51+side)*h*f(0.14,0.29)
    start.w=w*0.39
    strike.path(PackedVector4Array([knot(tip,w*0.062),knot(fork,w*0.17),knot(elbow,w*0.27),start]),Vector3(0.21,0.92,0.75),true)

func draw(root: Node3D, sites: Array[Site]) -> float:
    strike=Stroke.new(seed_v)
    root.set_meta("palette","fulgurite_"+str(strike.hue))
    fins=strike.bolts[0].flange
    strike.bolts.clear()
    var pieces: Array[Site] = []
    var grains := 0
    for s in sites:
        var high: bool = s.region=="vault" and (s.h>0.15 or s==lead.form)
        if s.main and (high or s.region in ["tooth","maw"] or s.focus!=Vector3.ZERO or (s.r>0.053 and s.region in ["horn","joint"])):
            _channel(s)
        elif s.main or (grains<24 and s.r>0.018):
            if not s.main: grains+=1
            pieces.append(s)
    var shell := Fulgurite.Shell.new(seed_v,strike)
    for bolt in strike.bolts:
        var first := shell.indices.size()
        shell.sweep(bolt)
        if not anchors.has(bolt): continue
        var s: Site = anchors[bolt]
        var aim := s.p.lerp(shell.xyz(bolt.knots[0]),0.79)
        pin_faces(s,aim,shell.verts,shell.indices,first)
    for s in pieces:
        var first := shell.indices.size()
        var dir := s.axis
        if absf(dir.z)>0.999: dir=(dir+Vector3.UP*0.12).normalized()
        shell.spall(s.p,dir,s.r*1.65,s.r*f(1.98,2.74),true)
        if s.main: pin_faces(s,s.p,shell.verts,shell.indices,first)
    var mat := Fulgurite.material(strike)
    shell.finish(root,mat)
    return survey(root,shell.verts,shell.indices)
