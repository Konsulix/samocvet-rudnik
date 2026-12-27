## A broken, dipping mass, weathered after it broke along several joints.
## Coordinates of the upper contact are shared with the crystal layout.
extends RefCounted

const GRID := Vector3i(48,24,36)
const Group := preload("res://scripts/astra/realgar_group.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Relief := preload("res://scripts/astra/realgar_relief.gd")
const MARBLE := preload("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg")
const CLIFF := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const RELIEF := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var plan: Group
var batch := Batch.new()
var layer: Vector3
var shift: Vector3
var joint: Vector3
var split: float
var relief: float
var profile: Relief

func r(a: float, b: float) -> float:
    return rng.randf_range(a, b)

func _init(group: Group) -> void:
    plan = group
    rng.seed = hash([plan.sd,"wall"])
    noise.seed = rng.randi_range(0, 2147483646)
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 3
    noise.fractal_gain = 0.53
    noise.frequency = 2.04
    var a := r(0.0, TAU)
    layer = Vector3(r(-0.49,0.49), 1.0, r(-0.41,0.42)).normalized()
    joint = Vector3(cos(a), r(-0.64, 0.44), sin(a))
    split = r(-0.35, 0.35)
    relief = r(0.74, 1.23)
    shift = Vector3(r(0, 1), r(0, 1), r(0, 1))
    var s := plan.spread
    _lump(Vector3.DOWN * 0.49 * s.y, Vector3(s.x, s.y*0.5, s.z),
            Basis(Vector3.UP, r(-0.21, 0.21)), GRID, true)
    profile = Relief.new(s)
    profile.raster(batch.positions,batch.indices)
    var before := batch.indices.size()
    # Inclined flakes at the edges of the break have one common
    # cleavage direction and unequal setbacks into the parent.
    var reef := r(0.14, 2.9)
    var count := rng.randi_range(3, 7)
    for i in count:
        var theta := reef + TAU*i/count + r(-0.33, 0.36)
        var span := r(0.14, 0.37)
        var size := Vector3(span, span*r(0.39, 0.93), span*r(0.44, 0.89))
        var p := Vector3(cos(theta)*s.x*r(0.57, 0.81), -s.y*r(0.21, 0.68),
                sin(theta)*s.z*r(0.63, 0.83))
        # Every large flake starts inside the parent. The profile is
        # already in specimen space, the lump builder adds dip later.
        for attempt in 8:
            var upper := profile.sample_y(p)
            var lower := profile.sample_y(p,true)
            if upper-lower > 0.094:
                var drop := plan.dip.dot(Vector2(p.x,p.z))
                p.y = clampf(p.y+drop,lower+0.039,upper-0.039)-drop
                break
            p.x *= 0.89
            p.z *= 0.89
        var frame := Basis(Vector3.UP, PI*0.5-theta+r(-0.37, 0.42))
        frame = frame.rotated(frame.x, r(-0.64, 0.42)).rotated(frame.z, r(-0.33, 0.48))
        _lump(p, size, frame, Vector3i(14, 7, 9), false)
    profile.raster(batch.positions,batch.indices,before)
    before = batch.indices.size()
    # Loose cleavages concentrate along short stretches of one seam.
    for i in rng.randi_range(2, 4):
        var theta := r(-0.49, 3.76)
        var p := Vector3(cos(theta)*s.x*0.69, -0.035, sin(theta)*s.z*0.68)
        for j in rng.randi_range(4, 9):
            var span := r(0.045, 0.145)
            var size := Vector3(span, span*r(0.54, 1.12), span*r(0.48, 0.96))
            var pos := p + Vector3(r(-0.21, 0.21), r(-0.055, 0.0), r(-0.18, 0.18))
            var frame := Basis(Vector3.UP, r(0, TAU)).rotated(Vector3.RIGHT, r(-0.7, 0.68))
            var top := profile.sample_y(pos)
            if top > -0.37 and top-profile.sample_y(pos,true) > 0.06:
                pos.y = top-plan.dip.dot(Vector2(pos.x,pos.z))-minf(size.y*0.35,0.043)
                _lump(pos, size, frame, Vector3i(4, 4, 4), false)
    profile.raster(batch.positions,batch.indices,before)
    _attach()

func _attach() -> void:
    var down := Vector3(plan.dip.x,-1,plan.dip.y)
    for i in plan.bodies.size():
        var body := plan.bodies[i]
        if i >= plan.rooted:
            var neck := body.origin + body.axes.y*body.radius*0.47+Vector3.UP*0.096
            var contact := neck
            if plan.shape >= Group.Form.CAGE:
                # On a narrow pedestal the ledge can lie below the
                # heel cut. Put a point on the axis inside solid rock.
                for attempt in 12:
                    var top := profile.sample_y(contact)
                    var bed := plan.seat(contact.x,contact.z).y-0.36*plan.spread.y
                    if top-maxf(bed,profile.sample_y(contact,true)) > 0.057:
                        contact.y = top
                        break
                    contact *= 0.84
                body.origin = contact-Vector3.UP*0.026-body.axes.y*body.radius*body.high*0.07
            else:
                for attempt in 6:
                    var top := profile.sample_y(contact)
                    if top > -0.34:
                        contact.y = top
                        break
                    contact *= 0.91
                body.origin += contact-neck+Vector3.UP*minf(0.081,0.11-body.radius*0.52)
            profile.ground_shadow(contact, body.radius, 1.0)
        # A real heel ends in the matrix, even on a very oblique
        # plate. Do not let a buried end reappear on the underside.
        var bury := 0.36*plan.spread.y
        var d := (bury-down.dot(body.origin))/body.radius
        var n := body.axes.transposed()*down
        if d >= 1.7 + maxf(0.0,body.high*n.y):
            continue
        var visible := -INF
        var deep := -INF
        for p in Geometry3D.compute_convex_mesh_points(body.planes):
            visible = maxf(visible,d-p.dot(n))
            deep = maxf(deep,p.dot(n)-d)
        if visible > 0.16 and deep > 0.005:
            body.cut(n, d)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("calcite", MARBLE)
    mat.set_shader_parameter("cliff", CLIFF)
    mat.set_shader_parameter("relief", RELIEF)
    mat.set_shader_parameter("layer", layer)
    mat.set_shader_parameter("shift", shift)

# Express each support as n / distance. The largest dot product
# gives the first intersection of a radial sample with the shell.
func _lump(center: Vector3, size: Vector3, frame: Basis, steps: Vector3i, main: bool) -> void:
    var bounds := PackedVector3Array()
    var patina := PackedFloat32Array()
    var flat := 0.082 if main else 0.31
    bounds.append(Vector3(r(-flat, flat), 1.0, r(-flat, flat)))
    patina.append(r(0.4, 0.82))
    bounds.append(Vector3(r(-0.46, 0.46), -1.0, r(-0.35, 0.42)))
    patina.append(r(0.02, 0.23))
    var count := rng.randi_range(7, 11)
    var start := r(-0.68, 0.67)
    for i in count:
        var a := start + (TAU/count)*(i+r(-0.26, 0.26))
        var side := Vector3(cos(a), r(-0.15, 0.13), sin(a))
        bounds.append(side/r(0.85, 1.08))
        patina.append(r(0.15, 0.94))
        # Unequal bevels remove much more of the underside.
        var sloping := Vector3(cos(a+0.28), -r(0.41, 1.26), sin(a+0.28))
        bounds.append(sloping/(absf(sloping.y)*0.63+r(0.37, 0.78)))
        patina.append(r(0.01, 0.4))
        if i%2 == 0:
            bounds.append(Vector3(side.x, 0.83, side.z)/r(1.48, 1.82))
            patina.append(r(0.44, 0.98))
    var extent := minf(1.0, size.x*2.4)
    for side in 6:
        var pole := side%3
        var ix := (pole+1)%3
        var iy := (pole+2)%3
        var cols := steps[ix]
        var rows := steps[iy]
        var points := PackedVector3Array()
        var normals := PackedVector3Array()
        var shades := PackedColorArray()
        var direction := Vector3.ZERO
        direction[pole] = -1.0 if side < 3 else 1.0
        for y in range(rows+1):
            for x in range(cols+1):
                var dir := direction
                var jx := r(-0.32, 0.32) if x*y != 0 and x<cols and y<rows else 0.0
                var jy := r(-0.32, 0.32) if x*y != 0 and x<cols and y<rows else 0.0
                dir[ix] = 2.0*(x+jx)/cols - 1.0
                dir[iy] = 2.0*(y+jy)/rows - 1.0
                var k := 0.0
                var face := 0
                for i in bounds.size():
                    var test := dir.dot(bounds[i])
                    if test > k:
                        k = test
                        face = i
                var scaled := dir/k
                var v := frame * (scaled*size)
                var p := center+v
                var soft := noise.get_noise_3dv(p)
                var grit := noise.get_noise_3dv(p*3.92)
                var m := noise.get_noise_3dv(p*12.01)
                var crag := noise.get_noise_3dv(p*1.52+shift)
                var fault := p.dot(joint)+split+0.134*soft+0.041*grit
                var crack := 1.0-smoothstep(0.0, 0.035, absf(fault))
                var shear := (smoothstep(-0.023, 0.022, fault)-0.5)*0.091
                var notch := (0.149*soft+0.046*grit+0.014*m-0.027*crack)*relief
                var radial := v.normalized()
                p += radial*notch*extent
                p.y += (shear+0.042*crag+0.023*soft+0.009*grit)*extent
                p.y += plan.dip.dot(Vector2(p.x, p.z))
                var fresh := 1.0-patina[face]+0.34*crag+0.22*grit
                var ao := (0.88+1.58*notch+0.13*soft-0.48*crack)
                points.append(p)
                var normal := frame * (bounds[face] / size)
                normal.x -= plan.dip.x * normal.y
                normal.z -= plan.dip.y * normal.y
                normals.append(normal.normalized())
                shades.append(Color(clampf(fresh, 0, 1),clampf(ao, 0.08, 1.0),
                        clampf(0.5+0.76*soft, 0, 1), 0.0 if main else 1.0))
        var outer := side < 3
        # Retain sharp joints, but let neighbouring samples share the
        # small erosion normals instead of lighting every triangle.
        for y in range(rows+1):
            for x in range(cols+1):
                var i := y*(cols+1)+x
                var dx := points[i+int(x<cols)] - points[i-int(x>0)]
                var dy := points[i+(cols+1)*int(y<rows)] - points[i-(cols+1)*int(y>0)]
                var n := dx.cross(dy).normalized()
                if outer:
                    n = -n
                normals[i] = normals[i].lerp(n, 0.65 if main else 0.42).normalized()
        var offset := batch.positions.size()
        batch.positions.append_array(points)
        batch.normals.append_array(normals)
        batch.tints.append_array(shades)
        for y in rows:
            for x in cols:
                var a := offset+x+y*(cols+1)
                var c := a+cols+1
                if rng.randf() < 0.5:
                    _triangle(a, a+1, c, outer)
                    _triangle(c, a+1, c+1, outer)
                else:
                    _triangle(a, a+1, c+1, outer)
                    _triangle(c, a, c+1, outer)

func _triangle(i: int, j: int, k: int, negative: bool) -> void:
    batch.indices.append(i)
    batch.indices.append(j if negative else k)
    batch.indices.append(k if negative else j)
