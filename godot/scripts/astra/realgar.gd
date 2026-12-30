## Realgar. Each build owns its geometry, optical data and material instances.
extends RefCounted

const TITLE := "Realgar"
const Group := preload("res://scripts/astra/realgar_group.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Bed := preload("res://scripts/astra/realgar_bed.gd")
const Guest := preload("res://scripts/astra/realgar_guest.gd")
const Sites := preload("res://scripts/astra/realgar_sites.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const COAT := preload("res://shaders/astra/common/grains.gdshader")
const Living := preload("res://scripts/astra/realgar_life.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
# GrowthLight loads these during assembly. Keep both in the resource cache.
const FISSURES := preload("res://shaders/astra/common/fissures.gdshader")
const WAVE := preload("res://shaders/astra/common/ring.gdshader")
const BUD := preload("res://shaders/astra/realgar_bud.gdshader")
const FIELDS := preload("res://assets/astra/realgar_fields.png")
const SEATS := 16

static var resin: Shader = load("res://shaders/astra/realgar.gdshader")
static var pigment: Shader = load("res://shaders/astra/realgar_blood.gdshader")
static var stone: Shader = load("res://shaders/astra/realgar_bed.gdshader")
static var companion: Shader = load("res://shaders/astra/realgar_guest.gdshader")

# The headless dummy renderer can allocate the same RID twice when two
# builds submit meshes at once. Keep geometry generation independent.
static var _dummy_upload: Mutex = Mutex.new() if DisplayServer.get_name() == "headless" else null

# Track gravity in specimen space, independent of the card's scale.
# A viscous tilt lags behind the hand. A small, critically damped
# impulse at the start and end of a turn never becomes a standing wave.
class Reservoir extends Node3D:
    var liquid: ShaderMaterial
    var previous := Basis.IDENTITY
    var primed := false
    var rate := Vector2.ZERO
    var slope := Vector2.ZERO
    var velocity := Vector2.ZERO
    var level := Vector3.UP

    func _process(delta: float) -> void:
        if delta < 0.00001: return
        var current := global_basis.orthonormalized()
        var step := previous.transposed()*current
        previous = current
        var gravity := current.transposed()*Vector3.UP
        if not primed or delta>0.25:
            primed = true
            slope = Vector2.ZERO
            velocity = Vector2.ZERO
            rate = Vector2.ZERO
            level = gravity
        else:
            var speed := Vector2(step.z.x-step.x.z,step.y.z-step.z.y)*(0.5/delta)
            speed = speed.limit_length(3.6)
            velocity += (rate-speed)*0.134
            rate = speed
            const OMEGA := 6.4
            var decay := exp(-OMEGA*delta)
            var force := velocity+OMEGA*slope
            slope = ((slope+force*delta)*decay).limit_length(0.038)
            velocity = (velocity-force*(OMEGA*delta))*decay
            var angle := level.angle_to(gravity)
            if angle < 0.00002:
                level = gravity
            else:
                var axis := level.cross(gravity)
                if axis.length_squared()<1e-10:
                    axis = level.cross(Vector3.RIGHT if absf(level.x)<0.9 else Vector3.BACK)
                var turn := minf(1.63*delta,angle*(1.0-exp(-3.45*delta)))
                level = level.rotated(axis.normalized(),turn).normalized()
        var up := (level+Vector3(slope.x,0.0,slope.y)).normalized()
        liquid.set_shader_parameter("surface_up",up)

static func genes(seed_v: int) -> Dictionary:
    return Group.new(seed_v,false).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Group.new(seed_v,false).share

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var plan := Group.new(seed_v,true,clampi(int(opts.get("integ",100)),0,100))
    if plan.shape!=Group.Form.FREE and Living.Survey.prefetch.is_valid():
        Living.Survey.prefetch.call(seed_v)
    var glass := Batch.new()
    if plan.badges.has("irid"): glass.fans = Batch.Triangles.new()
    var wall := Bed.new(plan) if plan.shape!=Group.Form.FREE else null
    var guest: Guest
    if plan.guest:
        guest = Guest.new(plan,wall.profile)
    for i in plan.bodies.size():
        var prism := plan.bodies[i]
        if plan.badges.has("druzy") and i<plan.major and prism.radius>=0.075:
            prism.growth = Facets.new(prism.origin,prism.axes,prism.radius)
        var divisions := 0
        if i < plan.major and i < 21 and prism.radius >= 0.126:
            divisions = 3 if i < plan.sections else (2 if prism.radius > 0.225 else 1)
            if plan.condition>=2 and i==plan.hero and not glass.fans: divisions = 3
        # Leave room for secondary prisms, grains and the living crown
        # even on very large double fans. Keep subdivision uniform per hull.
        if glass.indices.size()>162000: divisions = mini(divisions,1)
        prism.emit(glass, i, i < plan.major or prism.radius > 0.099, divisions)
        glass.starts.append(glass.positions.size())
    var film := glass.interference(seed_v) if glass.fans else null
    if _dummy_upload:
        _dummy_upload.lock()
    if guest and plan.guest == 2:
        guest.grow_calcite()
    var root := _assemble(plan,wall,guest,glass,film)
    if _dummy_upload:
        _dummy_upload.unlock()
    _weigh(root,wall,guest,glass)
    Sites.new().locate(plan,guest,glass.fans)
    root.set_meta("rock_share",plan.share)
    var living := Living.new()
    var mantle := PackedVector3Array()
    if plan.badges.has("druzy"):
        mantle = _druzy(root,plan,glass,wall,guest)
    living.publish(root,plan,glass,wall,guest,mantle)
    if plan.badges.has("sprout"):
        if _dummy_upload: _dummy_upload.lock()
        var first: int = root.get_meta("life_geometry",[]).size()
        var pin := Sprout.grow(root,seed_v,_bud.bind(plan),0.108,Color(1.0,0.244,0.042))
        if _dummy_upload: _dummy_upload.unlock()
        if not pin.is_empty():
            var growth := root.get_node("GrowthLight") as Sprout
            growth.ring.name = "GrowthWave"
            plan.pins["sprout"] = [pin]
            living.protect_buds(root,first)
    root.set_meta("palette", Group.TONE[plan.palette])
    root.set_meta("astra_palette", Group.TONE_NAME[plan.palette])
    root.set_meta("composition", Group.FORM_NAME[plan.shape])
    root.set_meta("astra_genes", plan.badges)
    root.set_meta("grown", plan.pins)
    root.set_meta("glow", Group.LIGHT[plan.palette])
    # The installed card calls grow_rolled on the completed stone.
    # A direct builder can also request a pack explicitly.
    var kinds: Array = opts.get("astra_life",[])
    if not kinds.is_empty():
        var bridge := load("res://scripts/astra/our_life.gd") as GDScript
        if bridge.get("kinds")!=kinds: bridge.set("kinds",kinds)
        bridge.call("grow",root,seed_v,kinds)
    return root

# Pale sulphur-tinted grains catch the red return from their host.
# Their contact polygons have already been trimmed by chips and bevels.
static func _druzy(root: Node3D, plan: Group, glass: Batch, wall: Bed,
        guest: Guest) -> PackedVector3Array:
    var gems: Array[Facets] = []
    for i in plan.major:
        var patch := plan.bodies[i].growth
        if patch:
            if i==plan.hero: gems.push_front(patch)
            else: gems.append(patch)
    var windows := {}
    for key in plan.pins:
        windows[key] = plan.pins[key][0][0]
    var blockers := glass.faces()
    if guest:
        blockers.append_array(guest.spar.batch.positions if guest.spar else guest.batch.faces())
    var screen := TriangleMesh.new()
    screen.create_from_faces(blockers)
    var grains := Batch.Triangles.new()
    var reserved := func(p: Vector3, r: float) -> bool:
        if grains.positions.size()>=72*640: return true
        return wall!=null and p.y<wall.profile.sample_y(p)+r
    var clear := func(p: Vector3) -> bool:
        return screen.intersect_segment(p,p+Druzy.VIEW*5.0).is_empty()
    var setting := {scale=1.53,density=-0.16,slope=-0.23,front=0.11,
            tint=Vector3(1.0,0.84,0.68),bounce=0.58}
    var frost := Druzy.new(plan.sd,grains,gems,windows,setting,reserved,clear)
    if not frost.pin.is_empty():
        plan.pins["druzy"] = [frost.pin]
        if _dummy_upload: _dummy_upload.lock()
        var cores := _seats(plan)[0]
        var coat := Grains.material(cores,Vector3(1.0,0.26,0.083),setting,{shine=0.0,bounce=0.0})
        Grains.finish(root,grains,coat)
        if _dummy_upload: _dummy_upload.unlock()
        var mass: Dictionary = root.get_meta("mass")
        var volume := grains.volume()
        mass.units += volume
        mass.min += volume*2.65
    return grains.positions

static func _bud(root: Node3D, rng: RandomNumberGenerator, r: float, length_v: float,
        plan: Group) -> MeshInstance3D:
    var glass := Batch.new()
    var body := Habit.new(Vector3.ZERO,Basis.IDENTITY,r,length_v,rng.randf_range(0.56,0.87))
    body.grow(rng,plan.lattice,0.14,plan.heat,1.21)
    body.emit(glass,0,true,1)
    var mat := ShaderMaterial.new()
    mat.shader = BUD
    mat.set_shader_parameter("fields",FIELDS)
    mat.set_shader_parameter("floating",true)
    mat.set_shader_parameter("major",1)
    var buds: Array[Habit] = [body]
    mat.set_shader_parameter("hulls",_hulls(buds))
    glass.finish(root,"Bud%d"%root.get_child_count(),mat)
    var gem := root.get_child(-1) as MeshInstance3D
    gem.material_override = mat
    gem.set_meta("sprout_faces",glass.faces())
    return gem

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

static func bind_crystals(mat: ShaderMaterial, plan: Group, seats: Array[PackedVector4Array]) -> void:
    _set_common(mat,plan,seats)
    mat.set_shader_parameter("mark", plan.mark)
    mat.set_shader_parameter("sections",plan.sections)
    if plan.sections:
        mat.set_shader_parameter("shards_from",plan.shards[0])
    mat.set_shader_parameter("major", plan.major)
    mat.set_shader_parameter("fields", FIELDS)
    mat.set_shader_parameter("hulls", _hulls(plan.bodies))

static func _assemble(plan: Group, wall: Bed, guest: Guest, glass: Batch, film: Batch.ThinFilm) -> Node3D:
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
    var seats := _seats(plan)
    bind_crystals(mat,plan,seats)
    var depth: ImageTexture
    if wall:
        depth = wall.profile.texture()
        var host := ShaderMaterial.new()
        host.shader = stone
        _set_common(host, plan, seats)
        wall.bind(host)
        host.set_shader_parameter("bed_size", plan.spread)
        host.set_shader_parameter("bed_map", depth)
        host.set_shader_parameter("cover", wall.profile.extent)
        wall.batch.finish(root, "Matrix", host, "base")
        mat.set_shader_parameter("bed_map", depth)
        mat.set_shader_parameter("cover", wall.profile.extent)
    else:
        mat.set_shader_parameter("floating",true)
    if film:
        mat.set_shader_parameter("irid_area",film.area)
        root.set_meta("irid_area",film.area)
        plan.pins["irid"] = [film.pin]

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
        atlas.set_pixel(10, i, Color(body.intact.x,body.intact.y,body.fracture,0.0))
        for j in range(body.planes.size()-10):
            var plane := body.planes[10+j]
            var n := plane.normal
            atlas.set_pixel(j+2, i, Color(n.x, n.y, n.z, plane.d))
    return ImageTexture.create_from_image(atlas)
