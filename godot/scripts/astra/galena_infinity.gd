## Three orthogonal families of communicating shafts. A shaft always
## pierces the entire cube. Each of its eight neighbours repeats the
## construction, twice, on a progressively finer cleavage lattice.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const AXIS := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var rng := RandomNumberGenerator.new()
var mesh: Surface
var crystal: Crystal
var marks: Array[PackedFloat32Array] = []
var apertures: Array[PackedFloat32Array] = []
var spalls := {}
var skins: Array[Vector4] = []

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _grid() -> void:
    # Each ternary division can have a different width and drift.
    # Shared ordinates keep the shafts aligned at block boundaries.
    for i in 3:
        var w := f(.397,.477)
        var s := f(-.043,.043)
        var cell := PackedFloat32Array([-1.0,s-w,s+w,1.0])
        var cuts := PackedFloat32Array()
        var holes := PackedFloat32Array()
        for j in 3:
            var h := f(.326,.434)
            var o := f(-.052,.052)+.5
            cuts.append(cell[j])
            cuts.append(lerpf(cell[j],cell[j+1],o-h*.5))
            cuts.append(lerpf(cell[j],cell[j+1],o+h*.5))
            for k in 3: holes.append(f(.114,.334))
        cuts.append(1.0)
        marks.append(cuts)
        apertures.append(holes)
    for i in 8:
        if rng.randf()<.42: continue
        var a := Vector3i(8 if i&1 else 0,8 if i&2 else 0,8 if i&4 else 0)
        spalls[a] = true
        var j := rng.randi_range(0,2)
        var along := -1 if a[j]>0 else 1
        for k in rng.randi_range(1,3):
            a[j] += along
            spalls[a] = true
    for face in 6:
        skins.append(Vector4(f(-.85,.85),f(-.85,.85),f(.46,1.39),f(.045,.147)))

func _present(index: Vector3i) -> bool:
    if index.x<0 or index.x>8 or index.y<0 or index.y>8 or index.z<0 or index.z>8:
        return false
    if spalls.has(index): return false
    var m := index/3
    if int(m.x==1)+int(m.y==1)+int(m.z==1)>1: return false
    return int(index.x%3==1)+int(index.y%3==1)+int(index.z%3==1)<=1

func _loop(at: Vector3,u: Vector3,v: Vector3) -> PackedVector3Array:
    return PackedVector3Array([at-u-v,at+u-v,at+u+v,at-u+v])

func _rim(at: Vector3,u: Vector3,v: Vector3,cut: Vector4) -> PackedVector3Array:
    return PackedVector3Array([
        at-u-v+v*cut.x,at-u-v+u*cut.x,at+u-v-u*cut.y,at+u-v+v*cut.y,
        at+u+v-v*cut.z,at+u+v-u*cut.z,at-u+v+u*cut.w,at-u+v-v*cut.w])

func _band(a: PackedVector3Array,b: PackedVector3Array,c: Color,n: Vector3) -> void:
    for k in a.size():
        mesh.patch(PackedVector3Array([a[k-1],a[k],b[k],b[k-1]]),n,c)

func _shaft(a: PackedVector3Array,b: PackedVector3Array,c: Color) -> void:
    for k in a.size():
        var p := a[k-1]
        var q := a[k]
        mesh.facet(p,q,b[k],b[k-1],(q-p).cross(b[k]-p),c)

func _lip(axis: int, n: Vector3, left: int, low: int, width: int) -> void:
    var j := (axis+1)%3
    var k := (axis+2)%3
    var u: Vector3 = AXIS[j]
    var v := n.cross(u)
    var x := marks[j]
    var y := marks[k]
    var p := n+u*((x[left]+x[left+width])*.5)
    p[k] = (y[low]+y[low+width])*.5
    var dx := (x[left+width]-x[left])*.5
    var dy := (y[low+width]-y[low])*.5
    var large := width==3
    var r := f(.031,.054) if large else f(.012,.026)
    var cut := Vector4(f(.018,.081),f(.015,.095),f(.02,.088),f(.031,.091))
    cut[rng.randi_range(0,3)] = f(.096,.272)
    var a := _rim(p-n*.009,u*(dx+r),v*(dy+r),cut)
    var color := Color(fposmod(crystal.phase+n.dot(Vector3(.19,.26,.45)),1.0),crystal.wear,.34,.92)
    var h := f(.022,.067) if large else f(.008,.025)
    var steps := rng.randi_range(3,5) if large else rng.randi_range(1,2)
    var b := _rim(p+n*h,u*(dx+.85*r),v*(dy+.85*r),cut)
    _shaft(a,b,color)
    var over := r*.85
    for s in steps:
        over -= (r+minf(dx,dy)*.184)/steps*f(.71,1.31)
        a = b
        cut = cut.lerp(Vector4.ONE*.02,f(.06,.32))
        b = _rim(p+n*h,u*(dx+over),v*(dy+over),cut)
        color.b = .6
        color.r = fposmod(color.r+.074,1.0)
        _band(a,b,color,n)
        h -= (r+minf(dx,dy)*.26)/steps
        a = b
        over -= r*.075
        b = _rim(p+n*h,u*(dx+over),v*(dy+over),cut)
        color.b = .34
        color.a *= .9
        _shaft(a,b,color)
    a = _rim(p+n*(h-.012),u*(dx+.008),v*(dy+.008),Vector4.ONE*.022)
    _shaft(b,a,color)

## Secondary growth reaches several cells of a common face. A few
## further ledges occur at the corners. Every aperture continues
## through the new growth, aligned with the shaft behind it.
func _lift(k: int, n: Vector3, p: Vector3, u: Vector3, v: Vector3) -> float:
    var front := skins[k*2+int(n[k]>0.)]
    var x := p.dot(u)
    var y := p.dot(v)
    var d := maxf(absf(x-front.x),.86*absf(y-front.y))
    var tiers := floorf(3.41*(1.-smoothstep(.0,front.z,d)))
    var h := tiers*front.w/3.
    if maxf(absf(x),absf(y))>.81 and rng.randf()<.33: h += f(.016,.083)
    return h

func _cell(index: Vector3i) -> void:
    var lo := Vector3.ZERO
    var hi := Vector3.ZERO
    var aperture := Vector3.ZERO
    for i in 3:
        lo[i] = marks[i][index[i]]
        hi[i] = marks[i][index[i]+1]
        aperture[i] = apertures[i][index[i]]
    var c := (lo+hi)*.5
    var r := (hi-lo)*.5
    var small := aperture*r
    var grain := clampf(crystal.wear + f(-.099,.089),.04,.98)
    for k in 3:
        for sign_n: int in [-1,1]:
            var n: Vector3 = AXIS[k]*sign_n
            var u: Vector3 = AXIS[(k+1)%3]
            var v := n.cross(u)
            var p := c+n*r
            var distance := p.abs()[p.abs().max_axis_index()]
            var exposure := lerpf(.178,.812,smoothstep(.44,1.02,distance))
            var color := Color(fposmod(crystal.phase+n.dot(Vector3(.19,.26,.45)),1.0),grain,.66,exposure)
            var mouth := _loop(p,u*small,v*small)
            if not _present(index+Vector3i(n)):
                var outside := absf(p[k]) > .9999
                var a := _loop(p,u*r,v*r)
                if outside:
                    color.a = 1.0
                    color.b = .0
                    var elevation := _lift(k,n,p,u,v)
                    if elevation>.001:
                        var extra := n*elevation
                        var out := _loop(p+extra,u*r,v*r)
                        _shaft(a,out,Color(color.r,color.g,.34,.847))
                        a = out
                        p += extra
                        color.r = fposmod(color.r+2.7*elevation,1.0)
                        color.g *= .73
                    var raised := _loop(p,u*small*1.29,v*small*1.29)
                    _band(a,raised,color,n)
                    mouth = _loop(p-n*.006,u*small,v*small)
                    color.b = .956
                    _shaft(raised,mouth,color)
                    if absf(p[k])>1.001:
                        var throat := _loop(c+n*(r-Vector3.ONE*.007),u*small,v*small)
                        _shaft(mouth,throat,color)
                        mouth = throat
                else:
                    _band(a,mouth,color,n)
            color.b = .725
            color.a = exposure*.265
            _shaft(mouth,_loop(c+small*n,u*small,v*small),color)

func grow(seed_v: int, shape: Crystal, surface: Surface) -> void:
    crystal = shape
    mesh = surface
    rng.seed = seed_v ^ 0x11a5b74d
    mesh.place(crystal.origin,crystal.axes,crystal.extent,crystal.body)
    _grid()
    for x in 9:
        for y in 9:
            for z in 9:
                var index := Vector3i(x,y,z)
                if _present(index): _cell(index)
    for k in 3:
        for s: int in [-1,1]:
            var n: Vector3 = AXIS[k]*s
            _lip(k,n,3,3,3)
            for x: int in [1,4,7]:
                for y: int in [1,4,7]:
                    if x==4 and y==4: continue
                    if ((x==4 or y==4) and rng.randf()<.42) or rng.randf()<.22:
                        _lip(k,n,x,y,1)
