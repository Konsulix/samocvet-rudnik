## Overlapping sky-blue tablets, with their broad faces roughly parallel
## along one fracture. Turn the cleavage across the fracture at a socket.
extends "res://scripts/astra/skull_cove.gd"

const Celestine := preload("res://scripts/astra/celestine.gd")

func draw(root: Node3D, sites: Array[Site]) -> float:
    var lot := Celestine.Growth.new(seed_v)
    root.set_meta("palette",lot.marks.keys()[0])
    lot.wear=clampf(0.52*lot.wear+0.12*g.stage,0.04,0.91)
    var slant := f(-0.49,0.49)
    var head: Vector3 = lead.form.axis
    for s in order(sites,68):
        var axis := s.axis
        var twist := s.spin
        var w := s.r
        var h := s.h
        var depth := f(0.39,0.75)
        if s.region=="vault" and s.main:
            twist=slant+f(-0.32,0.32)
            match g.form:
                "seam":
                    axis=axis.slerp(head,0.48)
                    twist+=0.57
                    w*=1.32
                "twins":
                    axis=axis.slerp(Vector3.UP,0.22)
                    w*=1.12
                "halo":
                    twist+=axis.x*0.72
                    w*=1.23
                    depth*=0.76
                "plume":
                    h*=1.13 if s==lead.form else 0.79
                    w*=1.42 if s==lead.form else 0.88
        elif s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            if delta.length()>0.008: axis=delta.normalized()
            twist=slant+0.62*s.axis.x
            h=delta.length()+w*0.62
            w*=0.86
            depth=0.72
        elif s.region=="eye":
            w*=0.83
            h*=0.72
        elif s.region=="tooth":
            twist=slant+f(-0.35,0.35)
            depth=0.76
            w*=0.86
            h*=f(0.80,1.0)
        elif s.region=="maw":
            # A transverse pocket, clear of the line of the beast's teeth.
            twist=slant+f(-0.49,0.51)
            axis=(axis+Vector3(f(-0.61,0.67),0,0.62)).normalized()
            h*=0.72
            w*=1.16
        elif not s.main:
            w*=0.87
            h*=0.72
        if s.broken: h*=0.38
        var sink := 0.77*w
        var frame := facing(axis,twist)
        var tablet := lot._put(s.p+axis*((h-sink)*0.5),frame,w,depth,h+sink)
        if s.main: s.hit=tablet.pin(0,0.38)
        if s.focus!=Vector3.ZERO:
            # The heels of a small wind rose meet inside the ocular tablet.
            var hub := s.focus-axis*w*0.24
            var plane := facing(s.axis,slant)
            for i in 7:
                var radial := plane.x.rotated(s.axis,(i+f(-0.09,0.09))*TAU/7.0)
                var d := (radial+s.axis*f(0.26,0.67)).normalized()
                var reach := w*f(0.97,1.43)
                lot._put(hub+d*reach*0.38,facing(d,0.53,s.axis),w*f(0.31,0.49),0.52,reach*1.41)
        if s.main and s.region=="vault" and (w>0.077 or summit(s)):
            # One or two thinner leaves of the same book. The heels cross
            # inside the broken bone, while the top edges separate.
            for j in (2 if s==lead.form else 1):
                var sign_z := 1.0 if j==0 else -1.0
                var leaf := frame*Basis(Vector3.RIGHT,sign_z*f(0.27,0.59))
                var half := w*f(0.55,0.81)
                var reach := h*f(0.46,0.79)
                lot._put(s.p+leaf.y*((reach-half)*0.5),leaf,half,depth*0.71,reach+half)
    Celestine._optics(root,lot,batch)
    return batch.volume()
