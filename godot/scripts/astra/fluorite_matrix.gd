## A broken, tilted strip of host rock. The upper surface is shared by the
## matrix, the crystal roots, and the approximation seen through the glass.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const ROCK := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const FIELDS := "res://assets/astra/inclusions.png"
const RAYS := 156
const LIP := 18
const WALL := 24
const BASE := 15
const PROFILE_SIZE := 160

var width: float
var depth: float
var thickness: float
var slope: float
var pitch: float
var phase: float
var slip: Vector2
var outline := PackedVector2Array()
var ledge := FastNoiseLite.new()
var chisel := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var rock: Batch
var surface := PackedVector3Array()
var lip_ring := PackedVector3Array()
var grid := {}
var carbonate: Vector4
var pale := false
var fissure: Vector4
var bedding: Vector4
var softness: float
var breaks := PackedVector4Array()
var heel: Vector2
var roots := PackedVector4Array()

func _init(seed_v: int, span: float, aspect: float) -> void:
    rng.seed = seed_v ^ 0x4267bd16
    width = span
    depth = span * aspect
    thickness = _f(0.39, 0.53) * span
    slope = _f(-0.15, 0.15)
    pitch = _f(0.21, 0.32)
    phase = _f(-3.1, 3.1)
    slip = Vector2(_f(-0.24, 0.24), _f(-0.08, 0.16))
    ledge.seed = rng.randi()
    ledge.frequency = 2.8
    ledge.fractal_octaves = 3
    chisel.seed = rng.randi()
    chisel.frequency = 9.5
    chisel.fractal_octaves = 3
    var corners := rng.randi_range(10, 14)
    for i in corners:
        var a := TAU * (i + _f(-0.18, 0.18)) / corners
        outline.append(Vector2.from_angle(a) * _f(0.84, 1.11) * Vector2(width, depth))

    # A separate history keeps the crystal positions and growth sequence
    # independent of the amount of weathering and vein fill.
    var host := RandomNumberGenerator.new()
    host.seed = seed_v ^ 0x58ab1047
    carbonate = Vector4(host.randf(),host.randf(),host.randf(),host.randf())
    var dip := host.randf_range(0.23,1.10) * (-1.0 if host.randf()<0.5 else 1.0)
    var axis := Vector3(dip,1.0,host.randf_range(-0.49,0.49)).normalized()
    fissure = Vector4(axis.x,axis.y,axis.z,host.randf_range(-0.03,0.44))
    heel = Vector2.from_angle(host.randf_range(0,TAU))
    var cuts := host.randi_range(10,15)
    for i in cuts:
        var normal := Vector2.from_angle((i+host.randf_range(-0.3,0.3))*TAU/cuts)
        normal /= Vector2(width,depth)
        var top := host.randf_range(0.97,1.18)
        var drop := host.randf_range(-0.08,0.38)
        breaks.append(Vector4(normal.x,normal.y,top,drop))
    bedding = Vector4(slope+host.randf_range(-0.15,0.12),-1.0,
            -pitch+host.randf_range(-0.07,0.095),-thickness*host.randf_range(0.33,0.63))
    softness = host.randf_range(0.06,1.0)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func point(x: float, z: float) -> Vector3:
    var height := slope * x - pitch * z + 0.13 * ledge.get_noise_2d(x, z)
    height += 0.051 * chisel.get_noise_2d(x, z) + 0.047 * sin(3.2 * x + phase)
    return Vector3(x, height, z)

func _rim(turn: float) -> Vector2:
    var f := fposmod(turn, 1.0) * outline.size()
    var i := floori(f)
    return outline[i].lerp(outline[(i + 1) % outline.size()], f - i)

func radial(turn: float, radius: float) -> Vector3:
    var p := _rim(turn) * radius
    return point(p.x, p.y)

# The outer part of the slab is split by a handful of inclined planes.
# Intersect them along the ray through the original polygon. Each broken
# face then spans many neighbouring rows, even around a change of slope.
func _fracture(rim: Vector2, t: float) -> float:
    var radius := 1.0
    var toe := maxf(t-0.54,0.0)
    for plane in breaks:
        var d := plane.x*rim.x + plane.y*rim.y
        var limit := plane.z - plane.w*t
        if d*radius > limit:
            radius = limit/d
    return radius - toe*(0.15+0.12*carbonate.y)

func _split(turn: float, row: float) -> Vector3:
    var t := clampf((row - LIP) / WALL, 0, 1)
    var foot := clampf((row - LIP - WALL) / BASE, 0, 1)
    var r := minf(1, row / LIP) * (1.0 - foot)
    var rim := _rim(turn)
    var edge := smoothstep(0.54,1.0,r)
    var q := rim*r
    var xz := q * lerpf(1.0,_fracture(rim,t),maxf(edge,t)) + slip*(0.62*t)
    var dip := Vector2(slope,-pitch)
    var skin := point(xz.x,xz.y).y - xz.dot(dip)
    # A flatter fracture on the back cuts across the growth face. Sample
    # roughness in the new coordinates, not by stretching the top down.
    var heel_noise := ledge.get_noise_2d(xz.x+1.9,xz.y)
    var base := -thickness + 0.29*slip.dot(xz) + 0.068*heel_noise
    var slab := xz.dot(heel)
    base += 0.49 * maxf(0.0,absf(slab)-0.53*width)
    base += 0.38 * maxf(0.0,xz.dot(heel.orthogonal())-0.21*slab-0.53*width)
    base = minf(-0.20,base)
    var h := lerpf(skin,base,t)
    var broad := ledge.get_noise_3d(xz.x, h, xz.y)
    var chip := chisel.get_noise_3d(xz.x, h, xz.y)
    # The softer bed recedes where it reaches a side wall. A second,
    # crossing joint leaves a narrower groove with a broken iron seam.
    var sample_point := Vector4(xz.x,xz.dot(dip)+h,xz.y,1.0)
    var parting := bedding.dot(sample_point) + 0.042*broad + 0.012*chip
    var joint := fissure.dot(sample_point) + 0.019*broad
    var split := maxf(0.0,1.0-absf(parting)*18.0)
    var opening := maxf(0.0,1.0-absf(joint)*24.0)
    var wear := smoothstep(0.04,0.23,t)
    var inset := 0.043*broad + 0.025*chip
    var erosion := clampf(softness + 0.55*broad,0.02,1.0)
    inset -= wear*(split*(0.045+0.048*chip)*erosion + 0.020*opening)
    inset -= wear*erosion*0.032*smoothstep(-0.02,0.042,parting)
    xz += q * (edge * inset)
    var y := xz.dot(dip) + h + (0.013+0.016*wear)*(edge+foot)*chip
    return Vector3(xz.x, y, xz.y)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone", load(ROCK))
    mat.set_shader_parameter("veils", load(FIELDS))
    mat.set_shader_parameter("shelf", Vector4(width, depth, slope, pitch))
    mat.set_shader_parameter("phase", phase)
    mat.set_shader_parameter("carbonate", carbonate)
    mat.set_shader_parameter("pale", pale)

# Small crystals are only a few millimetres high. Ground them against the
# actual displaced triangles, using a local spatial index for vertical rays.
func _bucket(p: Vector3) -> Vector2i:
    return Vector2i(floori(p.x * 9), floori(p.z * 9))

func _index() -> void:
    for i in range(0,surface.size(),3):
        var a := surface[i]
        var b := surface[i+1]
        var c := surface[i+2]
        var low := _bucket(a.min(b).min(c))
        var high := _bucket(a.max(b).max(c))
        for x in range(low.x,high.x+1):
            for z in range(low.y,high.y+1):
                var cell := Vector2i(x,z)
                if not grid.has(cell):
                    grid[cell] = []
                grid[cell].append(i)

func pin(p: Vector3) -> Vector3:
    var y := -INF
    for i: int in grid.get(_bucket(p),[]):
        var a := surface[i]
        var u := surface[i+1] - a
        var v := surface[i+2] - a
        var w := p - a
        var area := u.x*v.z - u.z*v.x
        if absf(area) < 1e-8:
            continue
        var s := (w.x*v.z - w.z*v.x) / area
        var t := (u.x*w.z - u.z*w.x) / area
        if s >= -0.00001 and t >= -0.00001 and s+t <= 1.00001:
            y = maxf(y, a.y + s*u.y + t*v.y)
    return Vector3(p.x,y,p.z)

# Contact disks are projected in local units. A very thin grain still
# covers a texel at the widest end of the range of slab sizes.
func shade_root(p: Vector3, radius: float, opacity: float) -> void:
    roots.append(Vector4(p.x,p.z,maxf(0.026,radius),opacity))

# The red channel is the ray intercept above the tilted bed (zero = air).
# Green holds shadows from the contact minerals. Keep both in the same
# worker-built texture, including for the view through clear fluorite.
func profile() -> ImageTexture:
    var data := PackedByteArray()
    data.resize(PROFILE_SIZE * PROFILE_SIZE * 2)
    var scale2 := Vector2(PROFILE_SIZE / (2.4*width), PROFILE_SIZE / (2.4*depth))
    var offset := Vector2.ONE * (0.5*PROFILE_SIZE - 0.5)
    var normal := Vector3(-slope,1,pitch)
    for i in range(0,surface.size(),3):
        var a := surface[i]
        var b := surface[i+1]
        var c := surface[i+2]
        var p := Vector2(a.x,a.z)*scale2 + offset
        var q := Vector2(b.x,b.z)*scale2 + offset
        var r := Vector2(c.x,c.z)*scale2 + offset
        var low := Vector2i(p.min(q).min(r).ceil()).max(Vector2i.ZERO)
        var high := Vector2i(p.max(q).max(r).floor()).min(Vector2i.ONE*(PROFILE_SIZE-1))
        var u := q-p
        var v := r-p
        var area := u.cross(v)
        if low.x > high.x or low.y > high.y or absf(area) < 1e-8:
            continue
        var base := normal.dot(a)
        var dh := Vector2(normal.dot(b-a),normal.dot(c-a))
        for y in range(low.y,high.y+1):
            for x in range(low.x,high.x+1):
                var w := Vector2(x,y)-p
                var st := Vector2(w.cross(v),u.cross(w)) / area
                if st.x >= -0.00001 and st.y >= -0.00001 and st.x+st.y <= 1.00001:
                    var value := roundi((0.5+2.0*(base+st.dot(dh)))*255.0)
                    var index := 2*(y*PROFILE_SIZE+x)
                    data[index] = maxi(data[index],clampi(value,1,255))
    for root in roots:
        var center := Vector2(root.x,root.y)*scale2 + offset
        var span := root.z*scale2
        var low := Vector2i((center-span).floor()).max(Vector2i.ZERO)
        var high := Vector2i((center+span).ceil()).min(Vector2i.ONE*(PROFILE_SIZE-1))
        for y in range(low.y,high.y+1):
            for x in range(low.x,high.x+1):
                var d := ((Vector2(x,y)-center)/span).length_squared()
                if d >= 1.0:
                    continue
                var at := 2*(y*PROFILE_SIZE+x)+1
                var cover := root.w*(1.0-d)*(1.0-d)
                data[at] = roundi(lerpf(data[at],255,cover))
    var image := Image.create_from_data(PROFILE_SIZE,PROFILE_SIZE,false,Image.FORMAT_RG8,data)
    return ImageTexture.create_from_image(image)

# Blend only adjoining triangles in the same hemisphere. Broken ridges
# retain a visible plane change while broad chips get continuous lighting.
func _polish(mesh: Batch) -> void:
    var sum := {}
    var edges := {}
    for i in mesh.positions.size():
        var p := mesh.positions[i]
        sum[p] = sum.get(p,Vector3.ZERO) + mesh.normals[i]
        # The closed triangle fan visits each outward edge once. Give
        # short edges as much weight as long ones at the ends of a chip.
        var next := i-2 if i%3 == 2 else i+1
        var e := (mesh.positions[next]-p).normalized()
        edges[p] = edges.get(p,Vector4.ZERO) + Vector4(e.x,e.y,e.z,1.0)
    for i in mesh.positions.size():
        var p := mesh.positions[i]
        var n := mesh.normals[i]
        var shared: Vector3 = sum[p].normalized()
        var fan: Vector4 = edges[p]
        var concavity := shared.dot(Vector3(fan.x,fan.y,fan.z))/fan.w
        # All copies of a vertex must use the same scan coordinates. A
        # sharp change in lighting normal needn't cut the grain in half.
        var edge := clampf(0.50-2.0*concavity+0.18*(mesh.tints[i].r-0.5),0.0,1.0)
        mesh.tints[i] = Color(absf(shared.x),absf(shared.y),absf(shared.z),edge)
        var influence := 0.89*smoothstep(-0.24,0.64,n.dot(shared))
        mesh.normals[i] = n.lerp(shared,influence).normalized()

# Join neighbouring rings, advancing the edge whose angular midpoint
# comes first. Equal rings keep the original diagonal and random stream.
func _join_rings(mesh: Batch, outer: PackedVector3Array, inner: PackedVector3Array) -> void:
    var i := 0
    var j := 0
    var m := outer.size()
    var n := inner.size()
    var shade := Color.BLACK
    while i < m or j < n:
        var a := outer[i-1]
        var c := inner[j-1]
        var b: Vector3
        if (2*i+1)*n <= (2*j+1)*m:
            b = outer[i]
            i += 1
            shade.r = _f(0.42,0.61)
        else:
            b = inner[j]
            j += 1
        mesh.triangle(a, b, c, (b-a).cross(c-a), shade)

func _block(survey: Callable) -> Batch:
    var mesh := Batch.new()
    var prev := PackedVector3Array()
    for j in LIP + WALL + BASE + 1:
        var ring := PackedVector3Array()
        var pole := j == 0 or j == LIP + WALL + BASE
        # The underside shrinks toward a single pole. Thin the rings
        # with their perimeter to avoid a star of long, narrow faces.
        var left := LIP + WALL + BASE - j
        var rays := clampi(roundi(float(left)*RAYS/BASE),1,RAYS)
        for i in rays:
            var turn := (i + 0.30 * (j % 2) + _f(-0.14, 0.14)) / rays
            var rim := j == LIP or j == LIP + WALL
            var h := j + (0.0 if pole or rim else _f(-0.18, 0.18))
            ring.append(_split(turn, h))
        if not prev.is_empty():
            _join_rings(mesh, prev, ring)
        prev = ring
        if j == LIP:
            lip_ring = ring
        if j == LIP+1:
            surface = mesh.positions.duplicate()
            _index()
    if survey.is_valid() and not survey.call(mesh.positions): return null
    return mesh

# Extend the outline and its fracture planes together. The height field,
# thickness and crystal roots stay in their original coordinates.
func _more_lip(across: float, front: float, back: float) -> void:
    width *= across
    depth *= maxf(front,back)
    for i in outline.size():
        var p := outline[i]
        outline[i] = p*Vector2(across,front if p.y>0.0 else back)
    for i in breaks.size():
        var f := breaks[i]
        f.x /= across
        f.y /= front if f.y>0.0 else back
        breaks[i] = f

func bake(parent: Node3D, contact: PackedVector4Array, tint: Vector3,
        survey: Callable = Callable(), kind := "medium") -> ShaderMaterial:
    var start := rng.state
    match kind:
        "medium": _more_lip(1.30,1.55,1.33)
        "wide": _more_lip(1.68,2.03,1.70)
    var mesh := _block(survey)
    while mesh == null:
        rng.state = start
        grid.clear()
        if kind == "compact":
            _more_lip(1.075,1.32,1.16)
        else:
            _more_lip(1.09,1.14,1.10)
        mesh = _block(survey)
    rock = mesh
    _polish(mesh)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite_matrix.gdshader")
    bind(mat)
    mat.set_shader_parameter("cores", contact)
    mat.set_shader_parameter("relief", load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
    mat.set_shader_parameter("fissure", fissure)
    mat.set_shader_parameter("bedding", bedding)
    mat.set_shader_parameter("softness", softness)
    mat.set_shader_parameter("bounce", tint)
    mesh.finish(parent, "Lode", mat, "base")
    parent.set_meta("rock_mineral","chalk" if pale else "graphite")
    return mat
