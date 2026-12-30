## Indexed patches in the animal's flat anatomical coordinates.
## Bending the complete specimen before calculating tangents keeps the
## shield, the eye facets and the joint margins on the same curved surface.
extends RefCounted

var p := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
var pose := Transform3D.IDENTITY
var bend := 0.0
var sway := 0.0
var skew := 0.0
var crush := 1.0
var wear := 0.0
var weather := FastNoiseLite.new()

func setup(sd: int, rough: float) -> void:
    weather.seed = sd
    weather.frequency = 6.4
    weather.fractal_octaves = 3
    wear = rough

func world(v: Vector3) -> Vector3:
    v.x += sway * (v.y*v.y - 0.53) + skew * v.z
    v.z *= crush
    if bend != 0.0:
        var a := bend * v.y
        var radius := 1.0/bend
        v.y = sin(a) * (radius + v.z)
        v.z = cos(a) * (radius + v.z) - radius
    return pose * v

func add(v: Vector3, dye: Color) -> void:
    if wear > 0.0:
        var relief := weather.get_noise_3dv(v)
        v.z += wear * relief
        v.x += wear * relief * 0.42
    p.append(world(v))
    c.append(dye)

# Sharp, world-space break faces in the final deformed surface.
func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, tint: Color) -> void:
    var k := p.size()
    var normal := (b-a).cross(e-a).normalized()
    p.append(a)
    p.append(b)
    p.append(d)
    p.append(e)
    for i in 4:
        n.append(normal)
        c.append(tint)
    quad(k,k+1,k+2,k+3)

# Every patch is laid out in rows. Normals are evaluated across both
# neighbours, including the seam of a closed ring. Godot fronts are CW.
func patch(cols: int, rows: int, flip := false, wrap := false) -> void:
    var start := p.size() - cols * rows
    n.resize(p.size())
    var count := cols if wrap else cols - 1
    var i := start
    for y in rows:
        var dy0 := 0 if y == 0 else cols
        var dy1 := 0 if y == rows-1 else cols
        for x in cols:
            var right := i+1 if x < cols-1 else (i+1-cols if wrap else i)
            var left := i-1 if x > 0 else (i+cols-1 if wrap else i)
            var h := (p[right] - p[left]).cross(p[i+dy1] - p[i-dy0]).normalized()
            n[i] = -h if flip else h
            if y+1 < rows and x < count:
                quad(i, right, right+cols, i+cols, flip)
            i += 1

func quad(a: int, b: int, d: int, e: int, flip := false) -> void:
    ix.append(a)
    ix.append(b if flip else e)
    ix.append(e if flip else b)
    ix.append(b)
    ix.append(d if flip else e)
    ix.append(e if flip else d)

# Join the boundaries of equally sampled dorsal and ventral plates.
func rim(cols: int, rows: int) -> void:
    var gap := cols*rows
    var first := p.size()-2*gap
    var last := first+gap-1
    for i in cols-1:
        var a := first+i
        var b := last-i
        quad(a, a+gap, a+gap+1, a+1)
        quad(b, b+gap, b+gap-1, b-1)
    for i in rows-1:
        var a := first+i*cols
        var b := last-i*cols
        quad(a, a+cols, a+gap+cols, a+gap)
        quad(b, b-cols, b+gap-cols, b+gap)

# Ellipsoid or cap in a local orthogonal frame. The final row is welded
# to one pole, so a crown has no pinwheel of zero-area triangles.
func bead(center: Vector3, axes: Basis, tint: Color, sides: int, rings: int, start := -0.62, edge := 0.65) -> void:
    for j in rings:
        var a := lerpf(start, PI*0.5, float(j)/rings)
        var row := tint
        row.r *= lerpf(edge, 1.0, smoothstep(start, 0.98, a))
        for i in sides:
            var t := i*TAU/sides
            add(center + axes * Vector3(cos(t)*cos(a),sin(t)*cos(a),sin(a)), row)
    patch(sides,rings,false,true)
    var top := p.size()
    add(center + axes.z,tint)
    var apex := Vector3.ZERO
    for i in sides:
        var a := top-sides+i
        var b := top-sides+(i+1)%sides
        apex += (p[a]-p[top]).cross(p[b]-p[top])
        ix.append(a)
        ix.append(top)
        ix.append(b)
    n.append(apex.normalized())

# The indexed triangles are already in the final deformed coordinates.
# Use the common tetrahedral volume convention, even on a rolled shell.
func volume() -> float:
    var six := 0.0
    for i in range(0,ix.size(),3):
        six += p[ix[i]].dot(p[ix[i+1]].cross(p[ix[i+2]]))
    return absf(six)/6.0

func emit(root: Node3D, label: String, mat: Material) -> void:
    if ix.is_empty(): return
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = p
    data[Mesh.ARRAY_NORMAL] = n
    data[Mesh.ARRAY_COLOR] = c
    data[Mesh.ARRAY_INDEX] = ix
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var part := MeshInstance3D.new()
    part.mesh = mesh
    part.name = label
    root.add_child(part)
