## A vein opens in a banded kidney. Older lobes are rough and rounded,
## the broken front shows their sections. Shorter generations seal the edge.
extends "res://scripts/astra/skull_mineral.gd"

const Stone := preload("res://scripts/astra/malachite.gd")
const Growth := Stone.Growth
const Habit := Growth.Habit
var vein: Growth
var injury: float

# Orient a section across the vault with its long axis following the seam.
func _plane(axis: Vector3, view: Vector3) -> Basis:
    var x := axis.cross(view).normalized()
    if x.length_squared()<0.5: x=axis.cross(Vector3.RIGHT).normalized()
    return Basis(x,axis,x.cross(axis).normalized())

func _open(s: Site, h: float, w: float, turn: float) -> Vector3:
    var axis := s.axis.slerp(Vector3.UP,0.28)
    var frame := _plane(axis,VIEW).rotated(axis,turn)
    var centre := s.p+frame.y*h*0.42
    var thick := maxf(s.r*0.96,w*0.54)
    vein.slab(centre,Vector3(w,h*0.71,thick),frame,vein.hand,52)
    # A rim of smaller lobes rises from the intact back, wrapping the lower
    # edge of the cut and spilling down the sides of the skull.
    for i in 9:
        var a := f(-0.09,0.09)+PI*i/8.0
        var p := centre+frame*(Vector3(w*0.73*cos(a),-h*0.40*sin(a),0.17*thick))
        var b := s.r*f(0.19,0.58)
        vein.nodule(p,Vector3(b,b*f(0.92,1.36),b),10,f(0.21,0.69),Habit.CRUST,0.0,frame)
    return centre+frame.z*0.63*thick+frame.y*h*0.27

func _vault(s: Site) -> Vector3:
    var r := s.r
    var h := s.h
    var axis := s.axis
    var foot := s.p-axis*r*0.31
    var main_peak: bool = s==lead.form
    match g.form:
        "seam":
            if main_peak: return _open(s,maxf(h*1.15,r*3.43),r*1.91,f(-0.23,0.23))
            vein.kidney(s.p,r*1.28,f(0.74,1.32),16,4,injury*f(0.36,0.84))
            return s.p+axis*r
        "plume":
            if main_peak: return _open(s,h*1.04,r*1.67,f(-0.26,0.21))
            axis=axis.slerp(lead.form.axis,0.44)
            h*=0.60
        "twins":
            if h>lead.form.h*0.9:
                var inward := -signf(axis.x)
                var tip := _open(s,h*f(0.93,1.12),r*1.20,inward*f(0.04,0.39))
                var forward := _plane(axis,VIEW)
                var p := s.p-forward.x*inward*r*0.73
                vein._stalagmite(p,axis,h*f(0.44,0.72),r*0.58,14,false,injury)
                var side := (axis+forward.x*inward*0.35).normalized()
                vein._stalagmite(s.p,side,h*f(0.64,0.83),r*0.58,15,false,injury)
                return tip
            h*=1.14
        "halo":
            if main_peak: return _open(s,h*0.97,r*1.61,f(-0.27,0.27))
            h*=0.96
    # Uneven flutes, solid caps and occasional natural fractures. Always
    # use the solid form, including on the underside of an open mouth.
    if h>2.3*r:
        var shock := injury*f(0.19,0.79)
        vein._stalagmite(foot,axis,h,r*1.13,15 if r>0.066 else 10,false,shock)
        if r>0.058:
            var x := s.frame().x
            var bud := foot+x*r*0.86
            vein._stalagmite(bud,(axis+0.12*x).normalized(),h*f(0.37,0.71),r*0.58,9,false,shock)
    vein.kidney(s.p,r*1.24,1.08,12,3,injury*0.51)
    return s.p+axis*h*0.72

func _orbit(s: Site) -> Vector3:
    # A short neck from the displaced inner wall supports a cross-cut at
    # the mouth of the orbit, facing in the original direction of the eye.
    var delta := s.focus-s.p
    var r := s.r
    if delta.length()>r*0.28:
        var axis := delta.normalized()
        vein.nodule(s.p+delta*0.5,Vector3(r*0.96,delta.length()*0.61,r*0.96),
                14,0.24,Habit.CRUST,0.0,Basis(Quaternion(Vector3.UP,axis)))
    var z := (s.axis+VIEW*0.34).normalized()
    var face := Basis(Quaternion(Vector3.BACK,z))*Basis(Vector3.BACK,f(-0.42,0.42))
    var centre := s.focus-z*0.19*r+face.x*r*f(-0.13,0.13)
    var offset := Vector2(f(-0.19,0.19),f(-0.17,0.17))
    var first := vein.shell.uv.size()
    vein.slab(centre,Vector3(1.55,1.39,1.06)*r,face,-1.0 if s.focus.x<0 else 1.0,40)
    for i in range(first,vein.shell.uv.size()): vein.shell.uv[i]+=offset
    return centre+z*r*0.64

# This species uses indexed shells. Their sealed vertices carry the area-
# weighted normals seen in the studio, including those on a fresh fracture.
func _pin(s: Site, first: int, centre: Vector3) -> void:
    var mesh := vein.shell
    var best := -INF
    for i in range(first,mesh.points.size()):
        var n := mesh.normals[i]
        if n.length_squared()<0.9: continue
        var p := mesh.points[i]
        var score := (p-centre).dot(VIEW)*0.84+s.r*n.dot(VIEW)*0.56-p.distance_to(centre)
        if score>best:
            s.hit=[p,n]
            best=score

func draw(root: Node3D, sites: Array[Site]) -> float:
    var palette: int=Stone.roll(seed_v).palette
    root.set_meta("palette",Stone.PALETTES[palette])
    injury=Stone._severity(g.integ)
    vein=Growth.new(seed_v,null,injury)
    for s in sites:
        var first := vein.shell.points.size()
        var centre := s.p
        if s.region=="vault" and s.main:
            centre=_vault(s)
        elif s.focus!=Vector3.ZERO:
            centre=_orbit(s)
        elif s.main and s.region in ["tooth","maw"]:
            var r := s.r*(0.82 if s.region=="tooth" else 0.87)
            var h := s.h*(f(0.73,0.96) if s.region=="tooth" else f(0.89,1.14))
            var shock := 0.91 if s.broken else injury*f(0.21,0.71)
            vein._stalagmite(s.p-s.axis*r*0.38,s.axis,h,r,11,false,shock)
            centre=s.p+s.axis*h*(0.36 if s.broken else 0.68)
        else:
            var r := s.r*f(1.10,1.57)
            var h := r*f(0.66,1.21)
            if s.region=="eye" and s.main: h=s.h*0.46
            if s.region=="joint": r*=1.24
            var level := 11 if s.main else 8
            centre=s.p+s.axis*h*0.29
            vein.nodule(centre,Vector3(r*1.14,h,r*0.90),level,f(0.14,0.57),Habit.CRUST,
                    injury*0.57 if s.main else 0.0,s.frame())
        if s.main: _pin(s,first,centre)
    var shell := vein.shell
    var field := Stone.Field.new(shell.faces,PackedVector3Array(),PackedVector3Array())
    var cuts := "bull" if g.form=="halo" else "eyes"
    var mat := Stone._material(seed_v,{form=cuts,palette=palette},injury,field)
    mat.set_shader_parameter("scale_b",f(0.36,0.56))
    if root.has_meta("survey_crystals"): root.get_meta("survey_crystals").append(shell.faces)
    shell.finish(root,"Malachite",mat)
    return shell.volume
