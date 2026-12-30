## A stepped vein of galena. Shared cleavage directions survive from the
## block in the seam to the shoulder steps, with a small rotation at a fault.
extends "res://scripts/astra/skull_proval.gd"

const Ore := preload("res://scripts/astra/galena.gd")
const Crystal := Ore.Crystal
const Habit := Ore.Habit
var vein := Ore.new()
var young: Ore.Accretion
var pins := {}
var turn: float
var slope: float

func _steps(s: Site) -> Crystal:
    var peak: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
    var pair: bool = peak and g.form=="twins"
    var tilt := turn+f(-0.15,0.15)
    var rise := s.h
    var r := s.r*f(0.94,1.19)
    match g.form:
        "seam":
            rise *= 0.86 if peak else 0.58
            r *= 1.14
        "twins":
            tilt *= signf(s.axis.x)
            if pair and s!=lead.form: rise *= 0.79
        "plume":
            rise *= 1.1 if peak else 0.80
        "halo":
            tilt += s.axis.x*0.49
            r *= 0.96 if not peak else 1.24
    var b := blade(s.axis,tilt)*Basis(Vector3.RIGHT,slope+f(-0.17,0.17))*Basis(Vector3.BACK,f(-0.29,0.31))
    var kind := Habit.BLOCK
    if vein.layout==2: kind = Habit.OCTA
    if peak and vein.layout in [3,4]: kind = Habit.WELL
    var summit := maxf(r*0.20,rise-r*0.82)
    var base := s.p+b.y*r*0.20
    var steps := maxi(0,ceili((summit-r*0.20)/(1.31*r)))
    var drift := f(-0.72,0.72)
    var high := base+b*(Vector3(drift*r,summit-r*0.20,0)) if steps else base
    var summit_frame := b*Basis(Vector3.UP,f(-0.31,0.38))
    if pair:
        summit_frame *= Basis(Vector3.BACK,signf(s.axis.x)*0.43)*Basis(Vector3.RIGHT,-0.27)
        if s==lead.form and kind==Habit.BLOCK: kind=Habit.WELL
    var main := vein._block(high,summit_frame,r,kind,Vector3(1,f(0.84,1.13),f(0.83,1.05)))
    for i in steps:
        var t := float(i)/steps
        var mid := base.lerp(high,t)+b.x*r*f(-0.23,0.23)*t
        var spin := b*Basis(Vector3.UP,f(-0.22,0.25))*Basis(Vector3.RIGHT,f(-0.18,0.18))
        var radius := r*f(0.87,1.14)
        if pair:
            # A second cleavage system cuts across the narrow neck.
            var across := signf(s.axis.x)*(-1.0 if i%2 else 1.0)
            radius *= 1.11-0.31*t
            spin *= Basis(Vector3.BACK,across*0.29)
            var shoulder := mid+spin*Vector3(0.78*across,0.08,0.56)*radius
            var along := spin*Basis(Vector3.BACK,-across*0.58)*Basis(Vector3.UP,across*0.42)
            vein._block(shoulder,along,radius*0.62,Habit.BLOCK,Vector3(1.13,0.88,0.93))
        vein._block(mid,spin,radius)
        # Broad steps catch a second, smaller generation along their lip.
        if peak or i==0:
            var x := 1.0 if i%2 else -1.0
            for j in (5 if peak else 3):
                var at := Vector3(x*f(0.59,0.91),f(-0.62,0.73),f(0.64,0.89))
                var q := mid+spin*at*radius
                var scale_v := radius*f(0.23,0.55)*(1.0-0.11*j)
                young._bud(q,spin,Vector3.ONE*scale_v,f(0.63,0.99),f(0.02,0.21))
    return main

func _socket(s: Site) -> Crystal:
    var b := socket(s)*Basis(Vector3.BACK,s.spin*0.33)*Basis(Vector3.UP,0.39*vein.side)
    var r := s.r
    var center := s.focus-b.z*r*0.27
    var gem := vein._block(center,b,r*1.11,Habit.OCTA if vein.layout==2 else Habit.WELL,Vector3(1,1,0.79))
    var delta := center-s.p
    var axis := delta.normalized() if delta.length()>0.0001 else s.axis
    var h := delta.length()*0.5+0.29*r
    young._bud(s.p+delta*0.5,blade(axis,s.spin),Vector3(r*0.73,h,r*0.80),0.61,0.26)
    for i in 6:
        var q := Vector3(f(-0.77,0.88),-0.94,f(0.27,0.69))*r
        if gem.habit==Habit.OCTA:
            var d := (q/gem.extent).abs()
            q *= minf(1.0,(gem.cut-0.10)/(d.x+d.y+d.z))
        else:
            # Keep even the smallest buds on the solid diagonal web
            # between the lower and forward hopper, clear of the pit.
            q.y = -0.75*gem.extent.y
            q.z = 0.75*gem.extent.z
        young._bud(center+b*q,b,Vector3.ONE*r*f(0.17,0.49),0.86,f(0.07,0.33))
    return gem

func _small(s: Site) -> Crystal:
    var b := s.frame()
    var r := s.r
    var h := r*f(0.84,1.25)
    var habit := Habit.BLOCK
    if s.region=="tooth":
        b = blade(s.axis,turn+f(-0.45,0.46))
        h = s.h*(0.29 if s.broken else f(0.41,0.54))
        r *= 0.83
        if rng.randf()<0.71 or vein.layout==2: habit=Habit.OCTA
        var foot := s.p+b.z*r*0.49
        young._bud(foot,b,Vector3(r*0.79,h*0.58,r*0.88),0.84,0.23)
    elif s.region in ["horn","joint"]:
        h = s.h*0.43
        b = blade(s.axis,turn+0.16*s.spin)
    elif s.region=="eye": h = s.h*0.49
    var center := s.p+s.axis*h*0.59
    return vein._block(center,b,r,habit,Vector3(1,h/r,f(0.78,1.08)))

func draw(root: Node3D, sites: Array[Site]) -> float:
    vein.roll_find(seed_v)
    root.set_meta("palette","indigo" if vein.blue else "lead")
    if vein.blue: root.set_meta("glow",Color("3c416c"))
    vein.age = 0.72*vein.age+0.12*g.stage
    young = Ore.Accretion.new(seed_v,vein.stones,vein.metal,null,vein.age)
    turn = f(0.31,0.79)*vein.side
    slope = f(-0.39,0.07)
    for s in select_sites(sites,93):
        if not s.main:
            var r := s.r*f(0.79,1.21)
            var half := Vector3(r,r*f(0.69,1.37),r*f(0.63,1.09))
            young._bud(s.p+s.axis*half.y*0.27,s.frame(),half,f(0.48,0.92),f(0.05,0.29))
        elif s.region=="vault": pins[_steps(s)] = s
        elif s.focus!=Vector3.ZERO: pins[_socket(s)] = s
        else: pins[_small(s)] = s
    vein._register()
    vein.stones[0].split = vein.split
    var m := vein.metal
    # The species uses an indexed surface. Expand the same triangles for
    # the life survey and choose pins only on facets of the intended solid.
    var start := 0
    for gem in vein.stones:
        var old := m.indices.size()
        gem.grow(m,0.18)
        var s: Site = pins.get(gem)
        for i in range(start,m.indices.size()):
            var index := m.indices[i]
            batch.positions.append(m.pos[index])
            batch.normals.append(m.normals[index])
        start = m.indices.size()
        if s: s.pin(batch,old,gem.origin)
    if root.has_meta("survey_crystals"): root.get_meta("survey_crystals").append(batch.positions)
    var mat := vein.material()
    mat.set_shader_parameter("irid_area",1.0 if vein.blue else 0.0)
    m.finish(root,"Galena",mat,"crystal")
    return batch.volume()
