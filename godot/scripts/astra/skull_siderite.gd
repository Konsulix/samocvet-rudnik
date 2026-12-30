## Bent rhombs. Each plate passes through the scan vertex or a point
## inside a preceding saddle, even when the bend changes direction.
extends "res://scripts/astra/skull_proval.gd"

const Ore := preload("res://scripts/astra/siderite.gd")
const Habit := Ore.Habit
var vein := Ore.new()
var turn: float
var width: float

func _plate(foot: Vector3, b: Basis, size: Vector3, curl: float, shift: float,
        detail: int, rise := 0.0) -> Habit:
    var gem := Habit.new(vein.cutter,foot,b,size,size.y*curl,vein.iron+shift,
            vein.rough+g.stage*0.08+f(-0.15,0.07),detail)
    # Anchor in the curved midplane, not the plane of the unbent cleavage.
    gem.center += foot-gem.point(Vector3(-rise,-rise,0))
    vein.crystals.append(gem)
    gem.emit(batch,vein.cutter,minf(222.0,vein.crystals.size())/255.0)
    return gem

func _crown(s: Site) -> Vector3:
    var peak: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
    var h := s.h*0.62
    var w := s.r*width
    var twist := turn+f(-0.25,0.25)
    var curl := f(0.18,0.38)
    match g.form:
        "seam":
            h *= 1.17 if peak else 0.76
            w *= 1.11
        "plume":
            twist += 0.20*s.spin
            w *= 1.24 if peak else 0.93
        "twins":
            twist *= signf(s.axis.x)
            w *= 1.14 if peak else 0.89
        "halo":
            twist += s.axis.x*0.44
            w *= 1.23 if peak else 0.81
    var face := blade(s.axis,twist)
    var big := _plate(s.p,face,Vector3(w,h,w*f(0.34,0.51)),curl,f(-0.11,0.07),5 if peak else 2,0.68)
    # Step back down the ridge. Torn ledges on a large face give way to a
    # short opposing fan, its first edge buried in the large plate.
    if peak or s.h>0.29:
        for i in (3 if peak else 1):
            var side := vein.hand*(-1.0 if i%2 else 1.0)
            var root := big.point(Vector3(-0.23+0.19*side,-0.23-0.19*side,0.16))
            var b := face*Basis(Vector3.BACK,-side*f(0.37,0.99))*Basis(Vector3.UP,-side*0.53)
            var k := f(0.38,0.66)
            _plate(root,b,Vector3(w*f(0.74,1.16),h*f(0.71,1.13),w*0.38)*k,-curl,f(-0.19,0.16),2,0.52)
    return big.pin(Vector2(0.37,0.37))[0]

func _rose(s: Site) -> Vector3:
    var front := socket(s)
    var delta := s.focus-s.p
    var axis := delta.normalized() if delta.length()>0.0001 else s.axis
    var r := s.r
    var stem := maxf(delta.length()*0.82,r*0.67)
    var reach := delta.length()/(2.0*stem)
    var core := _plate(s.p,blade(axis,s.spin),Vector3(r*1.05,stem,r*0.75),
            0.04,0.15,2,reach)
    var hub := core.point(Vector3(reach,reach,0.0))
    var spin := f(-0.3,0.3)
    for i in 7:
        var a := spin+(i+f(-0.16,0.16))*TAU/7.0
        var face := front*Basis(Vector3.BACK,a)*Basis(Vector3.RIGHT,f(-0.19,0.24))*Basis(Vector3.UP,0.4)
        _plate(hub,face,r*Vector3(f(0.40,0.59),f(0.72,0.89),0.19),f(0.22,0.38),f(-0.11,0.18),2,0.71)
    var bud := _plate(hub,front*Basis(Vector3.BACK,spin+0.61),r*Vector3(0.63,0.73,0.63),-0.17,-0.26,3)
    return bud.pin(Vector2.ZERO)[0]

func draw(root: Node3D, sites: Array[Site]) -> float:
    vein.prepare(seed_v)
    root.set_meta("palette",vein.palette)
    turn = f(0.10,0.58)*vein.hand
    width = f(1.17,1.79) if vein.composition!="comb" else f(0.91,1.17)
    for s in select_sites(sites,88):
        var first := batch.positions.size()
        var aim := s.p
        if s.main and s.region=="vault":
            aim = _crown(s)
        elif s.focus!=Vector3.ZERO:
            aim = _rose(s)
        elif s.main and s.region=="tooth":
            var b := blade(s.axis,f(-0.65,0.65))
            var h := s.h*(0.29 if s.broken else f(0.49,0.62))
            var gem := _plate(s.p,b,Vector3(s.r*0.91,h,s.r*0.63),f(-0.14,0.09),f(-0.16,0.19),2,0.62)
            aim = gem.point(Vector3(0.17,0.17,1))
        else:
            var h := s.r*f(0.94,1.62)
            var b := s.frame() if s.region!="joint" else blade(s.axis,turn+s.spin*0.32)
            if s.main and s.region in ["horn","joint"]: h = s.h*0.57
            var gem := _plate(s.p,b,Vector3(h*f(0.57,0.96),h,h*f(0.26,0.54)),
                    f(-0.24,0.26),f(-0.19,0.26),1,f(0.16,0.57))
            aim = gem.center
        if s.main: s.pin(batch,first,aim)
    vein.large = vein.crystals.size()
    var mat := vein.material()
    # No planar rock behind these crystals. A zero-coverage height map
    # leaves the other saddles visible through the skin from both sides.
    mat.set_shader_parameter("span",2.0)
    mat.set_shader_parameter("to_bed",Basis.IDENTITY)
    mat.set_shader_parameter("host",ImageTexture.create_from_image(Image.create_empty(1,1,false,Image.FORMAT_RGBA8)))
    batch.finish(root,"Siderite",mat,"crystal")
    return batch.volume()
