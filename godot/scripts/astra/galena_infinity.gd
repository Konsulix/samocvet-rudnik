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

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _grid() -> void:
    # Each ternary division can have a different width and drift.
    # Shared ordinates keep the shafts aligned at block boundaries.
    for i in 3:
        var w := f(.374,.457)
        var s := f(-.043,.043)
        var cell := PackedFloat32Array([-1.0,s-w,s+w,1.0])
        var cuts := PackedFloat32Array()
        var holes := PackedFloat32Array()
        for j in 3:
            var h := f(.288,.397)
            var o := f(-.052,.052)+.5
            cuts.append(cell[j])
            cuts.append(lerpf(cell[j],cell[j+1],o-h*.5))
            cuts.append(lerpf(cell[j],cell[j+1],o+h*.5))
            for k in 3: holes.append(f(.174,.323))
        cuts.append(1.0)
        marks.append(cuts)
        apertures.append(holes)

static func _present(index: Vector3i) -> bool:
    if index.x<0 or index.x>8 or index.y<0 or index.y>8 or index.z<0 or index.z>8:
        return false
    var m := index/3
    if int(m.x==1)+int(m.y==1)+int(m.z==1)>1: return false
    return int(index.x%3==1)+int(index.y%3==1)+int(index.z%3==1)<=1

func _loop(at: Vector3,u: Vector3,v: Vector3) -> PackedVector3Array:
    return PackedVector3Array([at-u-v,at+u-v,at+u+v,at-u+v])

func _band(a: PackedVector3Array,b: PackedVector3Array,c: Color,n: Vector3) -> void:
    for k in 4:
        mesh.patch(PackedVector3Array([a[k-1],a[k],b[k],b[k-1]]),n,c)

func _shaft(a: PackedVector3Array,b: PackedVector3Array,c: Color) -> void:
    for k in 4:
        var p := a[k-1]
        var q := a[k]
        mesh.facet(p,q,b[k],b[k-1],(q-p).cross(b[k]-p),c)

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
            var exposure := lerpf(.115,.735,smoothstep(.44,1.02,distance))
            var color := Color(fposmod(crystal.phase+n.dot(Vector3(.19,.26,.45)),1.0),grain,.66,exposure)
            var mouth := _loop(p,u*small,v*small)
            if not _present(index+Vector3i(n)):
                var outside := absf(p[k]) > .9999
                var a := _loop(p,u*r,v*r)
                if outside:
                    color.a = 1.0
                    color.b = .0
                    var raised := _loop(p,u*small*1.29,v*small*1.29)
                    _band(a,raised,color,n)
                    mouth = _loop(p-n*.006,u*small,v*small)
                    color.b = .956
                    _shaft(raised,mouth,color)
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
