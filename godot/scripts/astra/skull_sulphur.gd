## Sulphur. Broad, two-ended rhombs break through a crust of younger
## sulphur. The reverse pyramid is sunk through the edge of the fault.
extends "res://scripts/astra/skull_fire.gd"

const Sulphur := preload("res://scripts/astra/sulphur.gd")
const Growth := Sulphur.Growth
var bed: Growth
var bloom := Sulphur.Seeds.new()
var turn: float

func _crystal(s: Site) -> void:
    var axis := outward(s)
    var width := s.r
    var height := s.h
    var twist := f(-0.74,0.74)
    var crown := s.region=="vault"
    var window: bool = s==lead.form and bed.hopper
    if crown:
        width*=1.44 if g.form!="halo" else 1.31
        if s==lead.form: width*=1.13
        twist=turn+axis.x*0.52+f(-0.35,0.35)
        if g.form=="seam": axis=axis.slerp(lead.form.axis,0.32)
        if window: twist=0.16
    elif s.focus!=Vector3.ZERO:
        width*=1.36
        height=s.p.distance_to(s.focus)+width*0.58
    elif s.region=="tooth":
        width*=f(0.94,1.10)
        height*=0.48 if s.broken else f(0.88,1.05)
    else:
        width*=1.18
        height*=0.85
    # Size the long axis in units of the equator. Use the actual lower
    # intersection after cleavage, even for the teeth pointing down.
    var rise := clampf((height/width*0.62-bed.plump)/bed.aspect,0.73,2.01)
    var gem := bed.cut(s.p,facing(axis,twist),width,rise,window)
    if s==lead.form: bed.hero=gem
    var down := s.p.distance_to(gem.surface(-axis)[0])
    var up := s.p.distance_to(gem.surface(axis)[0])
    gem.at+=axis*clampf(height-up,down*0.26,down*0.73)
    if window: s.hit=gem.hopper_lip()
    else: s.hit=gem.surface(VIEW+axis*0.38)
    # A fringe grows from the same waist. Its centres remain inside the
    # parent, including when a cleavage has taken away the near face.
    if crown or s.focus!=Vector3.ZERO:
        for i in (6 if crown else 4):
            var d := (gem.frame.x.rotated(axis,i*2.4)-axis*f(0.3,1.47)).normalized()
            var q: Vector3 = gem.at.lerp(gem.surface(d)[0],0.87)
            var lean := (axis+d*0.65).normalized()
            bloom._grain(q,width*f(0.17,0.39),lean,f(0.67,1.0),rng.randf())

func draw(root: Node3D, sites: Array[Site]) -> float:
    var deposit := Sulphur.new()
    bed=Growth.new(seed_v)
    if bed.form>=Growth.Form.COIL: bed.form=Growth.Form.MONARCH
    bed.badges.clear()
    deposit.growth=bed
    bed.damage=clampf(bed.damage*0.28+0.18*g.stage,0.0,1.0)
    turn=f(-0.72,0.72)
    bloom.rng.seed=seed_v ^ 0x95764ac
    root.set_meta("palette",Growth.SHADES[bed.shade])
    # At most 18 large rhombs, both irises and 28 human teeth fit the
    # 48 optical slots. Every lesser crystal uses the species' seed pass.
    for s in sites:
        if s.main and (s.region in ["vault","tooth"] or s.focus!=Vector3.ZERO):
            _crystal(s)
            continue
        var first := bloom.young.positions.size()
        var r := s.r*f(1.05,1.43)
        var at := s.p+s.axis*r*f(0.17,0.55)
        bloom._grain(at,r,s.axis,f(0.63,1.0),rng.randf())
        if s.main: s.pin(bloom.young,first,at)
    deposit._glass(root,null,Transform3D.IDENTITY,null,0,true)
    bloom.finish(root,bed)
    return deposit.brass.volume()+bloom.young.volume()
