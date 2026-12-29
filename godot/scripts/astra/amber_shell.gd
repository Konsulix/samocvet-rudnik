## A single star-shaped solid. The surface grid and the optical lookup share
## samples, including the damage. Coordinates are octahedral, with the seam
## behind the specimen and four copies of the south pole.
extends RefCounted

const SIDE := 161

var radius: Vector3
var pose: Basis
var mesh: ArrayMesh
var boundary: ImageTexture
var age: float
var crust: Vector3
var raw: float
var volume := 0.0
var damage := 0.0
var _odd := 0

var _planes := PackedVector4Array()
var _noise := FastNoiseLite.new()
var _habit: int
var _power: float
var _bend: Vector3
var _shoulder: Vector3
var _softness: float
var _lobe: Vector3
var _cut: Vector3
var _bruises := PackedVector4Array()
var _flow_center := Vector3.ZERO
var _flow_radii := Vector3.ZERO
var _flow_fall: float
var _grids := PackedVector3Array()
var _samples := PackedFloat32Array()

func _init(recipe: Dictionary) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = recipe.form_seed
    _habit = recipe.habit
    _odd = recipe.odd
    var integ: int = recipe.integ
    damage = 0.0 if integ>=88 else (0.32 if integ>=70 else (0.64 if integ>=50 else 1.0))
    age = 0.18 + 0.82 * sqrt(r.randf())
    _power = [2.03, 3.05, 2.0, 2.42][_habit] + r.randf_range(-0.15, 0.32)
    _noise.seed = r.randi()
    _noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    _noise.frequency = 1.0
    _noise.fractal_octaves = 3
    _noise.fractal_gain = 0.38
    var a := r.randf_range(0.0, TAU)
    var incline := r.randf_range(-0.46, 0.46)
    var aspect: float = [r.randf_range(0.85, 1.34), r.randf_range(1.03, 1.46),
        r.randf_range(0.62, 0.77), r.randf_range(0.78, 1.19)][_habit]
    if _habit == 2:
        incline *= 0.68
    if _habit == 3:
        incline *= 0.5
    radius = Vector3(aspect, 1.0, minf(aspect, 1.0) * r.randf_range(0.55, 0.82))
    if _habit == 1:
        radius.z *= 0.85
    if _odd==1:
        radius *= Vector3(0.78,1.53,0.86)
    elif _odd==2:
        radius *= Vector3(1.09,1.16,1.06)
    pose = Basis.from_euler(Vector3(r.randf_range(-0.25, -0.02), r.randf_range(-0.13, 0.13), incline))
    _bend = Vector3(r.randf_range(-0.21, 0.21), r.randf_range(-0.18, 0.15), r.randf_range(-0.08, 0.08))
    _shoulder = Vector3(cos(a), sin(a), r.randf_range(-0.48, 0.26)).normalized()
    _lobe = Vector3(r.randf_range(-0.91, 0.91), 0.9, r.randf_range(-0.4, 0.3)).normalized()
    _cut = Vector3(-_shoulder.y, _shoulder.x, 0.36).normalized()
    _softness = [0.127, 0.015, 0.09, 0.047][_habit] * r.randf_range(0.72, 1.24)
    var count: int = [6, 12, 4, 9][_habit]
    for i in count:
        var t := a + (i + r.randf_range(-0.29, 0.29)) * TAU / count
        var h := r.randf_range(-0.82, 0.72)
        var axis := Vector3(cos(t), sin(t), h).normalized()
        var depth := r.randf_range(0.76, 1.09)
        if _habit == 2:
            depth += 0.14
        if _habit == 1 and i % 4 == 2:
            depth -= 0.09
        _planes.append(Vector4(axis.x, axis.y, axis.z, depth))
    # A heel of oxidised resin on an old outer face.
    crust = Vector3(cos(a + 1.15), sin(a + 1.15), r.randf_range(-0.58, 0.11)).normalized()
    if _habit == 3:
        crust = Vector3(r.randf_range(-0.85, 0.85), -1.0, -0.35).normalized()
    raw = [0.92, 0.68, 0.78, 0.58][_habit] + r.randf_range(-0.13, 0.16)
    if recipe.twin:
        # A younger run spills down one shoulder. Its axis leans in
        # towards the older run as it approaches the top.
        var s := -1.0 if r.randf() < 0.5 else 1.0
        _flow_fall = -s * r.randf_range(0.07,0.29)
        _flow_center = Vector3(s*r.randf_range(0.856,1.039),r.randf_range(-0.438,0.073),r.randf_range(0.227,0.447))
        _flow_radii = Vector3(r.randf_range(0.402,0.584),r.randf_range(0.475,0.869),r.randf_range(0.539,0.77))
    var scars := r.randi_range(3,8) if _habit == 1 else r.randi_range(0,3)
    for i in scars:
        var angle := a+r.randf_range(-1.1,1.62)
        var side := Vector3(cos(angle),sin(angle),r.randf_range(-0.49,0.81)).normalized()
        var width := r.randf_range(0.071,0.236)
        _bruises.append(Vector4(side.x,side.y,side.z,0.5*width*width))

    if damage>0.0:
        # Fixed fracture directions across condition bands. A still-open
        # polished window keeps the catalogue inclusion identifiable.
        age = lerpf(age,1.19,damage)
        raw -= 0.17*damage
        for i in 12:
            var azimuth := a+1.94*i
            var normal := Vector3(cos(azimuth),sin(azimuth),r.randf_range(-0.74,0.38)).normalized()
            var reach := r.randf_range(0.91,1.12)-0.345*damage
            if i<roundi(damage*12.0):
                _planes.append(Vector4(normal.x,normal.y,normal.z,reach))
                _bruises.append(Vector4(normal.x,normal.y,normal.z,0.008+0.026*damage))

func make_mesh() -> void:
    var arrays := surface(SIDE)
    mesh = ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

# Small casts on a host share the same sampled shape and optical lookup.
# Return their CPU arrays directly so there is no mesh readback.
func surface(side: int) -> Array:
    _sample(side)
    return _bake(side)

func relative_depth(p: Vector3) -> float:
    var u := p/radius
    return u.length()/_rho(u.normalized())

func outer_layer() -> Vector4:
    if _flow_center.x == 0.0:
        return Vector4(0.0,0.0,0.0,1.0)
    return Vector4(0.351*signf(_flow_center.x),_flow_center.y*0.45,0.074,1.24)

func _rho(v: Vector3) -> float:
    var d := v
    d.x *= 1.0 + _bend.x * v.y
    d.y *= 1.0 + _bend.y * v.x
    d.z *= 1.0 + _bend.z * v.y
    if _habit == 2:
        # Drawn-up tail, with a much rounder foot.
        var taper := 1.0 + 0.53 * v.y + 0.25 * v.y * v.y
        d.x *= taper
        d.z *= taper
    var q := pow(absf(d.x), _power) + pow(absf(d.y), _power) + pow(absf(d.z), _power)
    var length := pow(q, -1.0 / _power)
    var window := smoothstep(0.27, 0.79, v.z)+0.83*smoothstep(0.39,0.96,-v.z)
    var polished := length
    length += 0.135 * pow(maxf(v.dot(_shoulder), 0.0), 9.0)
    length += (0.25 if _habit == 2 else 0.14) * pow(maxf(v.dot(_lobe), 0.0), 18.0)
    length -= 0.17 * age * pow(maxf(v.dot(_cut), 0.0), 61.0)
    var broad := _noise.get_noise_3dv(v * 1.59)
    var hills := _noise.get_noise_3dv(v * 4.7)
    length += broad * (0.051 + 0.101 * age) + 0.029 * age * hills
    length = lerpf(length, polished + (0.002 + 0.005 * age*age)*broad, window)
    # Plane cuts meet with a variable width bevel. Keep a clearer lip on
    # the face that protected the inclusion.
    for pl in _planes:
        var slope := pl.x * v.x + pl.y * v.y + pl.z * v.z
        if slope * (length + _softness) > pl.w - 0.04:
            var cut := (pl.w + (0.018 * broad + 0.014 * hills) * age) / slope
            var k := maxf(_softness - absf(cut - length), 0.0)
            length = minf(cut, length) - k * k * (0.25 / _softness)
    if _odd==2:
        # Two viscous streams wind around the vertical axis. The interface
        # crosses the polished face and continues around the reverse.
        var phase := v.y*3.34+_bend.x*3.0
        var across := v.x*cos(phase)+v.z*sin(phase)
        length *= 0.81+0.39*across*across+0.079*v.x
    elif _odd==1:
        length *= 1.0+0.092*v.x*sin(4.5*v.y+0.8)
    var bruising := smoothstep(0.48, 0.91, v.dot(crust) + 0.33 * hills)
    # Shallow bowls left by small conchoidal flakes. Their hard lip
    # catches light even on a nearly planar face.
    for scar in _bruises:
        var delta := 1.0-v.x*scar.x-v.y*scar.y-v.z*scar.z
        if delta < scar.w:
            length -= age*0.81*sqrt(maxf(0.0,scar.w-delta))
    if _flow_center.x != 0.0:
        var ray := Vector3(v.x-_flow_fall*v.y,v.y,v.z)/_flow_radii
        var c := Vector3(_flow_center.x-_flow_fall*_flow_center.y,_flow_center.y,_flow_center.z)/_flow_radii
        var closest := c.dot(ray)/ray.length_squared()
        if closest > 0.0:
            var h2 := 1.0-(c-closest*ray).length_squared()
            if h2 > -0.41:
                var span := sqrt(0.5*(h2+sqrt(h2*h2+0.016))/ray.length_squared())
                var layer := closest + span + 0.106*broad+0.033*hills
                var overlap := 0.147 + 0.064*broad
                var seam := maxf(overlap-absf(layer-length),0.0)
                length += (maxf(layer-length,0.0)+seam*seam*0.25/overlap)*smoothstep(-0.41,0.16,h2)
    length += (0.0016 + 0.011 * bruising) * age * (1.0-window) * _noise.get_noise_3dv(v * 14.0)
    return length

func _sample(side: int) -> void:
    var edge := side-1
    _grids.resize(side * side)
    _samples.resize(side * side)
    for y in side:
        var t := (2.0 / edge) * y - 1.0
        for x in side:
            var s := (2.0 / edge) * x - 1.0
            var v := Vector3(s, t, 1.0 - absf(s) - absf(t))
            if v.z < 0.0:
                v.x = signf(s) * (1.0 - absf(t))
                v.y = signf(t) * (1.0 - absf(s))
            v = v.normalized()
            var j := x + y * side
            var f := _rho(v)
            _grids[j] = v * f
            _samples[j] = f

func _bake(side: int) -> Array:
    var edge := side-1
    var table := Image.create_empty(side, side, false, Image.FORMAT_RGBAH)
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var indices := PackedInt32Array()
    vertices.resize(side * side)
    normals.resize(side * side)
    indices.resize(edge * edge * 6)
    for y in side:
        for x in side:
            var i := y * side + x
            var p := _grids[i]
            var left := i - 1 if x else (edge - y) * side + 1
            var right := i + 1 if x < edge else (edge - y) * side + edge - 1
            var down := i - side if y else side + edge - x
            var up := i + side if y < edge else (edge - 1) * side + edge - x
            var n := (_grids[right] - _grids[left]).cross(_grids[up] - _grids[down]).normalized()
            if n.dot(p) < 0.01:
                n = p.normalized()
            table.set_pixel(x, y, Color(n.x, n.y, n.z, _samples[i]))
            vertices[i] = pose * (p * radius)
            normals[i] = pose * (n / radius).normalized()
            if x < edge and y < edge:
                var j := 6 * (y * edge + x)
                indices[j] = i
                indices[j+1] = i + side
                indices[j+2] = i + 1
                indices[j+3] = i + 1
                indices[j+4] = i + side
                indices[j+5] = i + side + 1
    for j in range(0,indices.size(),3):
        volume += vertices[indices[j]].dot(vertices[indices[j+1]].cross(vertices[indices[j+2]]))
    volume = absf(volume)/6.0
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_INDEX] = indices
    boundary = ImageTexture.create_from_image(table)
    return arrays

func pin(d: Vector3) -> Array:
    var v := d.normalized()
    return [pose * (v * _rho(v) * radius), pose * (v / radius).normalized()]
