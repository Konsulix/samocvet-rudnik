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

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan = Layout.new(seed_v)
    plan.opacity *= 1.65
    plan.habit = Layout.Habit.FLOATER
    # (23.12, the owner: "a white thing, like a phantom, and no badge") every smoky crown carried a phantom unnamed
    plan.inside = Layout.Inside.NONE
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
    glass.set_shader_parameter("zoned",seed_v%3==0)
    batch.finish(root,"Smoke",glass,"crystal")
    return batch.volume()
