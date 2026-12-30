## Aragonite. Veins of cyclic twins open into sprays of silk. The
## radial centres sit inside a solid prism rooted in the socket wall.
extends "res://scripts/astra/skull_fire.gd"

const Aragonite := preload("res://scripts/astra/aragonite.gd")
const Prism := Aragonite.Prism
var pack: Prism

func _spray(base: Vector3, pole: Vector3, width: float, length: float, spin: float, count: int, spread: float) -> void:
    var frame := facing(pole,spin)
    for i in count:
        var v := frame.x.rotated(pole,i*2.4+f(-0.15,0.15))
        var k := sqrt((i+0.5)/count)
        var axis := (pole+v*spread*k).normalized()
        var r := width*f(0.083,0.228)
        var h := length*f(0.57,1.14)*(1.13-0.42*k)
        var kind := Prism.HAIR if i%3!=1 else Prism.LANCE
        pack.grow(base-axis*r*0.68,axis,h+r*0.68,r,spin+f(-0.6,0.6),kind,0.47)

func _star(s: Site, axis: Vector3, h: float, r: float) -> void:
    # A fracture exposes a sector of the radial twin. Stagger the
    # starts along its axis, keeping every fibre inside the parent.
    var u := facing(s.axis,s.spin).x
    var count := rng.randi_range(10,15)
    var arc := f(3.75,5.61)
    for i in count:
        var base := s.p+axis*h*f(0.47,0.82)
        var t := (i+f(-0.28,0.28))/count
        var ray := u.rotated(s.axis,arc*(t-0.5))
        var dir := (ray+s.axis*f(0.11,0.96)).normalized()
        var w := r*f(0.13,0.39)
        var length := r*f(1.39,2.29)*(0.65+0.52*sin(PI*t))
        pack.grow(base-dir*w*0.6,dir,length,w,s.spin+i,Prism.SPAR,0.24)
    _spray(s.p+axis*h*0.68,(s.axis+u*0.58).normalized(),r,r*1.81,s.spin,13,1.14)

func draw(root: Node3D, sites: Array[Site]) -> float:
    var deposit := Aragonite.new()
    var choice := Aragonite.roll(seed_v,deposit.rng)
    deposit.tone=choice.tone
    deposit.zoned=choice.genes.has("zoned")
    root.set_meta("palette",Aragonite.IDS[deposit.tone])
    pack=Prism.new(seed_v)
    pack.damage=pack.damage*0.39+g.stage*0.18
    var fan: bool = choice.form in ["fan","crest"]
    var lean := f(0.18,0.55)
    for s in sites:
        var axis := outward(s)
        var r := s.r
        var h := s.h
        var kind := Prism.SPAR
        var vault := s.main and s.region=="vault"
        var pupil := s.focus!=Vector3.ZERO
        if vault:
            if g.form in ["seam","plume"]: axis=axis.slerp(lead.form.axis,lean)
            r*=0.69 if fan else 0.94
            if s==lead.form: r*=1.24
            if g.form=="halo": r*=0.88
            h*=0.91
            kind=Prism.TWIN
        elif pupil:
            h=s.p.distance_to(s.focus)+s.r*0.50
            r*=0.77
            kind=Prism.TWIN
        elif s.region=="tooth":
            r*=f(0.74,0.93)
            h*=0.46 if s.broken else f(0.79,1.03)
            if s.main: kind=Prism.TWIN
        elif not s.main or s.region=="eye":
            r*=f(0.54,0.98)
            kind=Prism.LANCE if fan or rng.randf()<0.45 else Prism.SPAR
        var first := pack.glass.positions.size()
        var sink := 0.69*r
        pack.grow(s.p-axis*sink,axis,h+sink,r,s.spin,kind,0.07 if s.main else 0.57)
        if s.main: s.pin(pack.glass,first,s.p+axis*h*0.67)
        if pupil:
            _star(s,axis,h,r)
        elif vault and h>0.10:
            # Fibres pierce the edge of a sheaf at different heights.
            var spread := f(0.36,0.65) if fan else f(0.31,0.48)
            _spray(s.p+axis*h*0.14,axis,r,h*(1.24 if fan else 0.81),s.spin,19 if fan else 8,spread)
            for i in 4:
                var spoke := facing(axis,s.spin+i*1.61).x
                var dir := (axis+spoke*f(0.11,0.52)).normalized()
                pack.grow(s.p+spoke*r*0.51-axis*r*0.24,dir,h*f(0.45,0.88)+r*0.24,r*f(0.27,0.52),s.spin,Prism.SPAR,0.23)
        elif s.main and s.region in ["horn","joint"] and r>0.027:
            _spray(s.p,axis,r,h*1.1,s.spin,6,0.75)
    pack.finish(root,deposit._material())
    return pack.glass.volume()
