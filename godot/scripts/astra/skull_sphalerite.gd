## Zinc blende. Its polar faces grow at unequal rates. Seat a point on
## the actual axis of the clipped solid and scale that chord to the site.
extends "res://scripts/astra/skull_proval.gd"

const Ore := preload("res://scripts/astra/sphalerite.gd")
const Grain := Ore.Grain
var vein := Ore.new()
var turn: float
var flat: bool

func _grow(at: Vector3, axis: Vector3, spin: float, size: float, length: float,
        lift: float, full: bool, pole: float) -> Grain:
    var id := vein.gems.size()
    var small := not full or id>=24
    var tone := f(0.03,0.42) if vein.colour==3 else f(0.14,0.78)
    var gem := Grain.new(rng.randi(),at,Grain.orient(axis,spin),size,1.0,
            pole,vein.weather,tone,small)
    var base := gem.reach(-axis)*lift
    gem.stretch = length/(base+gem.reach(axis))
    gem.center = at+axis*base*gem.stretch
    if small:
        if vein.bud_roots.size()<8 and size>0.042:
            var q := gem.center
            vein.bud_roots.append(Vector4(q.x,q.y,q.z,gem.scale*0.94))
    else: vein.gems.append(gem)
    gem.emit(batch,24 if small else id,small)
    return gem

func _twins(s: Site) -> Grain:
    var peak: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
    var r := s.r*f(1.62,1.99)
    var h := s.h
    var spin := turn+f(-0.19,0.19)
    var axis := s.axis
    match g.form:
        "seam":
            h *= 1.03 if peak else 0.66
        "twins":
            spin *= signf(axis.x)
            r *= 1.12 if peak else 0.91
        "halo":
            spin += 0.60*axis.x
            r *= 1.12 if peak else 0.89
        "plume":
            axis = axis.slerp(lead.form.axis,0.35)
            h *= 1.17 if peak else 0.92
    # (111) contact twins share a polar axis, with alternate generations
    # rotated by 60 degrees. The last, least buried tip carries the badge.
    var n := 1
    if h>r*1.83: n=2
    if flat and h>r*0.97: n=4 if peak else 3
    var at := s.p
    var gem: Grain
    for i in n:
        var end := i==n-1
        var span := h-axis.dot(at-s.p)
        var k := f(0.86,1.12) if not end or n==1 else f(0.69,0.92)
        var rise := span if end else h*(1.56/n)
        var twist := spin+(PI/3.0 if i%2 else 0.0)+f(-0.066,0.066)
        gem = _grow(at,axis,twist,r*k,rise,0.65,end or peak or h>0.31,f(0.51,0.93))
        if not end:
            at = gem.center+axis*gem.reach(axis)*0.46
    # A second nucleus is embedded in the old foot, not under its free tip.
    if peak or h>0.33:
        var b := blade(axis,turn)
        for side: float in [-1.0,1.0]:
            var y := (axis+b.x*side*f(0.47,1.04)+b.z*0.22).normalized()
            _grow(s.p,y,spin+side*0.58,r*f(0.47,0.74),h*f(0.37,0.67),0.71,peak,f(0.49,0.88))
    return gem

func _eye(s: Site) -> Grain:
    var delta := s.focus-s.p
    var axis := delta.normalized() if delta.length()>0.0001 else s.axis
    var r := s.r
    _grow(s.p,axis,s.spin,r*1.18,maxf(r,delta.length()+0.26*r),0.53,false,0.38)
    var b := socket(s)
    var y := (b.z+b.y*0.41+b.x*vein.hand*0.28).normalized()
    var gem := _grow(s.focus,y,s.spin,r*1.91,r*1.09,0.11,true,0.68)
    for i in 5:
        var a := TAU*(i+f(-0.22,0.22))/5
        var ray := (b.x*cos(a)+b.y*sin(a)+b.z*0.19).normalized()
        var at := gem.center+ray*gem.reach(ray)*0.65
        _grow(at,ray,s.spin+i*1.047,r*f(0.53,0.82),r*f(0.62,0.97),0.69,false,0.74)
    return gem

func draw(root: Node3D, sites: Array[Site]) -> float:
    vein.roll(seed_v)
    root.set_meta("palette",Ore.COLOURS[vein.colour])
    root.set_meta("glow",Ore.GLOW[vein.colour])
    turn = f(-1.3,1.3)
    flat = vein.form in [1,4]
    vein.form = 0
    vein.with_bands = false
    vein.weather = vein.weather*0.76+g.stage*0.085
    for s in select_sites(sites,88):
        var gem: Grain
        if s.main and s.region=="vault":
            gem = _twins(s)
        elif s.focus!=Vector3.ZERO:
            gem = _eye(s)
        elif s.main and s.region=="tooth":
            var h := s.h*(0.42 if s.broken else f(0.69,1.03))
            var polar := f(0.19,0.44) if s.broken else f(0.47,0.98)
            gem = _grow(s.p,s.axis,s.spin,s.r*f(1.21,1.55),h,0.57,true,polar)
        else:
            var h := s.h*f(0.42,0.78)
            if s.region=="joint" or s.region=="horn": h*=1.24
            gem = _grow(s.p,s.axis,s.spin,s.r*f(1.29,1.76),h,0.49,false,f(0.19,0.92))
        if s.main: s.hit=gem.pin()
    vein.bud_roots.resize(8)
    batch.finish(root,"Sphalerite",vein._material(),"crystal")
    return batch.volume()
