## A broken, tilted strip of host rock. The upper surface is shared by the
## matrix, the crystal roots, and the approximation seen through the glass.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const ROCK := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const FIELDS := "res://assets/astra/inclusions.png"
const RAYS := 132
const LIP := 18
const WALL := 20
const BASE := 9
const PROFILE_SIZE := 80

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
var surface := PackedVector3Array()
var grid := {}
var carbonate: Vector4
var fissure: Vector4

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

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func point(x: float, z: float) -> Vector3:
    var height := slope * x - pitch * z + 0.13 * ledge.get_noise_2d(x, z)
    height += 0.051 * chisel.get_noise_2d(x, z) + 0.047 * sin(3.2 * x + phase)
    return Vector3(x, height, z)

func radial(turn: float, radius: float) -> Vector3:
    var f := fposmod(turn, 1.0) * outline.size()
    var i := floori(f)
    var p := outline[i].lerp(outline[(i + 1) % outline.size()], f - i) * radius
    return point(p.x, p.y)

func _split(turn: float, row: float) -> Vector3:
    var t := clampf((row - LIP) / WALL, 0, 1)
    var foot := clampf((row - LIP - WALL) / BASE, 0, 1)
    var r := minf(1, row / LIP) * (1.0 - foot)
    var p := radial(turn, r)
    var deep := thickness + 0.11 * sin(2.4 * p.x + 1.6 * p.z - phase)
    var fault := ledge.get_noise_3d(p.x, t * 0.45, p.z)
    var chip := chisel.get_noise_3d(p.x, t * 0.53, p.z)
    var edge := smoothstep(0.61, 1.0, r)
    var step := maxf(0.0, t - 0.34 - 0.14 * fault)
    var shrink := 0.041 * t - 0.51 * step + 0.132 * fault + 0.039 * chip
    var xz := Vector2(p.x, p.z) * (1.0 + edge * shrink) + t * slip
    var y := p.y - deep * t - 0.09 * foot + edge * (0.041 * chip + 0.055 * fault)
    return Vector3(xz.x, y, xz.y)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone", load(ROCK))
    mat.set_shader_parameter("veils", load(FIELDS))
    mat.set_shader_parameter("shelf", Vector4(width, depth, slope, pitch))
    mat.set_shader_parameter("phase", phase)
    mat.set_shader_parameter("carbonate", carbonate)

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

# Project the actual top triangles into the local XZ plane. One byte
# encodes the residual above the tilted bed, zero marks an open edge.
# This small map can be built entirely on the specimen worker.
func profile() -> ImageTexture:
    var data := PackedByteArray()
    data.resize(PROFILE_SIZE * PROFILE_SIZE)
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
                    var index := y*PROFILE_SIZE+x
                    data[index] = maxi(data[index],clampi(value,1,255))
    var image := Image.create_from_data(PROFILE_SIZE,PROFILE_SIZE,false,Image.FORMAT_R8,data)
    return ImageTexture.create_from_image(image)

# Blend only adjoining triangles in the same hemisphere. Broken ridges
# retain a visible plane change while broad chips get continuous lighting.
func _polish(mesh: Batch) -> void:
    var sum := {}
    for i in mesh.positions.size():
        var p := mesh.positions[i]
        sum[p] = sum.get(p,Vector3.ZERO) + mesh.normals[i]
    for i in mesh.positions.size():
        var n := mesh.normals[i]
        var shared: Vector3 = sum[mesh.positions[i]].normalized()
        var influence := 0.76*smoothstep(-0.2,0.82,n.dot(shared))
        mesh.normals[i] = n.lerp(shared,influence).normalized()

func bake(parent: Node3D, contact: PackedVector4Array, tint: Vector3) -> void:
    var mesh := Batch.new()
    var prev := PackedVector3Array()
    for j in LIP + WALL + BASE + 1:
        var ring := PackedVector3Array()
        var pole := j == 0 or j == LIP + WALL + BASE
        for i in RAYS:
            var turn := (i + 0.43 * (j % 2) + _f(-0.20, 0.20)) / RAYS
            var h := j + (0.0 if pole else _f(-0.24, 0.24))
            ring.append(_split(turn, h))
        if not prev.is_empty():
            for i in RAYS:
                var a := prev[i-1]
                var b := prev[i]
                var c := ring[i-1]
                var d := ring[i]
                var shade := Color(_f(0.42, 0.61), clampf((j - LIP) / float(WALL), 0, 1), 0)
                mesh.triangle(a, b, c, (b-a).cross(c-a), shade)
                mesh.triangle(b, d, c, (d-b).cross(c-b), shade)
        prev = ring
        if j == LIP+1:
            surface = mesh.positions.duplicate()
            _index()
    _polish(mesh)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite_matrix.gdshader")
    bind(mat)
    mat.set_shader_parameter("cores", contact)
    mat.set_shader_parameter("relief", load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
    mat.set_shader_parameter("fissure", fissure)
    mat.set_shader_parameter("bounce", tint)
    mesh.finish(parent, "Lode", mat)
