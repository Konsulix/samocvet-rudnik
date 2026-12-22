## Separate, later growth on the shoulders of the deposit. A point starts
## on a real piece of rock or enamel even when the seam slopes away below it.
extends RefCounted

const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Sites := preload("res://scripts/astra/chrysocolla_sites.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const K := Bed.SCALE
const PLANES := 20
const MAX_POINTS := 32

static var fibre_shader := load("res://shaders/astra/chrysocolla_malachite.gdshader") as Shader
static var facet_shader := load("res://shaders/astra/chrysocolla_companion.gdshader") as Shader

# Two facets can clip a shared edge in opposite directions. Weld their
# rounding differences in crystal space before the vertices reach the
# optical attributes or the mesh. Keep inset bevels and normals separate.
class CrystalBatch extends Batch:
    var canonical := {}
    var rim := PackedVector3Array()
    var reverse: bool

    func corner(p: Vector3) -> Vector3:
        if canonical.has(p): return canonical[p]
        for q in rim:
            if p.distance_squared_to(q)*scale*scale<4e-12:
                canonical[p] = q
                return q
        rim.append(p)
        canonical[p] = p
        return p

    func local_tri(a: Vector3,b: Vector3,c: Vector3,outward: Vector3,shade: Color,uv: Vector2) -> void:
        if uv.x==0.0:
            # Quartz.face emits the inset surface before the bevel.
            reverse = (b-a).cross(c-a).dot(outward)>0
            canonical[a] = a
            canonical[b] = b
            canonical[c] = c
        else:
            a = corner(a)
            b = corner(b)
            c = corner(c)
        if a==b or b==c or c==a: return
        # A bevel shaved almost to zero can flip at single precision.
        # Its winding follows the adjacent inset of the same facet.
        if uv.x==0.0 or ((b-a).cross(c-a).dot(outward)>0)==reverse:
            var start := positions.size()
            super.local_tri(a,b,c,outward,shade,uv)
            if positions.size()>start: return
        var n := (frame*outward).normalized()
        local_vertex(a,n,shade,uv)
        local_vertex(c if reverse else b,n,shade,uv)
        local_vertex(b if reverse else c,n,shade,uv)

var sites: Sites
var rng := RandomNumberGenerator.new()
var batch := CrystalBatch.new()
var cuts := Image.create_empty(PLANES,MAX_POINTS,false,Image.FORMAT_RGBAF)
var count := 0
var base: Vector3
var normal: Vector3
var across: Vector3
var away: Vector3
var axis: Vector3
var target: Vector3
var side: float
var width: float

static func choose(sd: int, chips: Dictionary) -> String:
    var draw := RandomNumberGenerator.new()
    draw.seed = sd ^ 0x7d80b93e
    var u := draw.randf()
    if u<0.177:
        chips["quartz"] = "Quartz"
        return "quartz"
    if u<0.33:
        chips["cuprite"] = "Cuprite"
        return "cuprite"
    if u<0.525:
        chips["malachite"] = "Malachite"
        return "malachite"
    return ""

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int, survey: Sites, avoid: Vector3, kind: String) -> void:
    sites = survey
    rng.seed = sd ^ 0x453cb7f0
    side = sites.bed.hand
    if absf(avoid.x)>0.26: side = -signf(avoid.x)
    elif rng.randf()<0.5: side *= -1.0
    width = _f(0.223,0.323)
    var pick := sites.shoulder("rock",side,avoid,width*1.41)
    base = pick[0]
    normal = pick[1]
    across = (Vector3.RIGHT-normal*normal.x).normalized()
    if absf(normal.x)>0.96: across = normal.cross(Vector3.UP).normalized()
    across = across.rotated(normal,_f(-0.74,0.74))
    away = normal.cross(across)
    axis = (normal*0.49+Vector3.UP*_f(0.58,1.14)+Bed.VIEW*0.15+Vector3.RIGHT*_f(0.19,0.53)*side).normalized()
    if axis.dot(normal)<0.31: axis = (normal+axis).normalized()
    target = base
    if kind=="quartz": _quartz()
    if kind=="cuprite": _cuprite()
    if kind=="malachite": _malachite()
    sites.include(kind,batch.positions)

# The primary group is embedded in wall rock. Its neighbours share that
# stable support so a later flake of blue can never carry them into air.
func _root(shift: Vector3) -> Array:
    var p := base+shift
    var start := (p+normal*0.35)*K
    var end := (p-normal*0.35)*K
    var hit := sites.bed.skin.intersect_segment(start,end)
    if hit.is_empty(): return []
    var here: Vector3 = hit.position/K
    var n: Vector3 = hit.normal
    if n.dot(normal)<0.21 or here.distance_to(p)>0.067+0.79*shift.length(): return []
    if sites.blocked(here,n): return []
    return [here,n]

func _record(gem: Facets) -> void:
    # Each row contains the actual bevelled crystal's supporting planes,
    # including a late chip. The ray only tests faces of its own point.
    assert(count<MAX_POINTS and gem.planes.size()<=PLANES)
    for i in gem.planes.size():
        var cut := gem.planes[i]
        cuts.set_pixel(i,count,Color(cut.normal.x,cut.normal.y,cut.normal.z,cut.d))
    var uv := Vector2(count,gem.planes.size())
    for i in range(batch.film.size(),batch.positions.size()):
        batch.film.push_back(uv)
    batch.canonical.clear()
    batch.rim.clear()
    count+=1

func _quartz() -> void:
    var length := width*_f(1.37,1.97)
    var rad := length*_f(0.175,0.254)
    var many := rng.randi_range(17,30)
    var angle := _f(0.0,TAU)
    var openness := _f(0.39,1.15)
    for i in many:
        var a := angle+2.39996323*i+_f(-0.16,0.16)
        var r := sqrt(float(i)/many)
        var offset := across*cos(a)+away*(sin(a)*_f(0.49,0.87))
        var anchor := [base,normal] if i==0 else _root(offset*r*width)
        if anchor.is_empty(): continue
        var n: Vector3 = anchor[1]
        var p: Vector3 = anchor[0]
        var scale := 1.0 if i==0 else (1.0-0.58*r)*_f(0.38,1.18)
        var h := length*scale
        var radius := rad*scale*_f(0.75,1.26)
        var d := (axis+n*0.28+offset*r*openness+away*_f(-0.23,0.23)).normalized()
        if d.dot(n)<0.32: d = (d+n*0.92).normalized()
        var foot := p-d*radius*0.71
        var roll := _f(0,TAU)
        var gem := Facets.new(foot,Quartz.basis(d,roll),radius)
        var tint := Color(_f(0.19,1.0),rng.randf(),_f(0.49,1.0))
        var fractures: Array[Plane] = []
        var break_roll := rng.randf()
        if break_roll<0.16+0.107*sites.bed.age:
            var save := rng.state
            var plane := Vector3(_f(-0.68,0.68),1,_f(-0.84,0.84)).normalized()
            var high := (h/radius+0.71)*_f(0.52,0.92)
            fractures.append(Plane(plane,high*plane.y))
            if break_roll>=0.16: rng.state = save
        var tip := Quartz.grow(batch,rng,foot,d,h+radius*0.71,radius,roll,tint,true,false,gem,fractures)
        if i==0: target = p.lerp(tip,0.74)
        _record(gem)

# A broken cluster of distorted octahedra. Truncation by {100} faces
# creates the little squares on the corners. The last strike is fresh.
func _cuprite() -> void:
    var radius := width*_f(0.49,0.72)
    var many := rng.randi_range(10,21)
    var roll := _f(0,TAU)
    var angle := _f(0,TAU)
    var habit := _f(0.07,0.33)
    for i in many:
        var a := angle+2.39996323*i+_f(-0.2,0.2)
        var r := sqrt(float(i)/many)
        var delta := (across*cos(a)*1.25+away*sin(a)*0.74)*r*width
        var seat := [base,normal] if i==0 else _root(delta)
        if seat.is_empty(): continue
        var p: Vector3 = seat[0]
        var n: Vector3 = seat[1]
        var size := radius*(1.0 if i==0 else _f(0.41,1.0)*(1.0-r*0.51))
        var d := (axis+away*_f(-0.53,0.39)+across*_f(-0.63,0.57)).normalized()
        var center := p+n*size*_f(0.16,0.43)
        var basis := Quartz.basis(d,roll+_f(-0.71,0.84))
        var gem := Facets.new(center,basis,size)
        batch.origin = center
        batch.frame = basis
        batch.rotation = basis.get_rotation_quaternion()
        batch.height = 1.0
        batch.scale = size
        var corners := PackedVector3Array()
        for v: Vector3 in [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK,Vector3.UP,Vector3.DOWN]:
            corners.append(v*_f(0.91,1.13))
        var polys: Array[PackedVector3Array] = []
        var normals := PackedVector3Array()
        for j in 4:
            for k in [4,5]:
                var top := corners[k]
                var b := corners[j]
                var c := corners[(j+1)%4]
                var face := (b-top).cross(c-top).normalized()
                polys.append(PackedVector3Array([b,c,top]))
                normals.append(face*signf(face.dot(top)))
        for v in corners:
            var plane := Plane(v.normalized(),v.length()*(1.0-habit*_f(0.31,1.25)))
            Quartz._strike(polys,normals,plane)
        var count_old := polys.size()
        var break_roll := rng.randf()
        if break_roll<0.13+0.12*sites.bed.age:
            var save := rng.state
            var cut := Vector3(_f(-0.7,0.8),1.0,_f(-0.46,0.54)).normalized()
            Quartz._strike(polys,normals,Plane(cut,_f(0.29,0.61)))
            if break_roll>=0.13: rng.state = save
        var tint := Color(rng.randf(),rng.randf(),_f(0.55,0.97))
        var bevel := _f(0.008,0.023)
        for j in polys.size():
            if polys[j].size()<3: continue
            gem.add(polys[j],normals[j])
            var colour := tint
            if j>=count_old: colour.b = 0.14
            Quartz.face(batch,polys[j],normals[j],colour,bevel)
        _record(gem)
        if i==0: target = center+Bed.VIEW*size*0.46

# Silky malachite. The needles share a growth centre but form unequal
# sheaves with wedge sections and slanted, broken ends.
func _malachite() -> void:
    var height := width*_f(0.72,0.96)
    var angle := _f(0,TAU)
    var count_groups := rng.randi_range(6,9)
    var narrow := _f(0.39,0.93)
    var reach := _f(0.83,1.43)
    for i in count_groups:
        var a := angle+2.39996323*i+_f(-0.2,0.2)
        var r := sqrt(float(i)/count_groups)
        var delta := (across*cos(a)*0.93+away*sin(a)*0.63)*width*r
        var seat := [base,normal] if i==0 else _root(delta)
        if seat.is_empty(): continue
        var p: Vector3 = seat[0]
        var n: Vector3 = seat[1]
        var d := (n*_f(0.56,0.97)+axis+delta*2.7).normalized()
        var u := d.cross(Vector3.FORWARD if absf(d.z)<0.89 else Vector3.RIGHT).normalized()
        u = u.rotated(d,_f(-0.81,0.81))
        var v := d.cross(u)
        var h := height*(1.0 if i==0 else _f(0.46,0.95)*(1.0-0.18*r))
        var bend := _f(-0.33,0.38)
        var many := 139 if i==0 else rng.randi_range(83,141)
        var tint := _f(0.0,1.0)
        var ledge := _f(0.08,0.29)
        var phase := _f(-PI,PI)
        var turn := _f(1.0,3.8)
        var banded := i==0 or (i<6 and rng.randf()<0.61)
        var cut := (Bed.VIEW*0.49+n*0.19+u*_f(-1.07,0.82)+v*_f(-0.88,0.83)).normalized()
        if banded:
            _eye(p,n,d,cut,h*0.72,tint,27 if i==0 else 17)
        if i==0: target = p+(cut*0.34+n*0.11)*h
        for j in many:
            var t := j*2.39996323+_f(-0.12,0.12)
            var k := sqrt((j+0.38)/many)
            var x := k*cos(t)
            var y := k*sin(t)*narrow
            var fan := reach*sqrt(x*x+y*y)
            var radial := (u*x+v*y).normalized()
            var b := d*cos(fan)+radial*sin(fan)
            if b.dot(n)<0.14: continue
            if banded and b.dot(cut)>0.52: continue
            var depth := 0.96+ledge*sin(phase+turn*x)+bend*x-0.13*k
            depth += 0.049*cos(11.0*x+2.0*y)+_f(-0.072,0.061)
            var len := h*depth
            var rad := h*sqrt(1.0/many)*_f(0.43,0.96)
            var here := p-b*rad*0.81
            var tone := Color(tint,_f(0.0,1.0),_f(0.0,1.0))
            _needle(here,b,len+rad*0.81,rad,tone)

# A fracture through a radial eye exposes the same successive growth
# fronts as the fibres. Use a plane in the local ellipsoid so all edge
# vertices coincide with the end of the last ring.
func _eye(p: Vector3,n: Vector3,d: Vector3,cut: Vector3,r: float,tint: float,amount: int) -> void:
    var u := cut.cross(Vector3.UP if absf(cut.y)<0.89 else Vector3.RIGHT).normalized()
    var v := cut.cross(u)
    var count_rings := 9
    var prev := PackedVector3Array()
    var qprev := PackedVector3Array()
    var stop := 0.41+0.29*tint
    var origin := p+n*r*0.09
    var cap := origin+(cut+d*d.dot(cut)*0.32)*stop*r
    var base_v := origin-(cut+d*d.dot(cut)*0.32)*r
    var plane := (cut-d*d.dot(cut)*(0.32/1.32)).normalized()
    for j in range(1,count_rings+1):
        var t := lerpf(-PI*0.5,asin(stop),float(j)/count_rings)
        var row := PackedVector3Array()
        var local := PackedVector3Array()
        for i in amount:
            var a := i*TAU/amount
            var fan := u*cos(a)*(0.72+0.27*tint)+v*sin(a)
            var warp := 0.924+0.073*sin(a*5.0+3.0*tint)+0.071*cos(a*3.0+t*1.6)+0.042*sin(a*11.0+2.7*t)
            var q := cut*sin(t)+fan*(cos(t)*warp)
            local.append(q)
            row.append(origin+(q+d*d.dot(q)*0.32)*r)
        for i in amount:
            var a := row[i-1]
            var b := row[i]
            var qa := local[i-1]
            var qb := local[i]
            if j==1:
                _band(a,b,base_v,qa,qb,-cut,-plane,tint,0.0)
            else:
                var c := prev[i]
                var f := prev[i-1]
                var qc := qprev[i]
                var qf := qprev[i-1]
                _band(a,b,c,qa,qb,qc,a+b+c-3.0*origin,tint,0.0)
                _band(a,c,f,qa,qc,qf,a+c+f-3.0*origin,tint,0.0)
            if j==count_rings: _band(a,b,cap,qa,qb,cut*stop,plane,tint,1.0)
        prev = row
        qprev = local

func _band(a: Vector3,b: Vector3,c: Vector3,qa: Vector3,qb: Vector3,qc: Vector3,
        outward: Vector3,tint: float,flat: float) -> void:
    var ca := Color(0.5+qa.x*0.46,0.5+qa.y*0.46,0.5+qa.z*0.46,tint)
    var cb := Color(0.5+qb.x*0.46,0.5+qb.y*0.46,0.5+qb.z*0.46,tint)
    var cc := Color(0.5+qc.x*0.46,0.5+qc.y*0.46,0.5+qc.z*0.46,tint)
    _blade(a,b,c,outward,ca,cb,cc,Vector2(-1,flat))

func _needle(p: Vector3,d: Vector3,h: float,r: float,c: Color) -> void:
    var a := d.cross(Vector3.RIGHT if absf(d.x)<0.91 else Vector3.UP).normalized()
    a = a.rotated(d,_f(0,TAU))*r
    var b := d.cross(a)*_f(0.41,0.79)
    var tip := p+d*h+a*_f(-0.41,0.37)
    var end := tip-d*r*_f(0.26,1.54)
    var lower := PackedVector3Array()
    var upper := PackedVector3Array()
    for v: Vector3 in [a,b,-a,-b]:
        lower.append(p+v*0.36)
        upper.append(end+v+d*r*_f(-0.31,0.18))
    var axis_uv := d.octahedron_encode()
    var seed_value := c.b
    for i in 4:
        var l := lower[i-1]
        var m := lower[i]
        var u := upper[i-1]
        var w := upper[i]
        var n := ((u-l).cross(m-l)).normalized()
        if n.dot(u+w-2.0*end)<0: n = -n
        var root := Color(c.r,c.g,0.0,seed_value)
        var point := Color(c.r,c.g,0.93,seed_value)
        _blade(l,m,u,n,root,root,point,axis_uv)
        _blade(m,w,u,n,root,point,point,axis_uv)
        batch.triangle(l,m,p,-d,root,axis_uv)
        batch.triangle(u,w,tip,d,Color(c.r,c.g,1.0,seed_value),axis_uv)

func _blade(a: Vector3,b: Vector3,c: Vector3,axis_n: Vector3,ca: Color,cb: Color,cc: Color,uv: Vector2) -> void:
    var n := (b-a).cross(c-a).normalized()
    var invert := n.dot(axis_n)<0
    if invert: n = -n
    batch.vertex(a,n,ca,uv)
    batch.vertex(b if invert else c,n,cb if invert else cc,uv)
    batch.vertex(c if invert else b,n,cc if invert else cb,uv)

func add(root: Node3D, kind: String, host: ShaderMaterial, blue: ShaderMaterial, targets: Dictionary) -> float:
    var mat := ShaderMaterial.new()
    if kind=="malachite":
        mat.shader = fibre_shader
        mat.set_shader_parameter("rind",Bed.RIND)
        mat.set_shader_parameter("phase",sites.bed.phase)
    else:
        mat.shader = facet_shader
        mat.set_shader_parameter("boundaries",ImageTexture.create_from_image(cuts))
        mat.set_shader_parameter("cuprite",kind=="cuprite")
        sites.bed.bind(mat)
    batch.finish(root,kind.capitalize(),mat,"crystal")
    var p := sites.bed.frame.transposed()*base
    var patch := Vector4(p.x,p.y,p.z,width)
    host.set_shader_parameter("accessory",patch)
    blue.set_shader_parameter("accessory",patch)
    targets[kind] = [target,kind,0.165]
    return batch.volume()
