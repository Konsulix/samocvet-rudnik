## A silicified root system. Hew the windward side to show the grain,
## then splay the broken ends so their annual rings face the opening.
extends "res://scripts/astra/skull_cove.gd"

const Wood := preload("res://scripts/astra/wood.gd")
const Inlay := preload("res://scripts/astra/skull_inlay.gd")
var tree := Wood.new()
var bank: Array[Inlay] = []
const LENGTH := 3.2

func _timber(steps: int, slant: float, split: float, snap: float, small := false) -> Inlay:
    var timber := Wood.Timber.new(rng.randi(),Vector3.ZERO,Vector3.BACK*LENGTH,1.0)
    timber.steps=steps
    timber.buried=0.31 if small else 0.0
    timber.bias=Vector2(f(-0.25,0.25),slant)
    timber.bend=Vector2(f(-0.24,0.29),f(-0.15,0.11))
    timber.flare=f(0.13,0.29)
    timber.weather=minf(1.0,0.62*timber.weather+g.stage*0.15)
    timber.snap=snap
    if split>0: timber.hew(Vector3.DOWN,split,steps>=30)
    timber.prepare(small)
    var data := timber.arrays()
    var piece := Inlay.new(data[Mesh.ARRAY_VERTEX],data[Mesh.ARRAY_NORMAL],data[Mesh.ARRAY_INDEX],tree.material(timber))
    piece.uv=data[Mesh.ARRAY_TEX_UV]
    piece.uv2=data[Mesh.ARRAY_TEX_UV2]
    piece.colours=data[Mesh.ARRAY_COLOR]
    piece.section=data[Mesh.ARRAY_CUSTOM0]
    bank.append(piece)
    return piece

func _root(foot: Vector3, axes: Basis, r: float, h: float, sink: float, narrow := 1.0) -> Transform3D:
    var b := Basis(axes.x,-axes.z,axes.y).scaled_local(Vector3(r,narrow*r,(h+sink)/LENGTH))
    return Transform3D(b,foot-axes.y*sink)

func draw(root: Node3D, sites: Array[Site]) -> float:
    tree.choose(seed_v)
    tree.opalescent=false
    root.set_meta("palette",Wood.Recipe.KEYS[tree.fossil])
    var main := _timber(55,f(0.52,0.96),f(0.31,0.56),0.03)
    var cross := _timber(34,0.19,0.0,0.0) if g.iris else null
    var limb := _timber(18,0.82,0.48,0.48,true)
    var slat := _timber(12,0.39,0.64,0.76,true)
    var splinter := _timber(7,0.96,0.21,1.37,true)
    tree.root.free()
    var swing := f(-0.54,0.59)
    for s in order(sites,52):
        var axis := s.axis
        var twist := s.spin
        var w := s.r
        var h := s.h
        var part := splinter
        var narrow := 0.81
        if s.region=="vault" and s.main:
            var elder := summit(s)
            part=main if elder else (limb if w>0.046 else slat)
            w*=1.24 if elder else 0.86
            h*=0.91 if elder else 0.64
            narrow=0.97 if elder else 0.74
            twist=swing+f(-0.42,0.42)
            # Turn the end grain up into the light, then split a lengthwise
            # window towards the camera just below the oblique cut.
            axis=(axis+VIEW*(0.39 if elder else 0.16)).normalized()
            match g.form:
                "seam":
                    h*=0.72
                    w*=1.17
                "twins":
                    h*=1.03 if s==lead.form else 0.91
                "plume":
                    h*=1.09
                "halo":
                    twist+=axis.x*0.79
        elif s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            var dir := delta.normalized() if delta.length()>0.001 else axis
            limb.stamp(_root(s.p,facing(dir,s.spin),w,delta.length()+w*0.37,w*0.46))
            var out := (axis+VIEW*0.37).normalized()
            var face := _root(s.focus,facing(out,twist),w*1.41,w*0.57,w*0.75)
            cross.stamp(face,s,s.focus+out*w*0.58)
            continue
        elif s.region=="eye":
            w*=0.77
            h*=0.59
        elif s.region=="tooth" and s.main:
            part=slat
            twist=swing+f(-0.65,0.61)
            w*=0.91
            h*=f(0.72,1.07)
        elif s.region=="maw" and s.main:
            part=slat
            twist=swing+f(-0.42,0.42)
            h*=f(0.48,0.76)
            axis=(axis+Vector3(f(-0.81,0.79),0,0.61)).normalized()
        elif s.main:
            part=limb if w>0.039 else splinter
            h*=0.63
            w*=1.31
        else:
            h*=0.58
            w*=0.87
        if s.broken: h*=0.46
        var axes := facing(axis,twist)
        var seat := _root(s.p,axes,w,h,minf(0.67*w,0.69*h),narrow)
        part.stamp(seat,s,s.p+axis*h*0.86)
        if part==main:
            # The side limb starts in the pith below the hewn window.
            var side := -1.0 if axis.x<0.0 else 1.0
            var fork := (axis+side*axes.x*1.22+axes.z*0.43).normalized()
            var joint := seat*Vector3(0,0,1.42)
            limb.stamp(_root(joint,facing(fork,swing),w*0.48,h*0.54,w*0.31))
            for i in 4:
                var strip := axes*Basis(Vector3.RIGHT,f(-0.73,0.16))*Basis(Vector3.BACK,f(-0.48,0.55))
                slat.stamp(_root(s.p,strip,w*f(0.21,0.39),h*f(0.45,0.98),0.31*w,0.62))
    var volume := 0.0
    for i in bank.size(): volume+=bank[i].finish(root,"Timber%d"%i)
    return volume
