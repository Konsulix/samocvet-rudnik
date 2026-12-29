## Successive runs of resin seal the split. The same flow thickens in
## the orbits and hangs, narrow neck uppermost, under a jaw or brow.
extends "res://scripts/astra/skull_cove.gd"

const Amber := preload("res://scripts/astra/amber.gd")
const Inlay := preload("res://scripts/astra/skull_inlay.gd")
var bank: Array[Inlay] = []
var plan: Dictionary

func _cast(edge: int, habit: int, primary := false) -> Inlay:
    var cut := plan.duplicate()
    cut.habit=habit
    cut.life=Amber.Life.CLEAR
    if not primary:
        cut.twin=false
        cut.form_seed=rng.randi()
    var shell := Amber.Shell.new(cut)
    # Pose comes from the socket. Keep the unrotated nodule and its own
    # radial sampling chart together when several drops share one mesh.
    shell.pose=Basis.IDENTITY
    var data := shell.surface(edge+1)
    var resin := Amber._resin(shell,cut)
    resin.set_shader_parameter("on_bone",true)
    resin.set_shader_parameter("shell_span",0.5*edge/(edge+1))
    resin.set_shader_parameter("boundary",shell.boundary)
    if primary: Amber.Motes.new().populate(cut,shell,resin,true)
    var piece := Inlay.new(data[Mesh.ARRAY_VERTEX],data[Mesh.ARRAY_NORMAL],data[Mesh.ARRAY_INDEX],resin)
    piece.optical=true
    piece.measure()
    bank.append(piece)
    return piece

# Small pendants have their thin tail at the attachment and the rounded
# end below it. Place the measured tip through the wall, even on a slope.
func _drop(run: Inlay, p: Vector3, width: float, length: float, axis: Vector3, s: Site=null) -> void:
    var up := -axis
    var sink := 0.63*width
    var scale_v := (length+sink)/(run.high-run.low)
    var pose := facing(up,f(-1.16,1.08)).scaled_local(Vector3(width,scale_v,width))
    var seat := Transform3D(pose,p+up*(sink-scale_v*run.high))
    run.stamp(seat,s,p+axis*length*0.68)

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan=Amber.recipe(seed_v)
    root.set_meta("palette",Amber.Hue.keys()[plan.hue])
    var main := _cast(32,plan.habit,true)
    var vein := _cast(16,Amber.Habit.SHARD)
    var flow := _cast(10,Amber.Habit.RUN)
    var pool := _cast(14,Amber.Habit.PEBBLE)
    var grit := _cast(6,Amber.Habit.POCKET)
    var lean := f(-0.54,0.42)
    for s in order(sites,60):
        var axis := s.axis
        var twist := s.spin
        var w := s.r
        var h := s.h
        var part := grit
        if s.region=="vault" and s.main:
            var primary := summit(s)
            part=main if primary else (vein if w>0.056 else flow)
            twist=lean+f(-0.44,0.38)
            h*=0.89 if primary else 0.61
            w*=1.24 if primary else 1.06
            match g.form:
                "seam":
                    h*=0.74
                    w*=1.19
                    axis=axis.slerp(lead.form.axis,0.42)
                "twins":
                    h*=1.11 if s==lead.form else 0.94
                    axis=axis.slerp(Vector3.UP,0.27)
                "plume":
                    h*=1.12 if primary else 0.86
                "halo":
                    twist+=axis.x*0.55
                    w*=1.19
        elif s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            var dir := delta.normalized() if delta.length()>0.001 else axis
            flow.stamp(flow.rise(s.p,facing(dir,s.spin),w*1.52,w*1.59,delta.length()+w*0.33,w*0.55))
            var lens := facing(axis,lean+f(-0.49,0.66))
            var seat := Basis(lens.x,-lens.z,axis)
            var window := Transform3D(seat.scaled_local(Vector3(0.94,1.44,1.35)*w),s.focus)
            vein.stamp(window,s,s.focus+axis*w*0.72)
            # A tear wells out of the lower edge of the fractured pocket.
            var lip := window*Vector3(f(-0.29,0.27),-0.18,0.21)
            _drop(flow,lip,w*f(0.54,0.79),w*f(1.39,1.94),(Vector3.DOWN+axis*0.48).normalized())
            continue
        elif s.region=="eye":
            # Low pools spread across the lip before the resin beads up.
            if s.main:
                var rim := facing(axis,twist)*Basis(Vector3.RIGHT,0.73)
                grit.stamp(grit.rise(s.p,rim,w*1.35,w*0.88,h*0.32,w*0.57))
            w*=1.18
            h*=0.58
        elif s.region=="tooth" and s.main:
            part=flow
            w*=1.46
            if s.broken: h*=0.42
            h*=f(0.73,1.03)
            if axis.y<0:
                _drop(flow,s.p,w,h,axis,s)
                continue
        elif s.region=="maw" and s.main:
            if axis.y<0:
                _drop(flow,s.p,w*1.45,h*f(0.55,0.98),axis.slerp(Vector3.DOWN,0.65),s)
                continue
            part=pool
            w*=1.22
            h*=0.43
        elif s.main:
            part=flow if w>0.032 else grit
            w*=1.28
            h*=0.46
        else:
            h*=0.42
            w*=0.95
        var axes := facing(axis,twist)
        var rise := part.rise(s.p,axes,w,w*1.12,h,minf(0.63*w,h*0.74))
        part.stamp(rise,s,s.p+axis*h*0.67)
        if part==main or part==vein:
            var turn := axes*Basis(Vector3.RIGHT,f(0.36,0.95))
            flow.stamp(flow.rise(s.p,turn,w*1.12,w,h*f(0.53,0.92),0.38*w))
            # The bead starts inside the outer shoulder of the tall run.
            var start := rise*Vector3(0,0.09,0.21)
            _drop(flow,start,w*0.71,h*f(0.47,0.81),(Vector3.DOWN+axes.z*0.48).normalized())
    var volume := 0.0
    for i in bank.size(): volume+=bank[i].finish(root,"Resin%d"%i)
    return volume
