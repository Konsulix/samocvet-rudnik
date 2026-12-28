## Rounded {110} grains, pinned to the source by the same clipped
## polyhedron that is sent to the optical shader. No invisible basalt.
extends "res://scripts/astra/skull_fire.gd"

const Hauyne := preload("res://scripts/astra/hauyne.gd")
const Plan := Hauyne.Plan
const Habit := Hauyne.Habit
var plan: Plan
var stones: Array[Habit] = []
var pages := 0

func _finish(root: Node3D) -> float:
    var body := Hauyne.Batch.new()
    for gem in stones: gem.emit(body)
    var mat := Hauyne.material(stones,plan)
    mat.set_shader_parameter("has_rock",false)
    body.finish(root,"Haüyne%d"%pages,mat)
    root.get_child(-1).set_meta("crystal",true)
    pages+=1
    stones.clear()
    return survey(root,body.positions,body.indices)

func _blue(foot: Vector3, dir: Vector3, frame: Basis, r: float, tall: float, lift: float) -> Habit:
    var wear := f(0.21,0.44) if plan.eroded else f(0.024,0.082)
    var quality := clampf(plan.purity+f(-0.15,0.15),0.17,0.98)
    var shape := clampf(plan.cut+f(-0.085,0.085),0.98,1.32)
    var aspect := Vector3(f(0.91,1.08),tall,f(0.86,1.05))
    if r<0.048 and not plan.eroded: wear=0.0
    var gem := Habit.new(stones.size(),rng,foot,frame,r,aspect,quality,wear,shape)
    var depth := foot.distance_to(gem.shoulder(-dir))
    gem.center+=dir*minf(depth*0.79,lift)
    stones.append(gem)
    return gem

func _cluster(s: Site) -> void:
    var axis := outward(s)
    var frame := facing(axis,s.spin)
    var crown := s.main and s.region=="vault"
    var iris := s.focus!=Vector3.ZERO
    var gem: Habit
    if (crown and s.h>0.14) or iris:
        var w := maxf(s.r*f(1.29,1.67),s.h*0.27) if crown else s.r*1.14
        var tall := clampf(s.h/(w*2.35),1.01,1.56) if crown else 0.96
        var length_v := s.h*0.44 if crown else s.p.distance_to(s.focus)
        # Keep the summit in optical slot zero. Grow it out of the
        # shoulder of a narrower, older grain that encloses the root.
        gem=_blue(s.p,axis,frame,w,tall,0.0)
        var r := w*f(0.66,0.82)
        var older := _blue(s.p,axis,frame*Basis(Vector3.UP,0.81),r,maxf(0.93,length_v/(r*1.34)),r*0.54)
        var seat := older.shoulder(axis).lerp(older.center,0.09)
        var overlap := 0.25*gem.center.distance_to(gem.shoulder(-axis))
        gem.center=seat+axis*minf(w*0.22,overlap)
        if crown and (plan.overgrown or s==lead.form or rng.randf()<0.45):
            var side := (frame.x*plan.hand+VIEW*0.56).normalized()
            var foot := gem.shoulder(side).lerp(gem.center,0.12)
            _blue(foot,side,frame*Basis(Vector3.RIGHT,0.41),w*f(0.35,0.53),1.1,w*0.07)
    elif s.region=="tooth":
        var w := s.r*f(0.68,0.85)
        var half := maxf(w,s.h*(0.30 if s.broken else 0.59))
        gem=_blue(s.p,axis,frame,w,half/w,half*0.57)
    else:
        var w := s.r*f(1.06,1.34)
        var height := s.h*(0.69 if s.main else 0.46)
        if s.region=="eye":
            # Grow along one bank of the orbit, leaving the other ragged.
            var bank := 0.79+0.29*axis.y*plan.hand+0.16*cos(s.spin)
            w*=bank
            height*=bank
        gem=_blue(s.p,axis,frame,w,clampf(height/w,0.86,2.4),height*0.48)
    if s.main: s.hit=gem.pin(VIEW+axis*0.21)

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Plan.new(seed_v)
    root.set_meta("palette","ultramarine")
    var chips := 0
    var volume := 0.0
    for s in sites:
        if not s.main:
            if chips>=17 or s.r<0.025: break
            chips+=1
        if stones.size()+3>Hauyne.LIMIT: volume+=_finish(root)
        _cluster(s)
    return volume+_finish(root)
