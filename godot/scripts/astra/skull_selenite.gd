## Selenite. A swallowtail opens above the worn lip, two opposite
## oblique terminations rising from the same point in the fracture.
extends "res://scripts/astra/skull_cove.gd"

const Selenite := preload("res://scripts/astra/selenite.gd")
var lot := Selenite.new()

func _blade(p: Vector3, axes: Basis, r: float, h: float, depth: float, rake: float) -> void:
    var heel := r*0.52
    var blade := Selenite.Blade.new(p-axes.y*heel,axes,2*r,maxf(h,1.26*r)+heel,depth,rake,rng,lot.haze,lot.age)
    blade.emit(batch,lot.blades.size())
    lot.blades.append(blade)

func draw(root: Node3D, sites: Array[Site]) -> float:
    lot.choose(seed_v)
    root.set_meta("palette",Selenite.VARIETIES[lot.tint])
    lot.age=0.52*lot.age+0.14*g.stage
    var twist := f(-0.45,0.44)
    var head: Vector3 = lead.form.axis
    for s in order(sites,57):
        var axis := s.axis
        var h := s.h
        var w := s.r
        var depth := f(0.27,0.53)
        var pitch := s.spin
        var edge := lot.hand*f(0.41,0.92)
        var paired := false
        if s.region=="vault" and s.main:
            pitch=twist+f(-0.36,0.38)
            edge=(-1.0 if s.axis.x<0 else 1.0)*f(0.73,1.12)
            paired=summit(s)
            match g.form:
                "plume":
                    h*=1.24 if paired else 0.84
                    w*=1.06 if paired else 0.73
                "twins":
                    axis=axis.slerp(Vector3.UP,0.25)
                    w*=0.86
                    h*=1.19
                "seam":
                    axis=axis.slerp(head,0.37)
                    h*=1.07
                    pitch+=0.71
                "halo":
                    pitch+=0.64*axis.x
                    w*=0.94
                    h*=1.12
        elif s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            if delta.length()>0.006: axis=delta.normalized()
            pitch=twist
            depth=0.65
            w*=0.96
            h=delta.length()+w*0.92
        elif s.region=="eye":
            w*=0.81
            h*=0.78
        elif s.region=="tooth":
            pitch=twist+f(-0.58,0.63)
            w*=0.89
            depth=0.69
            h*=f(0.78,1.03)
            edge*=0.77
        elif s.region=="maw":
            axis=(axis+Vector3(f(-0.92,0.96),0,0.51)).normalized()
            pitch=twist+f(-0.64,0.68)
            h*=0.78
        elif s.region=="bill":
            h*=0.85
            w*=0.88
        elif not s.main:
            h*=0.65
            w*=0.76
        if s.broken: h*=0.4
        var axes := facing(axis,pitch)
        var first := batch.positions.size()
        _blade(s.p,axes,w,h,depth,edge)
        if s.main: s.pin(batch,first,s.p+axis*h*0.67)
        if paired:
            var tail := axes*Basis(Vector3.BACK,signf(edge)*f(0.48,0.79))*Basis(Vector3.UP,f(-0.42,0.43))
            _blade(s.p,tail,w*f(0.68,0.94),h*f(0.74,0.95),depth*0.84,-edge)
        if s.focus!=Vector3.ZERO:
            # Thin flakes turn like the pages of a book on a common spine.
            var fan := facing(s.axis,twist)
            var hub := s.focus-axis*w*0.23
            for i in 9:
                var ray := fan.x.rotated(s.axis,(i+f(-0.12,0.12))*TAU/9.0)
                var d := (ray+s.axis*f(0.34,0.91)).normalized()
                _blade(hub,facing(d,0.71,s.axis),w*f(0.31,0.51),w*f(1.11,1.64),0.31,lot.hand*0.58)
    var glass := lot.material()
    glass.set_shader_parameter("on_bone",true)
    batch.finish(root,"Gypsum",glass,"crystal")
    return batch.volume()
