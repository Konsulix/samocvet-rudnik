## Smoky quartz from an Alpine cleft. Construction uses only CPU data and
## fresh per-specimen resources, including the optical boundary tables.
extends RefCounted

const TITLE := "Smoky Quartz"
const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")
const Spar := preload("res://scripts/astra/smoky_spar.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const FIELDS := "res://assets/astra/smoky_fields.png"
const VIEW_AXIS := Vector3(0,0.17,1)

static func rock_share(seed_v: int) -> Dictionary:
    return Layout.rock_share(seed_v)

static func build(seed_v: int) -> Node3D:
    var plan := Layout.new(seed_v)
    plan.grow()
    var root := Node3D.new()
    root.name = TITLE
    var rock := Matrix.new()
    rock.make(seed_v,plan)
    rock.batch.finish(root,"Lode",rock.material(),"base")
    var crystals := Batch.new()
    for cut in plan.prisms:
        cut.emit(crystals)
    var glass := _glass(plan)
    crystals.finish(root,"Smoky",glass,"crystal")
    var genes := {}
    var sites := {}
    var habit: String = Layout.HABITS[plan.habit]
    var key := habit.to_snake_case()
    genes[key] = habit
    var badge := 0
    var fraction := 0.78
    match plan.habit:
        Layout.Habit.GALE,Layout.Habit.JAPAN: badge = 1
        Layout.Habit.GWINDEL: badge = plan.leaders-3
        Layout.Habit.SCEPTRE: fraction = 0.25
        Layout.Habit.TRAVERSE: fraction = 0.18
    sites[key] = [_front(crystals,plan.prisms[badge].pin(fraction))]
    if plan.inside!=Layout.Inside.NONE:
        var feature: String = Layout.INCLUSIONS[plan.inside]
        genes[feature.to_snake_case()] = feature
        sites[feature.to_snake_case()] = [_front(crystals,plan.prisms[0].pin(0.535))]
    if plan.morion:
        genes["morion"] = "Morion"
        sites["morion"] = [_front(crystals,plan.prisms[0].pin(0.91))]
    if plan.guest!=Layout.Guest.NONE:
        var guest: String = Layout.GUESTS[plan.guest]
        genes[guest.to_snake_case()] = guest
        var spar := Spar.new()
        var anchor := spar.add_to(root,plan,seed_v)
        spar.in_glass(glass)
        sites[guest.to_snake_case()] = [_guest_pin(spar.batch,crystals,anchor)]
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",sites)
    root.set_meta("rock_share",plan.share)
    root.set_meta("rock_kind",["leucogranite","greenschist","rose_granite"][plan.rock])
    # A quiet counterlight for the dark point, kept out of the optical body.
    var shade: Color = [Color("526d89"),Color("516b82"),Color("675f7d")][plan.rock]
    shade = shade.lerp(Color("ac774c"),0.31*plan.warm)
    if plan.morion: shade = shade.lerp(Color("7393a1"),0.53)
    root.set_meta("glow",shade)
    return root

## A projected point on one growth can sit behind the next leaf of the same
## sheaf. Snap to the closest actual triangle, including the raised bevel.
static func _front(batch: Batch,anchor: Array) -> Array:
    var found := _project(batch,anchor[0])
    return anchor if found.is_empty() else found

static func _project(batch: Batch,p: Vector3) -> Array:
    var view := VIEW_AXIS.normalized()
    var start := p+view*5.0
    var nearest := INF
    var result := []
    var points := batch.positions
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        if p.x<minf(a.x,minf(b.x,c.x)) or p.x>maxf(a.x,maxf(b.x,c.x)): continue
        if batch.normals[i].dot(view)<0.0: continue
        # A shaving on an albite rim can be well below the absolute area
        # tolerance of the ray test in root units. Scale the test uniformly.
        var hit: Variant = Geometry3D.ray_intersects_triangle(start*128.0,-view,a*128.0,b*128.0,c*128.0)
        if hit==null: continue
        hit /= 128.0
        var distance := start.distance_squared_to(hit)
        if distance<nearest:
            nearest = distance
            result = [hit,batch.normals[i]]
    return result

static func _guest_pin(spar: Batch,crystals: Batch,anchor: Array) -> Array:
    var front := _front(spar,anchor)
    var p: Vector3 = front[0]
    # A small quartz can stand in front of one leaf. Look across the actual
    # feldspar faces near the desired point before choosing its callout.
    for i in 28:
        var aim := p
        if i>0:
            var delta := Vector2.from_angle(2.399963*i)*(0.041*sqrt(float(i)))
            aim += Vector3(delta.x,delta.y,0)
        var candidate := front if i==0 else _project(spar,aim)
        if candidate.is_empty(): continue
        var other := _project(crystals,aim)
        if other.is_empty() or VIEW_AXIS.dot(candidate[0]-other[0])>0.001:
            return candidate
    return front

static func _glass(plan: Layout) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/smoky.gdshader")
    mat.set_shader_parameter("fields",load(FIELDS))
    mat.set_shader_parameter("stone",load(Matrix.MARBLE))
    mat.set_shader_parameter("granite",load(Matrix.GRANITE))
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("warm",plan.warm)
    mat.set_shader_parameter("density",plan.opacity)
    mat.set_shader_parameter("morion",plan.morion)
    mat.set_shader_parameter("inclusion",plan.inside)
    var count := 1
    if plan.inside==Layout.Inside.GHOST:
        if plan.habit==Layout.Habit.JAPAN: count = 2
        if plan.habit==Layout.Habit.GWINDEL: count = plan.leaders-1
        if plan.habit==Layout.Habit.GALE: count = 2
    mat.set_shader_parameter("marked",count)
    mat.set_shader_parameter("shelf",Vector4(plan.size.x,plan.size.y,plan.slope.x,plan.slope.y))
    mat.set_shader_parameter("burial",plan.burial)
    mat.set_shader_parameter("base_color",[Vector3(0.34,0.31,0.25),Vector3(0.077,0.128,0.14),
            Vector3(0.26,0.156,0.118)][plan.rock])
    var walls := PackedVector4Array()
    var peaks := PackedVector4Array()
    var strikes := PackedVector4Array()
    var roots := PackedVector4Array()
    var rotations := PackedVector4Array()
    var lengths := PackedFloat32Array()
    for i in Cut.LIMIT:
        var cut := plan.prisms[mini(i,plan.prisms.size()-1)]
        walls.append(cut.walls)
        peaks.append(cut.crown)
        strikes.append(cut.strike)
        if i>=12: continue
        var p := cut.origin
        var q := cut.frame.get_rotation_quaternion()
        roots.append(Vector4(p.x,p.y,p.z,cut.radius))
        rotations.append(Vector4(q.x,q.y,q.z,q.w))
        lengths.append(cut.height)
    mat.set_shader_parameter("profiles",walls)
    mat.set_shader_parameter("crowns",peaks)
    mat.set_shader_parameter("strikes",strikes)
    mat.set_shader_parameter("roots",roots)
    mat.set_shader_parameter("rotations",rotations)
    mat.set_shader_parameter("lengths",lengths)
    mat.set_shader_parameter("neighbors",mini(12,plan.prisms.size()))
    return mat
