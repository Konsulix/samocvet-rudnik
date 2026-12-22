## Cuprite. Octahedra in the cracks intersect one another on small
## terraces. A ridge grows by repetition of the same inclined {111} face.
extends "res://scripts/astra/skull_mineral.gd"

const Cuprite := preload("res://scripts/astra/cuprite.gd")
const Crystal := Cuprite.Crystal
const Plan := Cuprite.Plan
var plan: Plan
var gems: Array[Crystal] = []
var serial := 100

func _grain(p: Vector3, frame: Basis, size: Vector3) -> void:
    Crystal.grain(batch,serial,p,frame,size,f(0.35,0.93),rng.randf())
    serial+=1

func _octahedron(p: Vector3, frame: Basis, r: float, limit: float, blow: float) -> void:
    var gem := Crystal.new(p,frame,r,limit,plan.wear,rng.randi(),Vector3(1,f(0.93,1.08),f(0.92,1.08)))
    if gems.size()<4: gem.strike(g.integ,plan.hand,blow)
    gem.emit(batch,gems.size())
    gems.append(gem)

func _ridge(s: Site, limit: float) -> Vector3:
    var tall: bool = g.form in ["twins","halo"]
    var lean := Basis(Vector3.BACK,plan.hand*f(0.15,0.57))
    var frame := s.frame()*lean
    var radius := s.r*f(1.43,1.78)
    var rise := s.h*(0.97 if tall else 0.63)
    if g.form=="seam": radius*=1.08
    if g.form=="plume": rise*=1.47
    # Stagger the generations along the high rear lip of the crown.
    # Each step starts inside the previous octahedron, even after a strike.
    var offset := clampf(rise-0.81*radius,radius*0.17,radius*1.24)
    var center := s.p+s.axis*offset
    var summit := center
    var strike := 1.0 if s==lead.form else 0.53
    if rise>2.28*radius:
        summit+=frame.y*minf(radius*1.08,rise-1.74*radius)
        # A narrow step above the shoulder leaves both high points visible
        # even where horn roots crowd the sides of the skull.
        if tall and rise>3.14*radius:
            var shoulder := summit
            summit+=frame.y*minf(0.92*radius,rise-2.67*radius)+frame.x*0.14*radius
            _octahedron(summit,frame,radius*f(0.57,0.76),limit,strike)
            _octahedron(shoulder,frame,radius*0.86,limit,0.23)
        else:
            _octahedron(summit,frame,radius*f(0.61,0.83),limit,strike)
        strike*=0.35
    _octahedron(center,frame,radius,limit,strike)
    if offset>0.63*radius:
        var foot := s.p+s.axis*radius*0.17
        _octahedron(foot,frame*Basis(Vector3.UP,f(-0.2,0.2)),radius*1.01,limit+0.12,0.23)
    for i in (4 if s==lead.form else 2):
        var sign_x := 1.0 if i%2 else -1.0
        var q := center+frame.x*sign_x*radius*f(0.52,0.81)-frame.y*offset*f(0.07,0.23)
        var r := radius*f(0.29,0.62)
        _grain(q,frame,Vector3(r,r*f(0.86,1.37),r))
    return summit

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Plan.new(seed_v,false,false)
    root.set_meta("palette",Plan.TONES[plan.tone])
    var limit := f(1.53,1.93) if plan.habit==Plan.Habit.CUBES else f(1.034,1.28)
    # Reserve the optically complete bodies for the highest and most exposed summits.
    sites.sort_custom(func(a: Site,b: Site) -> bool:
        var x := a.h if a.main and a.region=="vault" else 0.0
        var y := b.h if b.main and b.region=="vault" else 0.0
        return x>y)
    var first_site := sites.find(lead.form)
    sites[first_site]=sites[0]
    sites[0]=lead.form
    for s in sites:
        var first := batch.positions.size()
        var frame := s.frame()
        var target := s.p
        if s.main and s.region=="vault":
            target=_ridge(s,limit)
        elif s.main and s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            var up := delta.normalized() if delta.length_squared()>0.00001 else s.axis
            var stem := Basis(Quaternion(Vector3.UP,up))
            _grain(s.p+delta*0.39,stem,Vector3(s.r,delta.length()*0.57+s.r*0.54,s.r))
            target=s.focus-s.axis*0.29*s.r
            _octahedron(target,frame*Basis(Vector3.RIGHT,0.46),s.r*1.41,limit,0.45)
        else:
            var r := s.r*f(1.03,1.46)
            var half := r*f(0.93,1.32)
            if s.region in ["tooth","maw"]:
                r*=0.86 if s.region=="tooth" else 1.03
                half=s.h*(0.28 if s.broken else f(0.43,0.61))
            elif s.region=="eye": half=s.h*0.52
            var jaw := s.region in ["tooth","maw","eye"]
            target=s.p+s.axis*half*(0.65 if jaw else f(-0.11,0.42))
            _grain(target,frame,Vector3(r,half,r*f(0.72,1.02)))
            if s.main and jaw:
                _grain(s.p+frame.z*r*0.38,frame,Vector3(r*0.75,r,r*0.61))
        if s.main: s.pin(batch,first,target)
    var mat := Cuprite._material(plan,Vector3.UP,Vector3(.158,.043,.018))
    mat.set_shader_parameter("guest",true)
    mat.set_shader_parameter("phase",plan.phase*9.1)
    Cuprite._bind(mat,gems)
    batch.finish(root,"Cuprite",mat,"crystal")
    return batch.volume()
