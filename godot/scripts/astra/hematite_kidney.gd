## A botryoidal crust accreting over a single broken vein. Both surfaces
## are rectangular grids, so the sole has no poles or collapsed triangles.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
var cut: Cut
var rng := RandomNumberGenerator.new()
var hills := FastNoiseLite.new()
var grain := FastNoiseLite.new()
var centre := Vector3.ZERO
var rim := PackedVector3Array()

var nx: int
var ny: int
var stride: int
var roof := PackedFloat32Array()
var section := PackedFloat32Array()
var outline := PackedVector2Array()
var relief := PackedFloat32Array()
var axis: Basis
var extent: Vector3
var origin: Vector3
var shift: Vector3
var pulse: bool

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    rng.seed = sd ^ 0x228d97bd
    hills.seed = rng.randi()
    hills.noise_type = FastNoiseLite.TYPE_SIMPLEX
    hills.frequency = 2.23
    hills.fractal_octaves = 3
    grain.seed = rng.randi()
    grain.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    grain.frequency = 9.1
    grain.fractal_octaves = 2

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var s := cut.roll.hand
    var cant := f(-0.3,0.34)
    var base := Basis(Vector3.BACK,cant*s).rotated(Vector3.RIGHT,f(-0.11,0.42))
    var size := Vector3(f(0.90,1.08),f(0.55,0.81),f(0.57,0.78))
    var frame := Cut.facing(-base.y,base.z).rotated(-base.y,f(-0.34,0.34))
    slab(Vector3.ZERO,frame,size,1.0 if cut.roll.peacock else 0.0,false)

# Each surge broadens as it grows. A smooth upper envelope welds the
# lobes into their neighbours. A daughter inherits the existing elevation
# rather than sitting like an independent sphere on the older surface.
func _rise(at: Vector2, width: Vector2, lift: float, reach: float, lean: float) -> void:
    var soften := clampf(0.33*lift,0.041,0.135)
    # Each row has a smaller y span near the rounded corners.
    var low := at.y-1.09*width.y
    var high := at.y+1.09*width.y
    var start := maxi(0,floori((1.0+low*(1.60 if low<0.0 else 0.88))*ny*0.5))
    var end := mini(ny,ceili((1.0+high*(1.60 if high>0.0 else 0.88))*ny*0.5))
    for j in range(start,end+1):
        for k in range(j*stride,(j+1)*stride):
            var d := outline[k]-at
            var q := Vector2(d.x+lean*d.y,d.y)/width
            var r2 := q.length_squared()
            if r2>1.17: continue
            var cap := sqrt(maxf(0.04,1.0-r2))-0.2
            if r2>0.96: cap -= 2.5*(r2-0.96)
            var h := lift+reach*(cap-0.8)
            var join := maxf(0.0,soften-absf(h-roof[k]))
            roof[k] = maxf(h,roof[k])+0.25*join*join/soften

func _mantle() -> void:
    var hand := cut.roll.hand
    var row := f(-0.23,0.23)
    _rise(Vector2(-hand*f(0.02,0.34),row),Vector2(f(0.41,0.69),f(0.46,0.77)),
            f(0.91,1.14),0.88,f(-0.47,0.48))
    _rise(Vector2(hand*f(0.34,0.67),row+f(-0.38,0.49)),Vector2(f(0.32,0.58),f(0.46,0.79)),
            f(0.66,1.01),0.74,f(-0.5,0.47))
    _rise(Vector2(-hand*f(0.59,0.75),f(-0.38,0.41)),Vector2(f(0.29,0.46),f(0.32,0.69)),
            f(0.43,0.87),0.63,f(-0.47,0.4))
    for j in rng.randi_range(5,9):
        var a := f(0.0,TAU)
        var p := Vector2.from_angle(a)*f(0.38,0.84)
        var width := f(0.23,0.44)
        _rise(p,Vector2(width,width*f(0.87,1.68)),f(0.42,0.85),width*1.7,f(-0.39,0.53))
    # Small, partly buried lobes form short trains in low channels.
    for i in rng.randi_range(5,9):
        var a := f(-PI,PI)
        var d := Vector2.from_angle(a)
        var p := d*f(0.39,0.82)
        var run := d.rotated(f(1.0,2.1))
        var w := f(0.098,0.235)
        for j in rng.randi_range(2,5):
            var q := p+run*w*(j-1)*1.02+d*f(-0.084,0.084)
            if q.length_squared()>0.93: continue
            var id := roundi(nx*(0.5+q.x*0.5))+stride*roundi(ny*(0.5+q.y*0.5))
            var r := w*f(0.54,1.14)
            _rise(q,Vector2(r,r*1.23),minf(roof[id],0.77)+r*f(0.59,1.12),r*1.61,f(-0.48,0.47))

# +Z in the local frame points into the broken foot. The pulse uses the
# same growth law with a shallow foot on each bank of its moving fault.
func slab(p: Vector3, frame: Basis, size: Vector3, film: float, moving: bool) -> void:
    pulse = moving
    axis = frame
    extent = size
    origin = p
    shift = Vector3(f(-7,7),f(-9,9),f(-5,5))
    nx = 36 if pulse else 86
    ny = 46 if pulse else 62
    stride = nx+1
    var count := stride*(ny+1)
    roof.resize(count)
    relief.resize(count)
    section.resize(count)
    outline.resize(count)
    var shear := f(-0.27,0.23)
    var tilt := Vector2(f(-0.19,0.24),f(-0.29,0.23))
    var slip := f(-0.29,0.4)
    var thickness := f(0.45,0.68)
    var square := 0.493 if pulse else f(0.36,0.49)
    for j in ny+1:
        var v := 2.0*j/ny-1.0
        for i in nx+1:
            var u := 2.0*i/nx-1.0
            var k := i+j*stride
            var q := Vector2(u*sqrt(1.0-square*v*v),v*sqrt(1.0-square*u*u))
            var grain_pos := Vector3(q.x,q.y,0)+shift
            var ridge := hills.get_noise_3dv(grain_pos)
            var chips := grain.get_noise_3dv(grain_pos)
            var fracture := q.x+q.y*shear+0.067*ridge-slip
            var shelf := smoothstep(-0.36,0.33,fracture) if not pulse else smoothstep(-0.053,0.042,fracture)
            var edge := 1.0-smoothstep(0.65,1.0,maxf(absf(u),absf(v)))
            # The two sides of the break have different inclinations.
            outline[k] = q*(1.0+ridge*(0.043 if pulse else 0.077))
            relief[k] = 0.022*ridge+0.004*chips
            var heel := thickness+q.dot(tilt)+0.19*(shelf-0.5)+0.12*ridge+0.052*chips
            heel -= 0.13*sqrt(fracture*fracture+0.06)+0.055*(1.0-edge)
            section[k] = maxf(0.16,heel) if not pulse else 0.136+0.09*ridge+0.034*chips
            roof[k] = 0.11+0.34*sqrt(maxf(0.0,1.0-q.length_squared()))+0.054*ridge
    _mantle()
    var tops := PackedVector3Array()
    var soles := PackedVector3Array()
    var sheen := PackedFloat32Array()
    var stain := PackedFloat32Array()
    var outer := PackedInt32Array()
    for i in nx: outer.append(i)
    for j in ny: outer.append(nx+j*stride)
    for i in nx: outer.append(ny*stride+nx-i)
    for j in ny: outer.append((ny-j)*stride)
    var high := -INF
    for k in count:
        var q := outline[k]
        var h := roof[k]+relief[k]
        var edge := maxf(absf(2.0*(k%stride)/nx-1.0),absf(2.0*floorf(float(k)/stride)/ny-1.0))
        var rolloff := 1.0-smoothstep(0.69,1.0,edge)
        var skirt := 0.12*sin(shift.y+4.6*q.x+q.y)+0.11*cos(5.2*q.y-2.0*q.x)
        h = lerpf(0.24*h-skirt,h,0.14+0.86*sqrt(rolloff))
        if pulse: h = lerpf(-0.02-skirt*0.33,h,0.34+0.66*rolloff)
        h = maxf(h,0.032-section[k]*0.26)
        var top := p+axis*(Vector3(q.x,q.y,-h)*extent)
        tops.append(top)
        var foot := q*(0.83 if not pulse else 0.99)
        if not pulse: foot += tilt*0.29+Vector2(0.0,0.041)
        soles.append(p+axis*(Vector3(foot.x,foot.y,section[k])*extent))
        sheen.append(0.22+0.31*h)
        stain.append(0.10+0.14*section[k])
        if h>high:
            high=h
            centre=top
    cut.finish = Color(rng.randf(),clampf(cut.roll.surface,0.18,1.0),rng.randf(),1.0)
    cut.mica = 0.0
    cut.iris = film
    _sheet(tops,sheen,stride,Cut.Face.DOME)
    cut.iris = 0.0
    _sheet(soles,stain,stride,Cut.Face.SECTION,true)
    _break(tops,soles,outer)

func _sheet(v: PackedVector3Array, values: PackedFloat32Array, width: int,
        role: int, flip := false, wrap := false) -> void:
    var normals := PackedVector3Array()
    var uv := PackedVector2Array()
    var rows := floori(float(v.size())/width)
    for j in rows:
        for i in width:
            var k := j*width+i
            var next := k+1 if i+1<width else (j*width+1 if wrap else k)
            var prev := k-1 if i>0 else (j*width+width-2 if wrap else k)
            var east := v[next]-v[prev]
            var down := v[k+width if j+1<rows else k]-v[k-width if j>0 else k]
            var n := east.cross(down) if flip else down.cross(east)
            normals.append(n.normalized())
            var local := axis.transposed()*(v[k]-origin)
            uv.append(Vector2(float(i)/(width-1)*3.0,local.z) if wrap else Vector2(local.x,local.y))
    for j in rows-1:
        for i in width-1:
            var a := j*width+i
            var b := a+1
            var c := a+width
            var d := c+1
            if flip:
                var swap := b
                b = c
                c = swap
            var tangent := (v[a+1]-v[a]).normalized() if wrap else axis.x
            _tri(v,normals,uv,values,tangent,role,a,b,c)
            _tri(v,normals,uv,values,tangent,role,c,b,d)

func _tri(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, h: PackedFloat32Array,
        t: Vector3, role: int, a: int, b: int, c: int) -> void:
    if role==Cut.Face.DOME:
        for i: int in [a,b,c]:
            cut.put(v[i],n[i],t,role,uv[i],h[i],clampf(0.26+1.62*h[i],0.42,1.0))
    else:
        var flat := (v[c]-v[a]).cross(v[b]-v[a]).normalized()
        for i: int in [a,b,c]:
            cut.put(v[i],flat.lerp(n[i],0.68).normalized(),t,role,uv[i],h[i],0.91)

# Long parallel fibres turn into a cut across the underside, never a fan.
func _break(tops: PackedVector3Array, bottoms: PackedVector3Array, edge: PackedInt32Array) -> void:
    var side := PackedVector3Array()
    var band := PackedFloat32Array()
    var layers := 4 if pulse else 11
    var waviness := PackedFloat32Array()
    rim.clear()
    for k in edge:
        rim.append(bottoms[k])
        waviness.append(f(-0.017,0.017))
    for j in layers+1:
        var r := float(j)/layers
        for i in edge.size():
            var k := edge[i]
            var p := tops[k].lerp(bottoms[k],r)
            var q := outline[k]
            if j>0 and j<layers:
                var run := sin(PI*r)
                var offset := (0.012+waviness[i]+0.024*grain.get_noise_3dv(p+shift))*run
                p += axis*Vector3(q.x,q.y,0)*offset
            var belt := 0.18*sin(4*q.x+shift.y)+0.065*grain.get_noise_3dv(p)
            side.append(p)
            band.append(clampf(1.0-r+belt,0.0,1.0))
        side.append(side[side.size()-edge.size()])
        band.append(band[band.size()-edge.size()])
    _sheet(side,band,edge.size()+1,Cut.Face.SECTION,true,true)
