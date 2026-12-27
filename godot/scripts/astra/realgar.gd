## Realgar. Each build owns its geometry, optical data and material instances.
extends RefCounted

const TITLE := "Realgar"
const Group := preload("res://scripts/astra/realgar_group.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Bed := preload("res://scripts/astra/realgar_bed.gd")
const Guest := preload("res://scripts/astra/realgar_guest.gd")
const Sites := preload("res://scripts/astra/realgar_sites.gd")
const FIELDS := preload("res://assets/astra/realgar_fields.png")
const SEATS := 16

static var resin: Shader = load("res://shaders/astra/realgar.gdshader")
static var pigment: Shader = load("res://shaders/astra/realgar_blood.gdshader")
static var stone: Shader = load("res://shaders/astra/realgar_bed.gdshader")
static var companion: Shader = load("res://shaders/astra/realgar_guest.gdshader")

static func build(seed_v: int) -> Node3D:
    var plan := Group.new(seed_v)
    var root := Node3D.new()
    root.name = TITLE
    var glass := Batch.new()
    var mat := ShaderMaterial.new()
    if plan.shape == Group.Form.TIDE:
        mat.shader = pigment
        mat.set_shader_parameter("tide", plan.tide)
    else:
        mat.shader = resin
    var wall := Bed.new(plan)
    var guest: Guest
    if plan.guest:
        guest = Guest.new(plan,wall.profile)
    var depth := wall.profile.texture()
    var seats := _seats(plan)
    var host := ShaderMaterial.new()
    host.shader = stone
    _set_common(host, plan, seats)
    wall.bind(host)
    host.set_shader_parameter("bed_size", plan.spread)
    host.set_shader_parameter("bed_map", depth)
    host.set_shader_parameter("cover", wall.profile.extent)
    wall.batch.finish(root, "Matrix", host, "base")
    _set_common(mat, plan, seats)
    mat.set_shader_parameter("bed_map", depth)
    mat.set_shader_parameter("cover", wall.profile.extent)
    mat.set_shader_parameter("mark", plan.mark)
    mat.set_shader_parameter("sections",plan.sections)
    mat.set_shader_parameter("major", plan.major)
    mat.set_shader_parameter("fields", FIELDS)
    mat.set_shader_parameter("hulls", _hulls(plan.bodies))
    for i in plan.bodies.size():
        var prism := plan.bodies[i]
        var divisions := 0
        if i < plan.major and i < 21 and prism.radius >= 0.126:
            divisions = 3 if i < plan.sections else (2 if prism.radius > 0.225 else 1)
        prism.emit(glass, i, i < plan.major or prism.radius > 0.099, divisions)
    glass.finish(root, "Realgar", mat, "crystal")
    if guest:
        var mineral := ShaderMaterial.new()
        mineral.shader = companion
        mineral.set_shader_parameter("bed_map", depth)
        mineral.set_shader_parameter("cover", wall.profile.extent)
        mineral.set_shader_parameter("gold", guest.golden)
        mineral.set_shader_parameter("fields", FIELDS)
        guest.batch.finish(root, Group.GUEST_NAME[plan.guest], mineral, "realgar_"+Group.GUEST[plan.guest])
    glass.set_mass(root, wall.batch, 1.47, 3.56)
    Sites.new().locate(plan,guest)
    root.set_meta("astra_genes", plan.badges)
    root.set_meta("grown", plan.pins)
    root.set_meta("glow", Group.LIGHT[plan.palette])
    return root

static func _seats(plan: Group) -> Array[PackedVector4Array]:
    var centers := PackedVector4Array()
    var turns := PackedVector4Array()
    var extents := PackedVector4Array()
    var bends := PackedVector4Array()
    for i in SEATS:
        if i >= plan.bodies.size():
            centers.append(Vector4.ZERO)
            turns.append(Vector4.ZERO)
            extents.append(Vector4.ZERO)
            bends.append(Vector4.ZERO)
            continue
        var prism := plan.bodies[i]
        var c := prism.spot(Vector3.UP * 0.5 * prism.high)
        var q := prism.axes.get_rotation_quaternion().inverse()
        var r := prism.radius
        centers.append(Vector4(c.x, c.y, c.z, r))
        turns.append(Vector4(q.x, q.y, q.z, q.w))
        extents.append(Vector4(r*0.94, r*prism.high*0.47, r*prism.depth*0.94, prism.heat))
        var tilt := prism.lines
        bends.append(Vector4(tilt.x,tilt.y,tilt.z,prism.roll))
    return [centers, turns, extents, bends]

static func _set_common(mat: ShaderMaterial, plan: Group, seats: Array[PackedVector4Array]) -> void:
    mat.set_shader_parameter("centers", seats[0])
    mat.set_shader_parameter("turns", seats[1])
    mat.set_shader_parameter("extents", seats[2])
    mat.set_shader_parameter("bends", seats[3])
    mat.set_shader_parameter("dip", plan.dip)
    mat.set_shader_parameter("rock", plan.matrix)

# First six planes are reconstructed analytically. Four corner
# distances, four terminations and two chips complete the hull.
static func _hulls(bodies: Array[Habit]) -> ImageTexture:
    var atlas := Image.create(11, bodies.size(), false, Image.FORMAT_RGBAF)
    for i in bodies.size():
        var body := bodies[i]
        var t := body.lines
        atlas.set_pixel(0, i, Color(t.x, t.y, t.z, body.depth))
        var diagonal := Color()
        for j in 4:
            var plane := body.planes[6+j]
            diagonal[j] = plane.d / absf(plane.normal.x)
        atlas.set_pixel(1, i, diagonal)
        var foot := body.planes[5]
        atlas.set_pixel(9, i, Color(foot.normal.x,foot.normal.y,foot.normal.z,foot.d))
        atlas.set_pixel(10, i, Color(body.intact.x,body.intact.y,0.0,0.0))
        for j in range(body.planes.size()-10):
            var plane := body.planes[10+j]
            var n := plane.normal
            atlas.set_pixel(j+2, i, Color(n.x, n.y, n.z, plane.d))
    return ImageTexture.create_from_image(atlas)
