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

# The headless dummy renderer can allocate the same RID twice when two
# builds submit meshes at once. Keep geometry generation independent.
static var _dummy_upload: Mutex = Mutex.new() if DisplayServer.get_name() == "headless" else null

# The still level comes from gravity in the shader. Only acceleration
# excites the common surface. A steady card turn should let it settle.
class Reservoir extends Node3D:
    var liquid: ShaderMaterial
    var previous := Basis.IDENTITY
    var primed := false
    var rate := Vector2.ZERO
    var slope := Vector2.ZERO
    var velocity := Vector2.ZERO

    func _process(delta: float) -> void:
        var current := global_basis.orthonormalized()
        var step := previous.transposed()*current
        previous = current
        if not primed or delta < 0.00001:
            primed = true
            return
        var speed := Vector2(step.z.x-step.x.z,step.y.z-step.z.y)*(0.5/delta)
        # A discontinuous change of pose is not a continuous gesture.
        if delta>0.14 or step.x.x+step.y.y+step.z.z<2.82:
            slope = Vector2.ZERO
            velocity = Vector2.ZERO
            rate = Vector2.ZERO
        else:
            speed = speed.limit_length(5.3)
            velocity += (rate-speed)*0.58
            rate = speed
            var dt := minf(0.04,delta)
            velocity -= (slope*112.0+velocity*7.1)*dt
            slope = (slope+velocity*dt).limit_length(0.218)
        liquid.set_shader_parameter("slosh",slope)

static func genes(seed_v: int) -> Dictionary:
    return Group.new(seed_v,false).badges

static func build(seed_v: int) -> Node3D:
    var plan := Group.new(seed_v)
    var glass := Batch.new()
    var wall := Bed.new(plan)
    var guest: Guest
    if plan.guest:
        guest = Guest.new(plan,wall.profile)
    for i in plan.bodies.size():
        var prism := plan.bodies[i]
        var divisions := 0
        if i < plan.major and i < 21 and prism.radius >= 0.126:
            divisions = 3 if i < plan.sections else (2 if prism.radius > 0.225 else 1)
        prism.emit(glass, i, i < plan.major or prism.radius > 0.099, divisions)
    if _dummy_upload:
        _dummy_upload.lock()
    if guest and plan.guest == 2:
        guest.grow_calcite()
    var root := _assemble(plan,wall,guest,glass)
    if _dummy_upload:
        _dummy_upload.unlock()
    _weigh(root,wall,guest,glass)
    Sites.new().locate(plan,guest)
    root.set_meta("palette", Group.TONE[plan.palette])
    root.set_meta("astra_palette", Group.TONE_NAME[plan.palette])
    root.set_meta("composition", Group.FORM_NAME[plan.shape])
    root.set_meta("astra_genes", plan.badges)
    root.set_meta("grown", plan.pins)
    root.set_meta("glow", Group.LIGHT[plan.palette])
    return root

# Closed shells are already in root space on the CPU. The spar uses a
# separate instance transform, both for its extent and its actual volume.
static func _weigh(root: Node3D, wall: Bed, guest: Guest, glass: Batch) -> void:
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.transform*part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var host := wall.batch.volume() if wall else 0.0
    var volume := glass.volume()
    var other := 0.0
    if guest:
        other = guest.spar.batch.volume() if guest.spar else guest.batch.volume()
    var density := 2.71 if guest and guest.spar else 3.49
    root.set_meta("mass",{rock=host*1.47, min=volume*3.56+other*density,
            span=bounds.get_longest_axis_size(), units=volume+other})

static func _assemble(plan: Group, wall: Bed, guest: Guest, glass: Batch) -> Node3D:
    var root: Node3D
    var mat := ShaderMaterial.new()
    if plan.shape == Group.Form.TIDE:
        var vessel := Reservoir.new()
        vessel.liquid = mat
        root = vessel
        mat.shader = pigment
        mat.set_shader_parameter("tide", plan.tide)
    else:
        root = Node3D.new()
        mat.shader = resin
    root.name = TITLE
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
    glass.finish(root, "Realgar", mat, "crystal")
    if guest:
        if guest.spar:
            guest.spar.finish(root,"Calcite","calcite")
        else:
            var mineral := ShaderMaterial.new()
            mineral.shader = companion
            mineral.set_shader_parameter("bed_map", depth)
            mineral.set_shader_parameter("cover", wall.profile.extent)
            mineral.set_shader_parameter("fields", FIELDS)
            guest.batch.finish(root, "Orpiment", mineral, "orpiment")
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
