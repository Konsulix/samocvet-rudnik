## A swept cleft of smoky quartz. The morion comb advances by slightly
## rotating successive flattened plates around the long axis of the cleft.
extends "res://scripts/astra/skull_mineral.gd"

const Smoky := preload("res://scripts/astra/smoky.gd")
const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Cut := preload("res://scripts/astra/smoky_cut.gd")
var plan: Layout

func _cut(p: Vector3, dir: Vector3, r: float, h: float, roll: float, flat: float, young: bool) -> Cut:
    var i := plan.prisms.size()
    var c := Cut.new(p-dir*r,dir,r,maxf(2.42*r,h+r),roll,i,rng,plan.wear,false,flat)
    if young: c.weather_young(rng,true)
    c.emit(batch,g.stage if i<2*g.stage else 0)
    plan.prisms.append(c)
    return c

func _comb(site: Site) -> void:
    var side := site.axis.cross(VIEW).normalized()
    var r := site.r*0.94
    var line := Basis(side,site.axis,side.cross(site.axis)).orthonormalized()
    for i in 7:
        var t := (i-3)*0.33333
        var dir := (site.axis.rotated(side,0.41*t)+side*t*0.21).normalized()
        var at := site.p+side*t*r*1.41
        var spin := (Basis(Quaternion(Vector3.UP,dir)).inverse()*Basis(side,0.41*t)*line).get_euler().y
        var c := _cut(at,dir,r,r*(4.88-2.1*t*t+0.85*t),spin,0.38,false)
        if i==3: site.hit = c.pin(0.75)

## The crystal that shows a phantom best: big enough for the shader to look inside (its 0.078), the heights where the old
## tip stands not hidden behind a neighbour; the first grown — the crown's lead — before the rest. -1: none.
func _in_view() -> int:
    var best := -1
    var most := 0.0
    for i in mini(plan.prisms.size(),12):
        var c := plan.prisms[i]
        if c.young or c.radius<=0.08: continue
        var open := 0
        for k: float in [0.52,0.62,0.72]:
            var at: Vector3 = c.pin(k)[0]
            var seen := Smoky._project(batch,at)
            if seen.size() and (seen[0] as Vector3).distance_to(at)<0.12*c.radius: open += 1
        var score := open*c.radius*(1.25 if i==0 else 1.0)
        if open>=2 and score>most:
            most = score
            best = i
    return best

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan = Layout.new(seed_v)
    plan.opacity *= 1.65
    plan.habit = Layout.Habit.FLOATER
    plan.inside = Layout.Inside.NONE if g.comb else Layout.Inside.GHOST
    plan.morion = g.morion
    var sweep := f(0.37,0.89)
    for s in sites:
        if s==lead.form and g.comb:
            _comb(s)
            continue
        if plan.prisms.size()>=Cut.LIMIT: break
        var axis := s.axis
        var h := s.h
        if s.region=="vault":
            axis = (axis+Vector3(sweep*(0.62 if g.form=="twins" else 1.0),0.21,-0.23)).normalized()
            h *= f(1.0,1.31) if s.main else 0.62
            if g.comb: h *= 0.65
        if s.broken: h *= 0.49
        var c := _cut(s.p,axis,s.r,h,s.spin,f(0.81,1.0),not s.main)
        if s.main: s.hit = c.pin(0.59)
    var glass := Smoky._glass(plan)
    var zoned := seed_v%3==0
    glass.set_shader_parameter("zoned",zoned)
    # (23.12) What is inside the crystals is named on the card as on any smoky quartz (skull.gd). The phantom's own
    # texture was never bound here: it was painted flat white.
    var inside := {}
    if plan.inside==Layout.Inside.GHOST:
        var host := _in_view()
        if host<0: glass.set_shader_parameter("inclusion",Layout.Inside.NONE)
        else:
            var c := plan.prisms[host]
            glass.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
            glass.set_shader_parameter("marked_from",host)
            glass.set_shader_parameter("phantom_style",1+mini(2,int(c.phase*3.0)))
            inside.phantom = [c.pin(0.66)]
    if zoned: inside.zoned = [plan.prisms[0].pin(0.40)]
    root.set_meta("inside",inside)
    batch.finish(root,"Smoke",glass,"crystal")
    return batch.volume()
