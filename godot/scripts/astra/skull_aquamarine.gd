## Long, clear prisms follow the current of a single fracture. A socket
## gives the opposite view, through the flat basal face into the orbit.
extends "res://scripts/astra/skull_beryl.gd"

const Aqua := preload("res://scripts/astra/aquamarine.gd")
const Roll := Aqua.Roll

func draw(root: Node3D, sites: Array[Site]) -> float:
    var lot := Roll.new(seed_v)
    lot.badges.clear()
    lot.deposit=Roll.Inside.CLEAR
    lot.form=Roll.Form.SOLITAIRE
    lot.fluted=false
    lot.purity=0.76+0.24*lot.purity
    root.set_meta("palette",lot.palette)
    var group := Aqua.Group.new(seed_v,lot,g.integ,true)
    batch=group.glass
    var head: Vector3 = lead.form.axis
    var spin := f(-0.74,0.74)
    sites.sort_custom(func(a: Site,b: Site) -> bool: return priority(a)>priority(b))
    for s in sites:
        var axis := s.axis
        var h := s.h
        var r := s.r
        var turn := s.spin
        if s.region=="vault":
            turn=spin+f(-0.35,0.35)
            if s.main:
                match g.form:
                    "seam":
                        axis=axis.slerp(head,0.54)
                        h*=f(1.05,1.47)
                        r*=0.86
                    "plume":
                        # Leave one clear window in the long crosswise prism.
                        if s==lead.form:
                            var sweep := signf(head.x) if absf(head.x)>0.12 else lot.hand
                            axis=(head+Vector3.RIGHT*sweep*0.27).normalized()
                            h*=1.33
                        else:
                            h*=0.72
                            r*=0.65
                    "twins":
                        axis=axis.slerp(Vector3.UP,0.34)
                        h*=1.14
                        r*=0.79
                    "halo":
                        h*=1.07
                        r*=0.78
            else:
                h*=0.67
                r*=0.73
        elif s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            if delta.length()>0.01: axis=delta.normalized()
            h=delta.length()+r*f(0.42,0.67)
            r*=1.09
        elif s.region=="eye":
            h*=0.72
            r*=0.75
        elif s.region=="tooth":
            r*=0.93
            h*=f(0.70,1.05)
        elif s.region=="maw":
            r*=0.93
            h*=f(0.81,1.03)
        if s.broken: h*=0.49
        var heel := r*0.91
        var foot := s.p-axis*heel
        var first := batch.positions.size()
        if group.gems.size()<MAIN:
            group._grow(foot,axis,h+heel,r,turn,true)
        else:
            if profiles.is_empty():
                for length: float in LENGTHS:
                    var prism := Aqua.Prism.new(rng,lot,Vector3.ZERO,Vector3.UP,length*0.02,
                        0.02,0.0,group.gems.size(),true)
                    profile(prism._hull.growth_faces,prism._hull.planes)
                    group.gems.append(prism)
            var tint := Color(rng.randf(),f(0.04,0.21),0.0,f(0.12,0.60))
            young(foot,axis,h+heel,r,turn,tint,false)
        if s.main: s.pin(batch,first,s.p+axis*h*0.71)
    var mat := Aqua._optics(seed_v,group)
    mat.set_shader_parameter("free_crystal",true)
    batch.finish(root,"Beryl",mat,"crystal")
    return batch.volume()
