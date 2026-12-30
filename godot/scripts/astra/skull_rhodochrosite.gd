## Manganese carbonate. The same clipped rhombs, scalenohedra and
## curved plates as in the pocket, carried by a vein in the bone.
extends "res://scripts/astra/skull_proval.gd"

const Ore := preload("res://scripts/astra/rhodochrosite.gd")
const Plan := Ore.Plan
const Crystals := Ore.Crystals
const Petals := Ore.Petals
const Form := Plan.Form
var plan: Plan
var stone: Crystals
var groups: Array[Crystals] = []
var petals: Petals
var turn: float
var cut: float

func _group() -> void:
    stone = Crystals.new()
    stone.start(plan.crystal_seed+groups.size(),plan.grade)
    stone.record = plan.zoning
    if not groups.is_empty() and plan.zoning in [Plan.Record.DENDRITE,Plan.Record.IRIS]:
        stone.record = Plan.Record.NONE
    # Short light paths in the small crystals on the skull.
    stone.density *= 1.83
    groups.append(stone)

func _piece(s: Site, hull: RefCounted, at: Vector3, b: Basis, size: float) -> void:
    if stone.sites.size()==Crystals.LIMIT: _group()
    var i := stone.add(hull,at,b,size)
    if s and s.main: s.hit = [stone.anchors[i],stone.normals[i]]

# Seat the contact point inside every plane of the rhomb, even on a
# strongly inclined lattice. Leave room for both accidental cleavages.
func _rhomb(s: Site, foot: Vector3, axis: Vector3, b: Basis, size: float, aspect: Vector3) -> Vector3:
    var h := stone.rhomb(f(0.122,0.16),aspect)
    var down := b.transposed()*(-axis)
    var span := INF
    for plane: Plane in h.cuts:
        var dot := plane.normal.dot(down)
        if dot>0: span = minf(span,plane.d/dot)
    var p := foot+axis*(size*span*0.57)
    _piece(s,h,p,b,size)
    return p

func _point(s: Site, foot: Vector3, axis: Vector3, spin: float, r: float, height: float) -> void:
    var half := 0.665*height
    var hull := stone.tooth(half/r,f(0.73,1.04),f(0.206,0.418))
    var b := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,spin)
    _piece(s,hull,foot+axis*(height-half),b,r)

# Two or three whorls share a solid heart. The outer plates turn
# outwards, the next ones twist into the gaps and cup the centre.
func _rose(s: Site, at: Vector3, b: Basis, r: float, rows: int) -> void:
    if not petals: petals = Petals.new(plan.vein_seed,plan.form==Form.WINGS)
    var first := petals.layers.positions.size()
    var angle := s.spin
    for j in rows:
        var count := 6+rows-2-j
        angle += f(0.43,0.92)
        var v := j/float(rows-1)
        for k in count:
            var a := angle+TAU*(k+f(-0.09,0.09))/count
            var ray := b.x*cos(a)+b.y*sin(a)
            var across := ray.cross(b.z).normalized()
            var start := at+(ray*0.041-b.z*(0.15-0.09*v))*r
            var tip := at+(ray*(1.0-0.67*v)*f(0.91,1.13)+b.z*(0.17+0.59*v+f(-0.09,0.11)))*r
            tip += across*r*f(-0.08,0.12)
            petals.plate(start,tip,across,plan.hand*f(0.17,0.48),
                    (0.50-0.23*v)*r*f(0.87,1.07),r*f(0.055,0.095),v)
    s.pin(petals.layers,first,at+b.z*(0.51*r))

# Slender pinions overlap like the covers of a fan. Their heels all
# pass through the same roughly equant daughter crystal.
func _wing(s: Site, at: Vector3, b: Basis, r: float) -> void:
    if not petals: petals = Petals.new(plan.vein_seed,true)
    var first := petals.layers.positions.size()
    for i in 7:
        var t := (i-3)/3.0
        var a := t*0.61+f(-0.06,0.06)
        var ray := b.y*cos(a)+b.x*sin(a)
        var tip := at+(ray*(1.0-0.39*t*t)+b.z*(0.14*t+f(-0.19,0.09)))*r
        petals.plate(at,tip,ray.cross(b.z),t*0.36+f(-0.31,0.17),
                r*f(0.103,0.16),r*f(0.037,0.061),0.73-0.46*absf(t))
    s.pin(petals.layers,first,at+b.y*(0.72*r))

func _eye(s: Site) -> void:
    var d := s.focus-s.p
    var y := d.normalized() if d.length_squared()>0.000001 else s.axis
    var r := s.r
    var support := stone.rhomb(0.13,Vector3(0.85,0.69*d.length()/r+0.36,0.78))
    _piece(s,support,s.p+d*0.5,blade(y,s.spin),r)
    _rose(s,s.focus,socket(s),r*1.39,2)

func _crown(s: Site) -> void:
    var peak: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
    var angle := turn+f(-0.17,0.17)
    var tilt := cut+f(-0.19,0.14)
    var y := s.axis
    var r := s.r
    var h := s.h
    match g.form:
        "plume": y = y.slerp(lead.form.axis,0.23)
        "twins":
            angle *= signf(y.x)
            tilt *= signf(y.x)
        "seam": h *= 1.17 if peak else 0.72
        "halo":
            r *= 0.91
            angle += y.x*0.44
    var b := blade(y,angle)
    if plan.form==Form.FANGS:
        _point(s,s.p,y,s.spin,r*1.29,h*1.17)
        if peak:
            for side: float in [-1.0,1.0]:
                var ray := (y+b.x*side*f(0.34,0.72)+b.z*0.25).normalized()
                _point(null,s.p,ray,s.spin+side,r*0.84,h*f(0.47,0.82))
        return
    var plate := b*Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,f(-0.38,0.21))
    var shape := Vector3(1,f(0.95,1.24),f(0.74,1.01))
    var radius := minf(1.58*r,h*0.34)
    if plan.form==Form.WINGS and (peak or h>0.42):
        var p := _rhomb(s,s.p,y,plate,r*1.24,Vector3.ONE)
        _wing(s,p,b,h*f(0.81,1.14))
    elif plan.form==Form.ROSE and peak:
        var p := _rhomb(s,s.p,y,plate,r*1.30,Vector3.ONE)
        var face := b*Basis(Vector3.RIGHT,-0.36)
        _rose(s,p+0.52*r*y,face,minf(h*0.72,r*2.83),3)
    elif plan.form==Form.LEDGE or h>4.12*r:
        var at := _rhomb(s,s.p,y,plate,radius*0.92,shape)
        var step := b*Basis(Vector3.BACK,tilt*f(0.58,1.11))*Basis(Vector3.UP,f(-0.33,0.38))
        _rhomb(s,at+y*radius*0.47,y,step,radius*f(0.57,0.91),shape)
    else:
        _rhomb(s,s.p,y,plate,radius*1.12,shape)
    if peak or h>0.38:
        var side := b*Basis(Vector3.BACK,-tilt*0.76)
        _rhomb(null,s.p,(y+b.x*plan.hand).normalized(),side,r*1.06,Vector3.ONE)

func draw(root: Node3D, sites: Array[Site]) -> float:
    plan = Plan.new(seed_v)
    _group()
    turn = f(0.21,0.75)*plan.hand
    cut = f(-0.83,-0.33)*plan.hand
    root.set_meta("palette",["Rose","Zoned","Dendrite","Phantom","Iris veil"][plan.zoning])
    for s in select_sites(sites,37):
        if s.main and s.region=="vault": _crown(s)
        elif s.focus!=Vector3.ZERO: _eye(s)
        elif s.main and s.region=="tooth" and not s.broken:
            _point(s,s.p,s.axis,s.spin,s.r*f(0.77,1.01),s.h*f(0.84,1.06))
        else:
            var r := s.r*f(0.78,1.22)
            var h := clampf(0.42*s.h/r,0.71,1.69)
            if s.broken: h = 0.83
            elif s.region=="eye": r *= 0.76
            _rhomb(s,s.p,s.axis,s.frame()*Basis(Vector3.BACK,f(-0.68,0.59)),
                    r,Vector3(0.98,h,0.87))
    var bed := Ore.Bed.new()
    var atlas := bed.chart.texture()
    var volume := 0.0
    for group in groups:
        group.finish(root,bed,atlas)
        volume += group.glass.volume()
    if petals:
        petals.finish(root,atlas,plan.grade)
        volume += petals.layers.volume()
    return volume
