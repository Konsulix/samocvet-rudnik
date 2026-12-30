## A single cast rises from its pygidium. The paired fans bury their cheeks
## instead, exposing the tapered tail. Smaller casts curl into the sockets.
extends "res://scripts/astra/skull_cove.gd"

const Trilobite := preload("res://scripts/astra/trilobite.gd")
const Inlay := preload("res://scripts/astra/skull_inlay.gd")
const Shell := Trilobite.Shell
var find: Trilobite.Plan
var cuticle: ShaderMaterial
var bank: Array[Inlay] = []

func _animal() -> Shell:
    var skin := Trilobite.Testa.new()
    skin.setup(seed_v,find.wear*0.013)
    var shell := Shell.new()
    shell.configure(skin,rng,true)
    shell.compact=true
    shell.damage=0.16*find.wear+g.stage*0.063
    return shell

func _cast(shell: Shell) -> Inlay:
    var skin := shell.skin
    var piece := Inlay.new(skin.p,skin.n,skin.ix,cuticle)
    piece.colours=skin.c
    bank.append(piece)
    return piece

# The root and the far bearing are both inside the rounded tail shield.
const TAIL := Vector3(0,-0.81,0.038)
func _shield(plate: Inlay, p: Vector3, axes: Basis, r: float, h: float, s: Site=null) -> void:
    var b := Basis(-axes.x,-axes.y,axes.z).scaled_local(Vector3(2.2*r,h*2.85,3.8*r))
    plate.stamp(Transform3D(b,p-b*TAIL),s,p+axes.y*h*0.61)

func draw(root: Node3D, sites: Array[Site]) -> float:
    find=Trilobite.plan(seed_v)
    root.set_meta("palette",Trilobite.LITHOLOGY[find.mineral] if find.mineral else "shale")
    rng.seed=seed_v ^ 0x94a517
    var body := _animal()
    var inverted: bool = g.form=="twins"
    body.thorns=find.thorns or inverted
    body.skin.bend=f(0.13,0.57)
    body.skin.sway=f(-0.066,0.076)
    body.skin.skew=f(-0.071,0.091)
    body.skin.crush=f(0.86,1.08)
    body.sculpt()
    if body.thorns: Trilobite.Growth.spines(body)
    cuticle=Trilobite.material(find.mineral,find.wear,rng)
    cuticle.set_shader_parameter("field_scale",4.35)
    var full := _cast(body)
    var eye := _animal()
    var rolled: Inlay
    if g.iris:
        eye.skin.bend=f(1.37,1.77)
        eye.cheek=0.19
        eye.sculpt()
        rolled=_cast(eye)
    var plate := _animal()
    plate.pygidium(12)
    var fan := _cast(plate)
    var scale_v := _animal()
    scale_v.pygidium(6)
    var small := _cast(scale_v)
    var tilt := f(-0.36,0.39)
    for s in order(sites,34):
        var axis := s.axis
        var twist := s.spin
        var w := s.r
        var h := s.h
        var piece := small
        var flanking: bool = g.form=="halo" and s.region=="vault" and s.main and s.h>lead.form.h*0.58 and s!=lead.form
        if summit(s) or flanking:
            var dir := (axis+Vector3.UP*0.12+Vector3.FORWARD*0.12).normalized()
            var axes := facing(dir,tilt+0.29*axis.x)
            var k := h*0.53
            var breadth := maxf(k*0.81,w*1.95)
            var contact := Vector3(0,-0.92,0.048)
            if flanking:
                # Two smaller carapaces follow the curve of the high rim.
                k*=0.73
                breadth*=0.71
            elif inverted:
                # The cheek buries itself. The tapering tail and its paired
                # spines point up, leaving a gap between the two fans.
                axes*=Basis(Vector3.BACK,PI)
                k*=0.91 if s==lead.form else 0.79
                breadth*=0.79
                contact=Vector3(0,0.91,0.079)
            var b := axes.scaled_local(Vector3(breadth,k,k))
            var seat := s.p-b*body.skin.world(contact)
            full.stamp(Transform3D(b,seat),s,seat+b*Vector3(0,-0.35 if inverted else 0.36,0.25))
            continue
        if s.focus!=Vector3.ZERO:
            var out := (axis+VIEW*0.39).normalized()
            var x := Vector3.UP.cross(out).normalized()
            if x.length_squared()<0.5: x=Vector3.RIGHT
            var turn := Basis(x,out.cross(x).normalized(),out)*Basis(Vector3.BACK,tilt+axis.x*0.58+f(-0.68,0.73))
            var t := Transform3D(turn.scaled(Vector3.ONE*w*1.36),s.focus-out*w*0.11)
            var foot := t*eye.skin.world(Vector3(0,-0.91,0.062))
            var delta := foot-s.p
            var dir := delta.normalized() if delta.length()>0.001 else axis
            _shield(fan,s.p,facing(dir,s.spin),w*0.61,maxf(delta.length(),0.002))
            rolled.stamp(t,s,s.focus+out*w*0.45)
            continue
        if s.main and s.region=="tooth":
            if s.broken: h*=0.45
            var axes := facing(axis,tilt+f(-0.51,0.53))
            _shield(fan,s.p,axes,w*0.86,h*f(0.55,0.71),s)
            continue
        if s.region=="vault" and s.main:
            twist=tilt+f(-0.54,0.62)
            w*=1.13
            h*=0.49
            piece=fan
        elif s.region=="eye":
            w*=0.77
            h*=0.57
        elif s.region=="maw" and s.main:
            twist=tilt+f(-0.55,0.65)
            axis=(axis+Vector3(f(-0.76,0.76),0,0.47)).normalized()
            h*=0.43
            w*=1.21
        elif s.main:
            h*=0.45
            w*=1.16
        else:
            h*=0.43
            w*=0.86
        _shield(piece,s.p,facing(axis,twist),w,h,s)
    var volume := 0.0
    for i in bank.size(): volume+=bank[i].finish(root,"Testa%d"%i)
    return volume
