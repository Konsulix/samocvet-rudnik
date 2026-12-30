## Fans of tabular spar with one common cleavage angle. The centres of
## successive tablets move up the same crack while their tips diverge.
extends "res://scripts/astra/skull_proval.gd"

const Spar := preload("res://scripts/astra/barite.gd")
const Plan := Spar.Plan
const Habit := Spar.Habit
const Table := Habit.Table
var group: Habit
var angle: float
var cut: float
var swing: float
var breadth: float

func _tablet(at: Vector3, b: Basis, r: Vector3, bury: float, haze := 0.0) -> Table:
    var gem := group._blade(at-b.y*r.y*bury,b,r,cut,angle,haze)
    # The ordered first group shares full refraction, including both eyes.
    # Young blades use the species' small-tablet path.
    gem.role = 1.0 if group.plates.size()<=Spar.MAX_TABLES else 2.0
    return gem

func _fan(s: Site) -> Table:
    var peak: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
    var h := s.h*0.585
    var w := s.r*breadth
    var tilt := swing+f(-0.15,0.15)
    var y := s.axis
    match g.form:
        "plume":
            w *= 1.24 if peak else 0.81
            y = y.slerp(lead.form.axis,0.34)
        "twins":
            tilt *= signf(y.x)
            w *= 1.06 if peak else 0.84
            if peak:
                tilt += f(-0.25,0.24)
                h *= f(0.90,1.12)
        "halo":
            tilt += y.x*0.34
            w *= 0.92
        "seam":
            h *= 1.04 if peak else 0.77
            w *= 1.21
    var b := blade(y,tilt)
    var size := Vector3(w,h,w*f(0.27,0.45))
    var tablet := _tablet(s.p,b,size,0.28)
    if peak or (s.h>0.29 and g.form!="seam"):
        var count := 5 if peak else 2
        var spread := f(0.58,0.97)
        for i in count:
            var u := (1.0 if i%2 else -1.0)*(1.0+floori(i*0.5))/ceilf(count*0.5)
            var lean := -u*spread+f(-0.06,0.06)
            var q := tablet.center+b*Vector3(0.52*u*w,-0.36*h,f(-0.46,0.41)*size.z)
            var a := b*Basis(Vector3.BACK,lean)*Basis(Vector3.UP,f(-0.32,0.36)+0.4*signf(lean))
            var k := f(0.57,0.90)-0.20*absf(u)
            _tablet(q,a,Vector3(w*f(0.52,0.81),h*k,size.z*0.69),0.28,0.09)
    return tablet

func _orbit(s: Site) -> Table:
    var delta := s.focus-s.p
    var axis := delta.normalized() if delta.length()>0.0001 else s.axis
    var r := s.r
    var h := delta.length()*0.5+r*0.48
    _tablet(s.p,blade(axis,s.spin),Vector3(r*0.96,h,r*0.68),0.48*r/h,0.16)
    # A crossing fan with the short bright ends facing out, growing from
    # a shared tablet inside the socket rather than from the air in front.
    var b := socket(s)*Basis(Vector3.BACK,0.34*group.plan.mirror)
    var core := _tablet(s.focus,b*Basis(Vector3.UP,-swing*0.82),r*Vector3(0.57,1.14,0.72),0.96)
    for i in 9:
        var a := (i+f(-0.14,0.14)+0.37)*TAU/9
        var frame := b*Basis(Vector3.BACK,a)*Basis(Vector3.RIGHT,f(-0.30,0.13))*Basis(Vector3.UP,swing)
        _tablet(s.focus,frame,r*Vector3(f(0.30,0.52),f(0.71,0.98),0.21),0.32,0.13)
    return core

func draw(root: Node3D, sites: Array[Site]) -> float:
    var plan := Plan.new(seed_v)
    root.set_meta("palette",Plan.COLORS[plan.color])
    root.set_meta("glow",plan.glow)
    breadth = f(1.13,1.49) if plan.form==Plan.Form.TABLET else f(0.82,1.13)
    plan.form = Plan.Form.CREST
    plan.erosion = clampf(plan.erosion*0.68+0.12*g.stage,0.0,1.0)
    # Match the optical depth of the larger free tablets.
    if plan.color!=2: plan.dye *= 1.68
    group = Habit.new(plan,true)
    swing = plan.mirror*f(0.37,0.96)
    cut = f(0.31,0.84)
    angle = f(32.0,56.0)
    for s in select_sites(sites,57):
        var gem: Table
        if s.main and s.region=="vault":
            gem = _fan(s)
        elif s.focus!=Vector3.ZERO:
            gem = _orbit(s)
        elif s.main and s.region=="tooth":
            var b := blade(s.axis,swing+f(-0.65,0.77))*Basis(Vector3.BACK,f(-0.16,0.16))
            var h := s.h*(0.29 if s.broken else f(0.43,0.65))
            gem = _tablet(s.p,b,Vector3(s.r*f(0.70,0.98),h,s.r*0.51),0.40,0.09)
            if s.broken or rng.randf()<0.45:
                var axis := b*Basis(Vector3.BACK,f(-0.46,0.46))*Basis(Vector3.UP,0.57)
                _tablet(s.p,axis,Vector3(s.r*0.56,h*f(0.52,0.89),s.r*0.39),0.24,0.25)
        else:
            var b := s.frame() if not s.main else blade(s.axis,swing+s.spin*0.27)
            var h := s.h*(0.45 if s.main else f(0.32,0.55))
            gem = _tablet(s.p,b,Vector3(s.r*f(0.59,1.04),h,s.r*f(0.29,0.53)),0.53,0.18)
        if s.main: s.hit = gem.pin(0.0,0.58 if s.region=="vault" else 0.14)
    var mat := Spar._material(group,batch)
    batch.finish(root,"Barite",mat,"crystal")
    return batch.volume()
