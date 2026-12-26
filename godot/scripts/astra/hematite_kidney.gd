## Reniform iron. A succession of radial growth fronts becomes one
## lobed surface. Cutting a nodule exposes a second mesh of broken fibres,
## joined to the original surface along the actual ruptured rim.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
var cut: Cut
var rng := RandomNumberGenerator.new()
var hills := FastNoiseLite.new()
var grains := FastNoiseLite.new()
var axis := Basis.IDENTITY
var radius := Vector3.ONE
var core := Vector3.ZERO
var poles := PackedVector3Array()
var speeds := PackedFloat32Array()
var bulges := PackedFloat32Array()
var density := 1.0
var ridge := 0.0
var texture_offset := Vector3.ZERO
var skin := PackedVector3Array()
var normals := PackedVector3Array()
var shading := PackedFloat32Array()
var slices := 0
var rings := 0
var sample_count := 0
var centre := Vector3.ZERO
var normal := Vector3.BACK

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    rng.seed = sd ^ 0x228d97bd
    hills.seed = rng.randi()
    hills.noise_type = FastNoiseLite.TYPE_SIMPLEX
    hills.frequency = 2.45
    hills.fractal_octaves = 3
    grains.seed = rng.randi()
    grains.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    grains.frequency = 8.5
    grains.fractal_octaves = 3

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var s := cut.roll.hand
    var cant := f(-0.41,0.3)
    var base := Basis(Vector3.BACK,cant*s)
    var size := f(0.58,0.71)
    var anchor := Vector3(s*f(0.04,0.16),f(-0.17,0.02),f(0.09,0.21))
    var facing := (base*Vector3(s*f(0.22,0.7),f(-0.82,-0.43),f(0.66,1.0))).normalized()
    centre = anchor+facing*size*0.58
    normal = facing
    var iris := 1.0 if cut.roll.peacock else 0.0
    var twist := Cut.facing(facing).rotated(facing,cant)
    var dimensions := Vector3(size*1.14,size*f(0.83,1.01),size*0.84)
    nodule(anchor,twist,dimensions,108,f(0.34,0.62),iris)
    var other := [
        Vector3(-s*f(0.44,0.59),0.17,-0.03),
        Vector3(s*f(-0.22,0.26),f(0.37,0.59),-0.18),
        Vector3(s*f(0.45,0.62),0.12,-0.25),
        Vector3(-s*f(0.41,0.59),f(-0.51,-0.34),-0.02),
        Vector3(s*f(0.02,0.27),f(-0.43,-0.35),-0.27)]
    var ranges := [f(0.43,0.56),f(0.36,0.56),f(0.31,0.47),f(0.26,0.39),f(0.34,0.48)]
    for i in other.size():
        var p: Vector3 = base*other[i]
        var r: float = ranges[i]
        var h := Vector3(1,f(0.71,1.13),f(0.78,1.13))*r
        var n := (p+Vector3(f(-0.57,0.57),0.48,0.97)).normalized()
        var frame := Cut.facing(n).rotated(n,f(0,PI))
        var break_at := f(0.53,0.79) if i==3 or (i==2 and rng.randf()<0.4) else 1.0
        nodule(p,frame,h,48 if i<2 else 40,break_at,iris*f(0.57,0.92))
        var group_n := n.rotated(frame.x,f(-0.62,0.62))
        for j in rng.randi_range(1,4):
            var dir := group_n.rotated(frame.y,f(-1.28,1.27))
            var pt := p+dir*r*f(0.68,0.96)
            var rr := r*f(0.21,0.54)
            nodule(pt,frame,Vector3(rr,rr*f(0.79,1.21),rr),22,1.0,iris*f(0.22,0.85))
    # A trail of younger nuclei interrupts the line where blooms meet.
    for i in rng.randi_range(2,4):
        var a := f(1.37,3.98)
        var sweep := base*Vector3(cos(a)*s,sin(a),0)
        var rim := anchor+Vector3.BACK*size*f(0.31,0.65)+sweep*size*f(0.71,0.96)
        var k := f(0.079,0.16)
        nodule(rim,base,Vector3(1.1,0.94,1.0)*k,24,1.0,iris*0.57)
        for j in rng.randi_range(3,8):
            var arm := Vector3(f(-1,1),f(-1,1),f(0.21,0.66)).normalized()
            var r := k*f(0.21,0.57)
            nodule(rim+arm*k*0.88,base,Vector3(1.0,1.0,0.92)*r,12,1.0,iris*0.36)

func _kernels(count: int) -> void:
    poles.clear()
    speeds.clear()
    bulges.clear()
    for i in count:
        var z := f(-0.97,1)
        var lateral := sqrt(1.0-z*z)
        var a := f(-PI,PI)
        poles.append(Vector3(cos(a)*lateral,sin(a)*lateral,z))
        speeds.append(f(0.59,0.94))
        bulges.append(f(0.096,0.31))

func _front(d: Vector3) -> float:
    var h := 0.0
    for i in poles.size():
        var gate := speeds[i]
        var extent := maxf(0.0,(poles[i].dot(d)-gate)/(1.0-gate))
        var bud := bulges[i]*extent*(2.0-extent)
        h = maxf(h,bud)
    return 0.94+h+ridge*hills.get_noise_3dv(d+texture_offset)+0.011*grains.get_noise_3dv(d)

## A value below one for 'cut_height' opens an oblique fracture. Other
## calls make whole kernels for the mantle and suspended iron globules.
func nodule(p: Vector3, basis: Basis, size: Vector3, sides: int, cut_height: float,
        iridescence: float, age := 1.0) -> void:
    core = p
    axis = basis
    radius = size
    ridge = f(0.037,0.086)*age
    slices = sides
    rings = maxi(5,roundi(sides*(0.39 if cut_height<1.0 else 0.47)))
    sample_count = slices*(rings+1)
    density = f(0.63,0.97)
    texture_offset = Vector3(f(-11,11),f(-11,11),f(-11,11))
    _kernels(rng.randi_range(7,15) if sides>=36 else rng.randi_range(2,5))
    cut.finish = Color(rng.randf(),clampf(cut.roll.surface*f(0.61,1.04),0.16,1.0),rng.randf(),1.0)
    cut.mica = 0.0
    cut.oxide = 0.0
    cut.iris = iridescence
    skin.resize(sample_count)
    normals.resize(sample_count)
    shading.resize(sample_count)
    var polar := acos(cut_height)
    for i in slices:
        var a := TAU*i/slices
        var crest := f(-0.022,0.022)
        for j in rings+1:
            var h := float(j)/rings
            var b := lerpf(polar,PI,h)
            var d := Vector3(cos(a)*sin(b),sin(a)*sin(b),cos(b))
            if j==rings: d = Vector3.FORWARD
            if j==0 and cut_height>=1.0: d = Vector3.BACK
            var front := _front(d)
            var q := d*front
            if j==0 and cut_height<1.0: q.z += crest
            var idx := i+j*slices
            skin[idx] = core+axis*(q*radius)
            shading[idx] = clampf(density+(front-1.0)*0.82,0.52,1.0)
    _normal_grid(cut_height>=1.0)
    for j in rings:
        for i in slices:
            var a := i+j*slices
            var b := (i+1)%slices+j*slices
            var c := a+slices
            var d := b+slices
            if j>0 or cut_height<1.0:
                _skin_vertex(a)
                _skin_vertex(b)
                _skin_vertex(c)
            if j<rings-1:
                _skin_vertex(b)
                _skin_vertex(d)
                _skin_vertex(c)
    if cut_height<1.0:
        _section(cut_height)

func _normal_grid(full: bool) -> void:
    for j in rings+1:
        for i in slices:
            var id := j*slices+i
            if j==rings or (j==0 and full):
                normals[id] = -axis.z if j==rings else axis.z
                continue
            var east := skin[j*slices+(i+1)%slices]-skin[j*slices+(i+slices-1)%slices]
            var down := skin[id+slices]-skin[id-slices if j>0 else id]
            var n := down.cross(east).normalized()
            normals[id] = n

func _skin_vertex(index: int) -> void:
    var p := skin[index]
    var v := axis.transposed()*(p-core)
    cut.put(p,normals[index],axis.x,Cut.Face.DOME,Vector2(v.x,v.y),0.0,shading[index])

func _section(cut_height: float) -> void:
    var rim := skin.slice(0,slices)
    var bands := maxi(9,roundi(slices*0.22))
    var origin := core+axis*(Vector3(f(-0.23,0.19),f(-0.24,0.24),cut_height-f(0.04,0.21))*radius)
    var inner := PackedVector3Array()
    var outer := PackedVector3Array()
    var ray := PackedFloat32Array()
    var polar := PackedVector2Array()
    inner.resize(slices)
    inner.fill(origin)
    outer.resize(slices)
    for i in slices:
        polar.append(Vector2.from_angle(TAU*i/slices))
        ray.append(f(-0.022,0.022))
    for j in range(1,bands+1):
        var r := float(j)/bands
        var u := float(j-1)/bands
        for i in slices:
            var p := origin.lerp(rim[i],r)
            if j<bands:
                var chips := grains.get_noise_3dv(p/radius+texture_offset)
                var lift := 0.033*chips+0.011*sin(r*37.0)+ray[i]*r
                p += axis.z*radius.z*lift*smoothstep(0.0,0.23,r)
            outer[i] = p
        for i in slices:
            var k := (i+1)%slices
            _shard(outer[i],inner[i],outer[k],polar[i]*r,polar[i]*u,polar[k]*r)
            if j>1: _shard(inner[i],inner[k],outer[k],polar[i]*u,polar[k]*u,polar[k]*r)
        inner = outer.duplicate()

func _shard(a: Vector3,b: Vector3,c: Vector3,u: Vector2,v: Vector2,w: Vector2) -> void:
    var n := axis.z.lerp((c-a).cross(b-a).normalized(),0.58).normalized()
    cut.put(a,n,axis.x,Cut.Face.SECTION,u,u.length(),density)
    cut.put(b,n,axis.x,Cut.Face.SECTION,v,v.length(),density)
    cut.put(c,n,axis.x,Cut.Face.SECTION,w,w.length(),density)
