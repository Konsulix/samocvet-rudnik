## Successive generations of smaller galena. The first cube of a group
## starts on an actual triangle. Each subsequent bud shares some of the
## previous cube, with nearly the same orientation of the three cleavages.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const Bed := preload("res://scripts/astra/galena_bed.gd")
const AXIS := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const FRONT := Vector3(0,.27,.96)
var metal: Surface
var primaries: Array[Crystal]
var bed: Bed
var rng := RandomNumberGenerator.new()
var roots := PackedVector4Array()
var tip_positions := PackedVector3Array()
var tip_normals := PackedVector3Array()
var tip_ids := PackedInt32Array()
var age: float

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(key: int, controls: Array[Crystal], body: Surface, rock: Bed, weather: float) -> void:
    rng.seed = key ^ 0x9fe70552
    metal = body
    bed = rock
    primaries = controls
    age = weather

func _skew(angle: float) -> Basis:
    return Basis.from_euler(Vector3(rng.randfn(),rng.randfn(),rng.randfn())*angle)

## A truncated cube directly from its corners. For the youngest grains
## skip the eight tiny octahedral facets which are below a card pixel.
func _bud(p: Vector3, axes: Basis, size: Vector3, light: float, clip: float) -> void:
    if bed: bed.imprint(p,size[size.max_axis_index()])
    metal.place(p,axes,size,-1)
    var phase := rng.randf()
    var c := Color(phase,clampf(age+f(-.21,.36),.12,.94),.0,light)
    for k in 3:
        for s: float in [-1.0,1.0]:
            var n: Vector3 = AXIS[k] * s
            var u: Vector3 = AXIS[(k+1)%3]
            var v := n.cross(u)
            c.r = fposmod(phase+n.dot(Vector3(.17,.28,.45)),1.0)
            if clip < .005:
                metal.patch(PackedVector3Array([n-u-v,n+u-v,n+u+v,n-u+v]),n,c)
            else:
                var a := u*(1.0-clip)
                var b := v*(1.0-clip)
                metal.patch(PackedVector3Array([n-a-v,n+a-v,n+u-b,n+u+b,n+a+v,n-a+v,n-u+b,n-u-b]),n,c)
    if clip < .005: return
    c.b = .1
    for i in 8:
        var s := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        var a := s*(Vector3.ONE-Vector3.RIGHT*clip)
        var b := s*(Vector3.ONE-Vector3.UP*clip)
        var d := s*(Vector3.ONE-Vector3.BACK*clip)
        metal.patch(PackedVector3Array([a,b,d]),s,c)

func _group(at: Vector3, n: Vector3, basis: Basis, r: float, count: int, flat: bool) -> void:
    var direction := basis.transposed()*n
    var i := direction.abs().max_axis_index()
    var j := (i+rng.randi_range(1,2))%3
    var k := 3-i-j
    var way := -1.0 if rng.randf() < .5 else 1.0
    var p := at + n*r*f(-.228,.038)
    var size := Vector3.ONE*r
    if flat: size[i] *= f(.32,.68)
    var turn := basis*_skew(f(.007,.088))
    var trim := f(.042,.32)
    _bud(p,turn,size,f(.78,.97),trim)
    roots.append(Vector4(p.x,p.y,p.z,r))
    for step in count:
        var d := Vector3.ZERO
        d[j] = way*f(.51,.89)
        d[k] = f(-.64,.71)
        d[i] = f(-.55,.22) * signf(direction[i])
        p += turn*(d*size)
        size *= f(.59,.87)
        if size[j] < .012: break
        turn = turn*_skew(.027)
        _bud(p,turn,size,f(.61,.93),trim*f(.49,1.27))
        if rng.randf() < .58:
            d[k] = -signf(d[k])*.93
            d[j] = f(-.81,.38)
            var tiny := size*f(.35,.76)
            _bud(p+turn*(d*size),turn*_skew(.03),tiny,.68,.0)

func _gap(point: Vector3, except := -1) -> float:
    var distance := 10.0
    for i in primaries.size():
        if i==except: continue
        var c := primaries[i]
        var local := c.axes.transposed()*(point-c.origin)
        var p := local.abs()
        var d := p - c.extent
        p /= c.extent
        var h := (p.x+p.y+p.z-c.cut)*c.extent.x*.57735
        if c.thickness>0.:
            h = maxf(h,(absf(local.x+local.y+local.z)-c.thickness*c.extent.x)*.57735)
        distance = minf(distance,maxf(h,maxf(d.x,maxf(d.y,d.z))))
    return distance

func _space(p: Vector3) -> float:
    var gap := 10.0
    for v in roots:
        gap = minf(gap,Vector3(v.x,v.y,v.z).distance_to(p)-v.w)
    return gap

func _surface_sites() -> void:
    for i in range(0,metal.indices.size(),3):
        var id := metal.indices[i]
        if absf(metal.colors[id].b-.218)<.01: continue
        var number := int(metal.along[id*4+3])
        if number<0 or number>=primaries.size(): continue
        var a := metal.pos[id]
        var b := metal.pos[metal.indices[i+1]]
        var c := metal.pos[metal.indices[i+2]]
        var area := (b-a).cross(c-a).length()
        if area < .006: continue
        var n := metal.normals[id]
        var crystal := primaries[number]
        for j in clampi(ceili(area*10.0),1,6):
            # Prefer edges and intersections. Keep broad central areas
            # uncovered so the moving reflections remain easy to see.
            var p := a.lerp(b,rng.randf()).lerp(c,f(.04,.44))
            if p.y < .074: continue
            var q := (crystal.axes.transposed()*(p-crystal.origin)/crystal.extent).abs()
            var outer := q.x+q.y+q.z - q[q.max_axis_index()]
            if outer < .83 or _gap(p,number) < -.022: continue
            if n.dot(FRONT)<-.26 and rng.randf()<.65: continue
            tip_positions.append(p)
            tip_normals.append(n)
            tip_ids.append(number)

func _shoulders() -> void:
    _surface_sites()
    if tip_positions.is_empty(): return
    var count := rng.randi_range(2,5)
    for pick in count:
        var best := -1
        var score := -INF
        for trial in 14:
            var id := rng.randi_range(0,tip_positions.size()-1)
            var p := tip_positions[id]
            var c := primaries[tip_ids[id]]
            var room := _space(p)
            if room < .09: continue
            var seam := _gap(p,tip_ids[id])
            var rank := f(.0,.51) + minf(.39,room) + (.33 if pick < 2 else -.13)*p.z
            rank += minf(.18,c.extent.y*.48) - maxf(.0,p.y-.572)
            rank += .47*(1.-smoothstep(.059,.234,seam))
            rank -= .25*smoothstep(.57,.98,tip_normals[id].dot(FRONT))
            if rank > score:
                best = id
                score = rank
        if best < 0: continue
        var crystal := primaries[tip_ids[best]]
        var r := minf(.095,crystal.extent.y*f(.092,.242))
        var exposed := smoothstep(.08,.27,_gap(tip_positions[best],tip_ids[best]))
        r *= 1.-.33*exposed
        _group(tip_positions[best],tip_normals[best],crystal.axes,r,rng.randi_range(2,5),rng.randf()<.51+.43*exposed)

func _understory() -> void:
    if bed.samples.is_empty(): return
    var patches := rng.randi_range(5,7)
    for i in patches:
        var at := -1
        var high := -INF
        var r := f(.052,.109)
        for trial in 52:
            var index := rng.randi_range(0,bed.samples.size()-1)
            var q := bed.samples[index]
            if q.y < -.043 or _space(q) < 1.26*r or bed.normals[index].y < .27: continue
            var clear := _gap(q)
            if clear < -.21*r or clear > .254: continue
            var rating := rng.randf()*.23-absf(.72*r-clear)*1.61
            rating += .26*q.z if i<4 else -.06*q.z
            rating -= .23*smoothstep(.55,.79,q.z)
            if rating > high:
                high = rating
                at = index
        if at < 0: continue
        var p := bed.samples[at]
        var axis := primaries[rng.randi_range(0,primaries.size()-1)].axes*_skew(f(.06,.45))
        var n := bed.normals[at]
        var core := p+n*r*.06
        roots.append(Vector4(core.x,core.y,core.z,r))
        _bud(core,axis,Vector3.ONE*r,.84,f(.083,.384))
        for j in rng.randi_range(2,5):
            var v := Vector3(f(-.96,.96),f(-.37,.56),f(-.93,.93))
            var q := core+axis*v*r
            var sr := r*f(.39,.73)
            _bud(q,axis*_skew(.085),Vector3.ONE*sr,.69,f(.064,.41))
        # Discontinuous druse on this patch of crust. Each foot is the
        # barycentre of a different deformed triangle in the matrix.
        var left := rng.randi_range(13,28)
        var next := rng.randi_range(0,bed.samples.size()-1)
        for j in mini(bed.samples.size(),860):
            if left == 0: break
            next = (next+59)%bed.samples.size()
            var q := bed.samples[next]
            var d := p.distance_to(q)
            if d>r*2.35 or d<r*.73 or _gap(q)<-.018: continue
            var edge := f(.011,.041)*minf(1.0,r*12.0)
            var size := Vector3(f(.69,1.1),f(.74,1.21),1)*edge
            _bud(q+bed.normals[next]*edge*.074,axis*_skew(.19),size,f(.29,.61),.134 if edge>.031 else .0)
            left -= 1

func grow() -> void:
    # Ground colonies are independent of later damage to the upper body.
    if bed: _understory()
    _shoulders()
    roots.resize(12)
