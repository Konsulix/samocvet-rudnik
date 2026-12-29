## Broken marine sediment enclosing the heel of a nodule. Work in a
## common bedding frame so strata continue across separate cleavages.
extends RefCounted

class Block:
    var center: Vector3
    var bounds: Vector3
    var planes := PackedVector4Array()
    var cuts: int
    var chip: float
    var patina := PackedFloat32Array()

const SIZE := Vector2i(128,96)
const DENSITY := 32.0
const OUTSIDE := 2.5
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _blocks: Array[Block] = []
var _pose: Basis
var _marl: bool
var _side: float
var _wrap: bool
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _mask := PackedColorArray()
var _indices := PackedInt32Array()

# The wide fish needs to know which shoulder will be behind the lip
# before it is fitted. The block builder continues from the same draw.
static func profile(rng: RandomNumberGenerator, bed_seed: int) -> Dictionary:
    rng.seed = bed_seed
    var marl := rng.randf() < 0.43
    var side := -1.0 if rng.randf() < 0.5 else 1.0
    return {marl=marl,side=side,wrap=rng.randf()<0.46}

func attach(root: Node3D, bed_seed: int, shell: RefCounted, resin: ShaderMaterial, share: Dictionary) -> void:
    var bed := profile(_rng,bed_seed)
    _marl = bed.marl
    _side = bed.side
    _wrap = bed.wrap
    _pose = Basis.from_euler(Vector3(_rng.randf_range(-0.02,0.22),
        _rng.randf_range(-0.23,0.22),_side * (_rng.randf_range(0.25,0.56) if _wrap else _rng.randf_range(-0.21,0.24))))
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    _noise.frequency = 1.0
    _noise.fractal_octaves = 3
    _noise.fractal_gain = 0.54
    _noise.seed = _rng.randi()
    var factor: float = {"compact":0.89,"medium":1.08,"wide":1.25}[share.kind]
    _layout(shell.radius.x*factor,shell)
    for rock in _blocks:
        _split(rock)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = _vertices
    arrays[Mesh.ARRAY_NORMAL] = _normals
    arrays[Mesh.ARRAY_COLOR] = _mask
    arrays[Mesh.ARRAY_INDEX] = _indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var m := ShaderMaterial.new()
    m.shader = load("res://shaders/astra/amber_bed.gdshader")
    m.set_shader_parameter("sediment_scan", load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    m.set_shader_parameter("fields", resin.get_shader_parameter("fields"))
    m.set_shader_parameter("boundary", shell.boundary)
    m.set_shader_parameter("pose", _pose)
    m.set_shader_parameter("to_amber", shell.pose.transposed())
    m.set_shader_parameter("radius", shell.radius)
    m.set_shader_parameter("marl", 1.0 if _marl else 0.0)
    m.set_shader_parameter("offset", Vector2(_rng.randf(),_rng.randf()))
    m.set_shader_parameter("scale", _rng.randf_range(0.57,0.88))
    mesh.surface_set_material(0,m)
    var host := MeshInstance3D.new()
    host.name = "Marl" if _marl else "Shale"
    host.mesh = mesh
    host.set_meta("base",true)
    root.add_child(host)
    root.set_meta("rock_mineral","marl" if _marl else "shale")
    resin.set_shader_parameter("embedded", true)
    resin.set_shader_parameter("to_bed", _pose.transposed() * shell.pose)
    var heights := _heights()
    resin.set_shader_parameter("relief",ImageTexture.create_from_image(heights))
    # Integrate the union of the bed columns once. Subtract the part
    # occupied by the amber, approximated by its fitted ellipsoid.
    var frame: Basis = shell.pose.transposed()*_pose
    var up: Vector3 = frame.y/shell.radius
    var a := up.length_squared()
    var total := 0.0
    for y in SIZE.y:
        for x in SIZE.x:
            var h := heights.get_pixel(x,y)
            if h.r<=h.g: continue
            var p: Vector3 = (frame.x*(x+0.5-SIZE.x*0.5)+frame.z*(y+0.5-SIZE.y*0.5))/(DENSITY*shell.radius)
            var half_b := up.dot(p)
            var disc := half_b*half_b-a*(p.length_squared()-1.0)
            var taken := 0.0
            if disc>0.0:
                var t := sqrt(disc)
                taken = maxf(0.0,minf(h.r,(-half_b+t)/a)-maxf(h.g,(-half_b-t)/a))
            total += h.r-h.g-taken
    root.set_meta("rock_volume",total/(DENSITY*DENSITY))

func _layout(width: float, shell: RefCounted) -> void:
    var w := width*_rng.randf_range(0.94,1.12) + (0.092 if _wrap else 0.17)
    var shoulder := _rng.randf_range(0.43,0.63) if _wrap else _rng.randf_range(0.22,0.46)
    var z := _rng.randf_range(0.657,0.873)
    var h := _rng.randf_range(0.312,0.466)
    # Main slab, one upturned broken wall, a wedge under the foot.
    _block(Vector3(0.021*_side,-0.512-h,-0.059),Vector3(w,h,z),13,0.065)
    _block(Vector3(_side*w*0.733,-0.84+shoulder*0.61,-0.139),
        Vector3(w*_rng.randf_range(0.336,0.489),shoulder,z*_rng.randf_range(0.77,1.06)),10,0.051)
    _block(Vector3(-_side*w*0.19,-0.68-h*1.07,-0.124),
        Vector3(0.7*w,0.252,z*0.87),8,0.049)
    # The lips are seated on sampled positions of the actual nodule.
    # They reach forward by different amounts, breaking its contour.
    var local := _pose.transposed()
    var u := Vector3(_side*0.74, -0.317 if _wrap else -0.64, 0.51)
    var v := Vector3(-_side*_rng.randf_range(0.29,0.694),-0.751,0.577)
    var lip: Vector3 = local*shell.pin((shell.pose.transposed()*(_pose*u))/shell.radius)[0]
    var sill: Vector3 = local*shell.pin((shell.pose.transposed()*(_pose*v))/shell.radius)[0]
    _block(lip+Vector3(_side*0.061,-0.171,0.014),
        Vector3(w*_rng.randf_range(0.204,0.385),0.292,0.264),8,0.036)
    _block(sill+Vector3(-_side*0.08,-0.153,0.014),
        Vector3(w*_rng.randf_range(0.32,0.51),_rng.randf_range(0.178,0.274),0.237),8,0.041)
    if _wrap:
        _block(lip+Vector3(_side*0.129,0.023,-0.197),
            Vector3(0.207,0.312,0.329),7,0.032)
    else:
        _block(Vector3(-w*0.65*_side,-0.683,-0.087),
            Vector3(0.422*w,0.295,0.535),7,0.032)
    var n := _rng.randi_range(4,7)
    for i in n:
        var x := _rng.randf_range(-0.79,0.85)*w
        var span := _rng.randf_range(0.117,0.288)
        var front := z*(0.756 - 0.196*absf(x/w))
        var y := -0.861 + _rng.randf_range(-0.161,0.16)
        _block(Vector3(x,y,front),Vector3(span*1.28,span*0.48,span*0.89),5,0.02)

func _plane(b: Block, axis: Vector3, d: float, exposure: float) -> void:
    var n := axis.normalized() / b.bounds
    var h := d/n.length()
    n = n.normalized()
    b.planes.append(Vector4(n.x,n.y,n.z,h+n.dot(b.center)))
    b.patina.append(exposure)

func _block(at: Vector3, half: Vector3, cuts: int, chip: float) -> void:
    var b := Block.new()
    b.center = at
    b.bounds = half
    b.cuts = cuts
    b.chip = chip
    var yaw := _rng.randf_range(-0.45,0.45)
    var inclination := _rng.randf_range(-0.29,0.25)
    var tilt := _rng.randf_range(-0.08,0.23)
    _plane(b, Vector3(inclination,1.0,tilt),_rng.randf_range(0.77,1.01),_rng.randf_range(0.44,0.87))
    _plane(b, Vector3(-inclination*0.4,-1.0,0.17),_rng.randf_range(0.72,0.99),0.34)
    var sides := _rng.randi_range(6,9)
    for i in sides:
        var a := yaw+(i+_rng.randf_range(-0.217,0.217))*TAU/sides
        var t := _rng.randf_range(-0.31,0.31)
        _plane(b, Vector3(cos(a),t,sin(a)),_rng.randf_range(0.75,1.083),_rng.randf_range(0.06,0.92))
    for j in 9:
        var a := yaw+(j+_rng.randf_range(-0.42,0.42))*TAU/9.0
        var t := _rng.randf_range(0.39,1.34)*(1.0 if j%2 else -1.0)
        _plane(b, Vector3(cos(a),t,sin(a)),_rng.randf_range(0.83,1.25),_rng.randf_range(0.02,0.61))
    if not _blocks.is_empty():
        _seat(b)
    _blocks.append(b)

# Require a common interior point with an earlier block even after
# displacement. A centre chord gives a conservative test without a tree.
func _reach(b: Block, axis: Vector3) -> float:
    var t := 4.0
    for pl in b.planes:
        var n := Vector3(pl.x,pl.y,pl.z)
        var slope := n.dot(axis)
        if slope > 0.0001:
            t = minf(t, (pl.w-n.dot(b.center)-b.chip*0.97)/slope)
    return maxf(t,0.0)

func _seat(b: Block) -> void:
    var best := INF
    var jump := Vector3.ZERO
    for parent in _blocks:
        var delta := parent.center-b.center
        var axis := delta.normalized()
        var gap := delta.length()-_reach(b,axis)-_reach(parent,-axis)
        if gap <= 0.0:
            return
        if gap < best:
            best = gap
            jump = axis*(gap+0.009)
    b.center += jump
    for i in b.planes.size():
        var pl := b.planes[i]
        pl.w += Vector3(pl.x,pl.y,pl.z).dot(jump)
        b.planes[i] = pl

func _split(b: Block) -> void:
    for i in b.planes.size():
        var own := b.planes[i]
        var n := Vector3(own.x,own.y,own.z)
        var start := b.center+n*(own.w-n.dot(b.center))
        var x := n.cross(Vector3.UP if absf(n.y)<0.95 else Vector3.RIGHT).normalized()*3.0
        var y := n.cross(x)
        var polygon := PackedVector3Array([start-x-y,start+x-y,start+x+y,start-x+y])
        for j in b.planes.size():
            if j == i:
                continue
            var clip := b.planes[j]
            var normal := Vector3(clip.x,clip.y,clip.z)
            var v := polygon[-1]
            var t := normal.dot(v)-clip.w
            var out := PackedVector3Array()
            for u in polygon:
                var s := normal.dot(u)-clip.w
                if (s < 0.0) != (t < 0.0):
                    out.append(v.lerp(u,t/(t-s)))
                if s < 0.0:
                    out.append(u)
                v = u
                t = s
            polygon = out
            if polygon.size() < 3:
                break
        if polygon.size() < 3:
            continue
        var center := Vector3.ZERO
        for p in polygon:
            center += p
        center /= polygon.size()
        for k in polygon.size():
            _fan(b,n,center,polygon[k-1],polygon[k],b.patina[i])

func _scar(p: Vector3) -> float:
    return _noise.get_noise_3dv(p*5.31)+0.45*_noise.get_noise_3dv(p*Vector3(10.41,23.12,12.76))

func _fan(b: Block, normal: Vector3, a: Vector3, c: Vector3, d: Vector3, patina: float) -> void:
    var n := b.cuts
    for i in range(n+1):
        for j in range(n-i+1):
            var p := a+(c-a)*(float(i)/n)+(d-a)*(float(j)/n)
            var offset := _scar(p)
            p += (p-b.center).normalized() * (offset*b.chip)
            var v := _vertices.size()
            _vertices.append(_pose*p)
            _normals.append(_pose*normal)
            _mask.append(Color(patina,_occlusion(p,b),0.5+offset*0.46,1.0))
            if i+j<n:
                _indices.append(v)
                _indices.append(v+1)
                _indices.append(v+n+1-i)
                if i+j<n-1:
                    _indices.append(v+n+1-i)
                    _indices.append(v+1)
                    _indices.append(v+n+2-i)

# Precompute the narrow shadow between pressure-broken blocks.
func _occlusion(p: Vector3, self_block: Block) -> float:
    var dist := 0.218
    for b in _blocks:
        if b == self_block:
            continue
        var edge := (p-b.center).abs()-b.bounds*1.24
        if edge.x>dist or edge.y>dist or edge.z>dist:
            continue
        var h := -4.0
        for plane in b.planes:
            h = maxf(h,p.x*plane.x+p.y*plane.y+p.z*plane.z-plane.w)
            if h>=dist:
                break
        dist = minf(h,dist)
    return sqrt(clampf((dist+0.013)/0.231,0.0,1.0))

# A column through the same half-spaces supplies the floor for refracted
# rays. Both limits are stored to avoid casting the bed into the open air.
func _heights() -> Image:
    var img := Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGBAH)
    img.fill(Color(-OUTSIDE,OUTSIDE,0,0))
    for rock in _blocks:
        var c := Vector2(rock.center.x,rock.center.z)*DENSITY + Vector2(SIZE)*0.5
        var span := Vector2(rock.bounds.x,rock.bounds.z)*DENSITY*1.46
        var lo := Vector2i(c-span).max(Vector2i.ZERO)
        var hi := (Vector2i(c+span)+Vector2i.ONE).min(SIZE)
        for y in range(lo.y,hi.y):
            var z := (y+0.5-SIZE.y*0.5)/DENSITY
            for x in range(lo.x,hi.x):
                var u := (x+0.5-SIZE.x*0.5)/DENSITY
                var high := OUTSIDE
                var low := -OUTSIDE
                var face := 0.0
                for plane in rock.planes:
                    var f := plane.w-u*plane.x-z*plane.z
                    if plane.y>0.0001:
                        if f<high*plane.y:
                            high = f/plane.y
                            face = plane.y
                    elif plane.y< -0.0001:
                        low = maxf(low,f/plane.y)
                    elif f<0.0:
                        high = -OUTSIDE
                    if high<=low:
                        break
                if high>low:
                    var data := img.get_pixel(x,y)
                    high += _scar(Vector3(u,high,z))*rock.chip
                    if high>data.r:
                        data.r = high
                        data.b = face
                        data.a = 1.0
                    data.g = minf(data.g,low)
                    img.set_pixel(x,y,data)
    return img
