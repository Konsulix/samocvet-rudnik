## Azurite. The split in the vault exposes a book of monoclinic plates.
## Confined to a socket, the same lamellae turn outward around a short bud.
extends "res://scripts/astra/skull_mineral.gd"

const Azurite := preload("res://scripts/astra/azurite.gd")
const Blades := Azurite.Blades
var pack: Blades

func _bud(s: Site, home: Vector3, axis: Vector3, radius: float, count: int) -> void:
    var u := Basis(Quaternion(Vector3.UP,axis)).x
    for i in count:
        var v := u.rotated(axis,s.spin+(i+f(-0.15,0.15))*TAU/count)
        var dir := (v+axis*f(0.35,1.42)).normalized()
        var frame := Azurite.Clusters.radial(dir,axis,0.44+f(-0.36,0.31))
        var w := f(0.26,0.45)*radius
        pack.tablet(home-dir*radius*0.40,frame,radius*f(1.16,1.61),w,w*f(0.33,0.58),0.23)

func draw(root: Node3D, sites: Array[Site]) -> float:
    var shade: String = Azurite._roll(seed_v).palette
    root.set_meta("palette",shade)
    pack = Blades.new(seed_v,{},g.integ,shade)
    var tilt := f(-0.6,0.6)
    var wind: Vector3 = lead.form.axis
    for s in sites:
        var first := pack.mesh.positions.size()
        var axis := s.axis
        var h := s.h
        var w := s.r
        var depth := f(0.39,0.68)
        var frame := s.frame()
        var impact := 0.0
        if s.region=="vault" and s.main:
            var turn := tilt+f(-0.24,0.24)
            match g.form:
                "seam":
                    # Small overlapping plates run along the brow like leaves in a book.
                    axis=axis.slerp(wind,0.37)
                    w*=1.24
                    turn+=0.68
                "twins":
                    h*=0.75
                    if w>0.085: _bud(s,s.p+axis*w*0.43,axis,w*1.35,7)
                "halo":
                    depth*=0.71
                    turn+=axis.x*0.64
                    w*=1.21
                "plume":
                    h*=1.12
                    turn+=0.45*axis.z
            if axis.cross(VIEW).length_squared()>0.001: frame=Azurite.Clusters.radial(axis,VIEW,turn)
            impact=1.0 if s==lead.form else f(0.16,0.61)
        elif s.region=="eye" and s.main:
            if s.focus!=Vector3.ZERO:
                # The bud remains connected to the orbital wall through a full blade.
                var span := s.focus-s.p
                if span.length()>0.01: axis=span.normalized()
                frame=Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,s.spin)
                h=span.length()+0.58*w
                _bud(s,s.focus-axis*w*0.23,s.axis,w*1.12,9)
            w*=0.81
        elif s.region=="tooth":
            frame=Azurite.Clusters.radial(axis,VIEW,f(-0.91,0.91))
            depth=0.76
            w*=f(0.65,0.88)
            h*=f(0.74,1.04)
        elif s.region=="maw":
            h*=f(0.77,1.06)
        elif not s.main:
            h*=0.76
        if s.broken: h*=0.45
        var sink := 0.72*w
        var foot := s.p-axis*sink
        if s.main and (s.region in ["vault","tooth","maw"] or s.r>0.032):
            pack.tablet(foot,frame,h+sink,w,w*depth,impact)
            # Later books share the heel but break off at unequal heights.
            if s.region=="vault" and w>0.061:
                for side: float in [-1.0,1.0]:
                    var page := frame*Basis(Vector3.RIGHT,side*f(0.13,0.39))
                    var bud := foot+frame.z*depth*w*side*0.66
                    pack.tablet(bud,page,sink+h*f(0.42,0.83),w*f(0.53,0.89),w*0.26,impact*0.46)
        else:
            pack.grain(foot,frame,h+sink,w,w*depth)
        if s.main: s.pin(pack.mesh,first,s.p+axis*h*0.61)
    var glass := pack.material(Vector3.UP,{}, {})
    glass.set_shader_parameter("unit_size",0.30)
    glass.set_shader_parameter("on_bone",true)
    pack.mesh.finish(root,"Azurite",glass,"crystal")
    return pack.mesh.volume()
