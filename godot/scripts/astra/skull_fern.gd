## The leaf is now a solid cast. Its veins and serrations still grow on
## the species' bedding plane. The mineral ridge beneath each strip closes
## against the thin margins and runs all the way into the underlying stem.
extends "res://scripts/astra/skull_proval.gd"

const Fern := preload("res://scripts/astra/skull_fern_leaf.gd")
const Frond := Fern.Frond
const Axis := Frond.Axis
const Surface := Frond.Surface
var leaf: Frond
var hand: float
var sweep: float
var twist: float
var spread: float
var recipe: Vector4i

# Lift the cast out of the parent rock. Fold all parts of one shoot in
# the same frame so each lateral vein stays joined along its entire foot.
func _cast(foot: Vector3, b: Basis, size: Vector3, bend: float, spiral: float) -> void:
    var cast := leaf.cast
    leaf.close_tip()
    for i in cast.points.size():
        var p := cast.points[i]
        var rise := p.z-leaf.bed.height(Vector2(p.x,p.y))
        var local := Vector3(size.x*p.x,size.y*p.y,size.z*rise)
        local = local.rotated(Vector3.UP,spiral*p.y)
        local.z += size.y*bend*p.y*p.y
        cast.points[i] = foot+b*local
    for j in range(0,cast.triangles.size(),3):
        var a := cast.points[cast.triangles[j]]
        var v := cast.points[cast.triangles[j+1]]
        var w := cast.points[cast.triangles[j+2]]
        var n := (w-a).cross(v-a)
        if n.length_squared()<1e-20: continue
        n = n.normalized()
        for k in 3:
            var i := cast.triangles[j+k]
            batch.vertex(cast.points[i],n,cast.dye[i],cast.coord[i])
            batch.film.append(cast.params[i])
    leaf.cast = Surface.new()

func _frond(s: Site) -> Vector3:
    var lead_shoot: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
    var h := s.h*(1.36 if lead_shoot else 1.15)
    var w := s.r*spread
    var y := s.axis
    var lean := sweep
    var turn := twist+0.12*s.spin
    match g.form:
        "seam":
            h *= 1.19 if lead_shoot else 0.89
            y = y.slerp(lead.form.axis,0.31)
        "twins":
            lean = -signf(y.x)*absf(sweep)
            turn *= signf(y.x)
            w *= 0.87
        "halo":
            lean = signf(y.x)*0.13+0.044*sweep
            turn += y.x*0.39
            w *= 0.85
        "plume":
            y = y.slerp(lead.form.axis,0.17)
            h *= 0.84 if not lead_shoot else 1.0
    var b := blade(y,turn)
    var axis := Axis.new(Vector2.ZERO,Vector2(-lean,0.36),
            Vector2(lean*0.35,0.71),Vector2(lean,1.0))
    if lead_shoot or h>0.32:
        var pairs := rng.randi_range(8,11) if lead_shoot else 6
        leaf.sword(axis,pairs,f(0.26,0.38),f(0.19,0.86),0.047,f(-0.15,0.15),lead_shoot)
    else:
        leaf.blade(axis,0.167,0.62,7,0.69,0.71)
    var origin := s.p-y*h*0.11
    _cast(origin,b,Vector3(w,h,w*0.95),f(-0.19,0.24),f(-0.48,0.46))
    return origin+y*h*0.72

func _scroll(s: Site) -> Vector3:
    var side := signf(s.axis.x+0.01)
    var b := socket(s)*Basis(Vector3.BACK,s.spin*0.12-0.42*side)
    var r := s.r
    var at := s.focus-b.y*r*1.14
    var d := at-s.p
    var y := d.normalized() if d.length()>0.0001 else s.axis
    var bridge := Axis.new(Vector2.ZERO,Vector2(0,0.34),Vector2(0,0.71),Vector2(0,1))
    leaf.stipe(bridge,0.38,0.16,1.0)
    _cast(s.p-y*0.14*r,blade(y,0.0),Vector3(r,d.length()+r*0.24,r),0.0,0.0)
    # A couple of younger, sheathing leaves grow up the open side.
    for i in 2:
        var w := -side*(0.47+0.23*i)
        var young := Axis.new(Vector2.ZERO,Vector2(w*0.77,-0.05),
                Vector2(w,0.12+0.23*i),Vector2(w*1.04,0.50+0.17*i))
        leaf.blade(young,0.095-i*0.034,0.31,6,0.41,0.38,0.04*side)
    var curl := Axis.new(Vector2.ZERO,Vector2(0.27*side,-0.01),Vector2(0.44*side,0.17),Vector2(0.44*side,0.50))
    leaf._curl(curl,Vector2(0,0.50),0.44,side,0.045)
    _cast(at,b,Vector3.ONE*r*2.28,0.11,0.21*side)
    return s.focus

func _scale(s: Site) -> Vector3:
    var h := s.h*f(0.41,0.81)
    var w := s.r*f(0.70,1.37)
    var b := s.frame()
    var arch := f(-0.21,0.23)
    var tooth: bool = s.main and s.region=="tooth"
    if tooth:
        h = s.h*(0.39 if s.broken else f(0.81,1.16))
        w = s.r*f(0.69,0.94)
        b = blade(s.axis,f(-0.68,0.66))
        arch *= 0.52
    elif s.main and s.region in ["joint","horn","bill"]:
        b = blade(s.axis,twist+s.spin*0.28)
        h *= 1.21
    var axis := Axis.new(Vector2.ZERO,Vector2(0.04,0.35),Vector2(-0.04,0.63),Vector2(f(-0.19,0.19),1))
    leaf.blade(axis,0.40,0.59,4,0.81 if tooth else 0.37,0.18 if tooth else 0.43)
    var foot := s.p-s.axis*h*0.18
    _cast(foot,b,Vector3(w*2.62,h,w*(3.46 if tooth else 2.92)),arch,f(-0.49,0.46))
    return foot+s.axis*h*0.63

func draw(root: Node3D, sites: Array[Site]) -> float:
    recipe = Fern.plan(seed_v)
    root.set_meta("palette",Fern.BADGES[recipe.y][1])
    root.set_meta("glow",Color(Fern.HOSTS[recipe.z][3]))
    var bed := Fern.Bedding.new(rng)
    leaf = Frond.new(bed,rng)
    leaf.embedded = false
    leaf.miniature = true
    hand = -1.0 if rng.randf()<0.5 else 1.0
    sweep = hand*f(0.14,0.37)
    twist = hand*f(0.08,0.47)
    spread = f(3.21,4.27)
    for s in select_sites(sites,32):
        var first := batch.positions.size()
        var aim: Vector3
        if s.main and s.region=="vault": aim = _frond(s)
        elif s.focus!=Vector3.ZERO: aim = _scroll(s)
        else: aim = _scale(s)
        if s.main: s.pin(batch,first,aim)
    var mat := Fern.film(recipe.y,recipe.z,Vector2(rng.randf(),rng.randf()),f(0,TAU),
            load("res://assets/astra/fern_silt.png"))
    mat.set_shader_parameter("loss",0.48+g.stage*0.19)
    batch.finish(root,"FossilFern",mat,"crystal")
    return batch.volume()
