## Olivine. Small pendant chrysolites succeed one another up the
## fissure. The exposed face alternates between a ridge and a table.
extends "res://scripts/astra/skull_fire.gd"

const Olivine := preload("res://scripts/astra/olivine.gd")
const Crystal := Olivine.Crystal
const Plan := Olivine.Plan
var plan: Plan
var gems: Array[Crystal] = []
var pages := 0
var sweep: float

func _finish(root: Node3D) -> float:
    var mat := Olivine._material(plan,gems,null)
    mat.set_shader_parameter("on_bone",true)
    if pages>0:
        mat.set_shader_parameter("capped",false)
    elif not plan.heart.is_empty():
        Olivine.inclusion(mat,plan,gems[0])
    batch.finish(root,"Peridot%d"%pages,mat,"crystal")
    var volume := batch.volume()
    pages+=1
    batch=Batch.new()
    gems.clear()
    return volume

func _add(at: Vector3, frame: Basis, size: Vector3, style: int, detailed: bool) -> int:
    var wear: float = plan.wear*0.48+g.stage*0.16
    var gem := Crystal.new(rng.randi(),at,frame,size,wear,style,detailed)
    var first := batch.positions.size()
    # Keep chipped tips, but use whole facets below the size at which
    # the bevel strips can fall under Batch.local_tri's area cutoff.
    gem.emit(batch,gems.size(),detailed and size.x>0.045)
    gems.append(gem)
    return first

func _window(s: Site, axis: Vector3) -> void:
    # The first short prism is rooted deep in the socket. Its outward
    # end is overgrown by a transverse table, inside the orbit.
    var span := clampf(0.61*s.p.distance_to(s.focus),s.r*0.44,s.r*1.22)
    _add(s.p+axis*span*0.46,facing(axis,s.spin),Vector3(s.r*0.64,span,s.r*0.62),2,false)
    var centre := s.p+axis*span*1.12
    var w := s.r*f(0.91,1.12)
    var dir := (s.axis*0.66+Vector3.UP*0.46+VIEW*0.54).normalized()
    var first := _add(centre,facing(dir,sweep+f(-0.37,0.37)),Vector3(w,w*0.85,w*0.97),2,true)
    s.pin(batch,first,centre)

func _peridot(s: Site) -> void:
    var axis := outward(s)
    var w := s.r*f(0.94,1.23)
    var height := s.h
    var style := 2
    var turn := s.spin
    var depth := f(0.62,0.93)
    var crown := s.main and s.region=="vault"
    if crown:
        style=1 if plan.form==Plan.Form.SHEAF else 0
        if plan.form in [Plan.Form.BOMB,Plan.Form.PALLASITE]:
            w*=1.17
            height*=0.76
            style=2
        if g.form in ["seam","plume"]:
            axis=axis.slerp(lead.form.axis,0.48)
            w*=1.13
        elif g.form=="halo":
            style=1 if s.h>0.26 else 2
        if s==lead.form: w*=1.08
        turn=sweep+axis.x*0.67+f(-0.49,0.49)
    elif s.focus!=Vector3.ZERO:
        _window(s,axis)
        return
    elif s.region=="tooth":
        w*=0.73
        height*=0.43 if s.broken else f(0.78,1.01)
        style=0 if s.broken else 1
        turn=f(-0.65,0.65)
    else:
        height*=0.69
        if s.region=="horn": turn=sweep
    var half := maxf(w*0.97,height*0.605)
    var centre := s.p+axis*half*(0.62 if s.main else 0.37)
    var frame := facing(axis,turn)
    var first := _add(centre,frame,Vector3(w,half,w*depth),style,w>0.048 or s.region=="tooth")
    if s.main: s.pin(batch,first,centre+axis*half*0.31)
    if crown and height>0.20:
        # A lower, offset growth step cuts across the principal table.
        var side := -1.0 if turn>0.0 else 1.0
        var offset := frame.x*side*w*0.70+frame.z*w*depth*0.41
        var plane := frame*Basis(Vector3.BACK,-side*f(0.12,0.38))
        _add(centre+offset-axis*half*0.26,plane,Vector3(w*0.48,half*f(0.54,0.87),w*0.50),1,true)

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Plan.new(seed_v)
    root.set_meta("palette",Plan.PALETTE[plan.palette])
    # The paired optical trace only applies to a single split boulder.
    plan.tide=false
    if plan.heart=="ol_bloom": plan.heart=""
    if plan.form in [Plan.Form.FAULT,Plan.Form.SKELETON,Plan.Form.FREE,Plan.Form.VOLUTE]: plan.form=Plan.Form.RIFT
    sweep=f(-0.65,0.65)
    var volume := 0.0
    var grains := 0
    for s in sites:
        if not s.main:
            if grains>=32 or s.r<0.021: break
            grains+=1
        if gems.size()+2>Crystal.MAX_GEMS: volume+=_finish(root)
        _peridot(s)
    return volume+_finish(root)
