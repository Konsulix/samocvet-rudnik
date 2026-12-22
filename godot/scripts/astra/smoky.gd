## Smoky quartz from an Alpine cleft. Construction uses only CPU data and
## fresh per-specimen resources, including the optical boundary tables.
extends RefCounted

const TITLE := "Smoky Quartz"
const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")
const Spar := preload("res://scripts/astra/smoky_spar.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Sites := preload("res://scripts/astra/smoky_sites.gd")
# Use the existing quartz-family calibration from Astra's amethyst.
const MINERAL_K := 2.57642645
# Species-specific valuation in the same point units as Scepter.
const GWINDEL_POINTS := 2.2
const FIELDS := "res://assets/astra/smoky_fields.png"
const VIEW_AXIS := Vector3(0,0.17,1)
const SHARED := {
    "inkspots":{"chance":0.55,"scale":Vector2(2.06,0.70),
        "tones":[Dendrite.Tone.SILVER,Dendrite.Tone.GOLD],
        "habits":[Dendrite.Habit.LACE,Dendrite.Habit.WIRE]},
    "irid":{"chance":0.18,"blaze":0.045},
    "zoned":{"chance":0.144},
    "sprout":{"chance":0.052,"radius":0.15},
    "coral":{"chance":0.078,"radius":0.21,"tint":Color("fa8068"),"count":3},
    "bubbles":{"chance":0.08},
    "tufts":{"chance":0.16,"radius":0.08,"count":3,
        "forms":[Tufts.Form.FAN,Tufts.Form.NEEDLES],"tones":[Tufts.Tone.GOLD,Tufts.Tone.WHITE]},
    "enhydro":{"chance":0.21, "max_wear":1.0, "min_light":0.24, "grade":0.95, "height":0.51},
    "anomaly":{"chance":0.18, "tint":Vector3(1.0,0.74,0.43), "scale":1.39,
        "density":0.98, "cubic":false, "shift":0.42, "height":0.55},
    "chlorite":{"chance":0.24, "zone":0.401, "flakes":true, "height":0.48,
        "tint":Vector3(1.13,1.34,1.16)},
    "limonite":{"chance":0.13, "tint":Vector3(1.16,0.93,0.68), "density":0.94, "height":1.35},
    "druzy":{"chance":0.14, "scale":1.30, "density":0.01, "slope":-0.08,
        "front":0.18, "tint":Vector3(1.0,0.91,0.79), "bounce":0.45},
    "silver":{"chance":0.12, "scale":0.94, "clusters":3, "shine":0.87, "bounce":0.49}
}
const LABELS := {"enhydro":"Enhydro","anomaly":"Anomaly","chlorite":"Phantom",
        "druzy":"Druzy coat","limonite":"Limonite stains","silver":"Silver"}

const Planet := preload("res://scripts/astra/common/planet.gd")

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Layout.new(seed_v).window.draw

static func rock_share(seed_v: int) -> Dictionary:
    return Layout.rock_share(seed_v)

static func _shared(seed_v: int, plan: Layout) -> Array[String]:
    # Keep every accepted inclusion. Only one new feature occupies the
    # main optical window. Surface deposits have their own rolls.
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x7d519ab3
    var clear := plan.inside==Layout.Inside.NONE and not plan.morion
    var picks := Inclusions.draw(rng,SHARED,plan.wear,Vector3(0.82,1.24,1.59)*plan.opacity,clear,false,plan.window)
    if not clear: picks.erase("enhydro")
    if "enhydro" in picks: picks.erase("anomaly")
    if not clear or "anomaly" in picks or "enhydro" in picks: picks.erase("chlorite")
    if plan.habit==Layout.Habit.FLOATER:
        for deposit in ["druzy","silver","limonite"]: picks.erase(deposit)
    var capacity := 5-int(Layout.HABIT_KEYS[plan.habit]!="")-int(plan.inside!=Layout.Inside.NONE)-int(plan.morion)-int(plan.guest!=Layout.Guest.NONE)
    while picks.size()>capacity: picks.pop_back()
    return picks

static func build(seed_v: int,opts: Dictionary = {}) -> Node3D:
    var plan := Layout.new(seed_v)
    var floating := plan.habit==Layout.Habit.FLOATER
    if not floating and Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    plan.grow()
    var integ := clampi(int(opts.get("integ",100)),0,100)
    var stage := 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    var common := _shared(seed_v,plan)
    var root: Node3D = Enhydro.new() if "enhydro" in common else Node3D.new()
    root.name = TITLE
    var rock := Matrix.new()
    var lode: ShaderMaterial
    if not floating:
        rock.make(seed_v,plan)
        lode = rock.material()
        Inclusions.iron(lode,SHARED.limonite if "limonite" in common else {})
        rock.batch.finish(root,"Lode",lode,"base")
    var crystals := Batch.new()
    for cut in plan.prisms:
        var damage := 0
        if cut.index==0:
            damage = stage
        elif cut.index<plan.leaders:
            # Do not sever the pedestal under a double termination.
            var support := (plan.habit==Layout.Habit.TRAVERSE and cut.index==1
                    or plan.habit==Layout.Habit.SCEPTRE and plan.prisms[cut.index-1].crown.w>0.5)
            if not support and stage==3:
                damage = 3 if cut.index<=2 or cut.phase<0.54 else 2
            elif not support and stage==2 and cut.index<=2:
                damage = 1
        cut.emit(crystals,damage)
    var glass := _glass(plan)
    var genes := {}
    var sites := {}
    var key: String = Layout.HABIT_KEYS[plan.habit]
    if key!="":
        genes[key] = Layout.HABIT_NAMES[key]
        var badge := 1 if plan.habit==Layout.Habit.JAPAN else 0
        if plan.habit==Layout.Habit.GWINDEL:
            badge = (plan.leaders-1)>>1
            root.set_meta("astra_prices",{gwindel=GWINDEL_POINTS})
        var fraction := 0.78
        if plan.habit==Layout.Habit.SCEPTRE: fraction = 0.25
        if plan.habit==Layout.Habit.TRAVERSE: fraction = 0.18
        sites[key] = [_front(crystals,plan.prisms[badge].pin(fraction))]
    if plan.inside!=Layout.Inside.NONE:
        var feature: String = Layout.INCLUSIONS[plan.inside]
        genes[feature.to_snake_case()] = feature
        sites[feature.to_snake_case()] = [_front(crystals,plan.prisms[0].pin(0.535))]
    var palette := "morion" if plan.morion else "smoky"
    root.set_meta("palette",palette)
    root.set_meta("astra_palette",palette.capitalize())
    if plan.morion:
        genes["morion"] = "Morion"
        sites["morion"] = [_front(crystals,plan.prisms[0].pin(0.91))]
    var spar := Spar.new()
    if plan.guest!=Layout.Guest.NONE:
        var guest: String = Layout.GUESTS[plan.guest]
        root.set_meta("assoc",guest.to_snake_case())
        genes.assoc = guest
        var anchor := spar.add_to(root,plan,seed_v)
        spar.in_glass(glass)
        sites.assoc = [_guest_pin(spar.batch,crystals,anchor)]
    _interior(root,plan,glass,crystals,common,genes,sites)
    # Take only unoccupied, light windows. Leave room for selected coatings.
    if plan.inside==Layout.Inside.NONE and not plan.morion and plan.opacity<1.16 \
            and not genes.has("phantom") and not genes.has("anomaly") and not genes.has("enhydro") \
            and genes.size()+int("druzy" in common)+int("silver" in common)<5:
        _tree(seed_v,plan,glass,crystals,genes,sites)
    # Reserve the projected orbit before the druse covers the front face.
    # Publish it at the original point in the badge order, after the film.
    var lead := plan.prisms[0]
    var center := lead.origin+lead.frame.y*lead.radius*lead.height*0.55
    var orbit_genes := {}
    var orbit_sites := {}
    Planet.bind(root,seed_v,plan.window.draw,orbit_genes,orbit_sites,glass,crystals,center,lead.radius,0,true)
    var grains := Batch.new()
    if "druzy" in common or "silver" in common:
        var shield := Vector4.ZERO
        if orbit_genes.has("planet"):
            shield = glass.get_shader_parameter("orbit")
            if orbit_genes.planet in ["Saturn",Planet.PAIR]: shield.w *= 2.02
            elif orbit_genes.planet=="Sun": shield.w *= 1.42
        _coatings(root,seed_v,rock,crystals,spar.batch,grains,common,genes,sites,shield)
    _optics(root,seed_v,plan,glass,crystals,genes,sites)
    genes.merge(orbit_genes)
    sites.merge(orbit_sites)
    crystals.finish(root,"Smoky",glass,"crystal")
    var survey: Sites
    if floating:
        Survey.publish(root,crystals.positions,[])
        Layout.Floater.publish(root)
    else:
        survey = Sites.new()
        survey.publish(root,rock,crystals,spar.batch,grains)
    var units := crystals.volume()+spar.batch.volume()
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    root.set_meta("mass",{rock=rock.batch.volume()*1.47, min=units*MINERAL_K,
            span=bounds.get_longest_axis_size(), units=units})
    if not floating:
        if genes.size()<5:
            _growth(root,seed_v,bounds.get_longest_axis_size(),genes,sites,survey,rock)
        rock.finish_shadows(lode)
    if not plan.morion:
        sites.smoky = [_front(crystals,plan.prisms[0].pin(0.82))]
        genes.smoky = "Smoky"
    root.set_meta("astra_genes",Batch.card_badges(genes,palette))
    root.set_meta("grown",sites)
    Inclusions.settle(root,seed_v,"smoky")
    root.set_meta("rock_share",plan.share)
    var host: String = "none" if floating else ["leucogranite","greenschist","rose_granite"][plan.rock]
    root.set_meta("rock_kind",host)
    if not floating: root.set_meta("rock_mineral",host)
    # A quiet counterlight for the dark point, kept out of the optical body.
    var shade: Color = [Color("526d89"),Color("516b82"),Color("675f7d")][plan.rock]
    shade = shade.lerp(Color("ac774c"),0.31*plan.warm)
    if plan.morion: shade = shade.lerp(Color("7393a1"),0.53)
    root.set_meta("glow",shade)
    return root

static func _interior(root: Node3D,plan: Layout,glass: ShaderMaterial,crystals: Batch,
        common: Array[String],genes: Dictionary,sites: Dictionary) -> void:
    var lead := plan.prisms[0]
    for key in common:
        if key=="silver" or key=="druzy": continue
        genes[key] = LABELS[key]
        if key=="limonite":
            # Pick a front-facing growth just above the folded bed.
            var best := -INF
            var pin := lead.pin(0.2)
            for cut in plan.prisms:
                if cut.crown.w>0.5: continue
                var anchor := cut.pin(0.38)
                var p: Vector3 = anchor[0]
                var rise := p.y-plan.top(Vector2(p.x,p.z))
                var score := p.z+cut.radius-3.0*absf(rise-0.074)
                if score>best:
                    best = score
                    pin = anchor
            sites[key] = [_front(crystals,pin)]
            continue
        var level: float = lead.height*minf(SHARED[key].height,0.66*lead.retained)
        glass.set_shader_parameter("layer_y",level)
        if key=="anomaly" and plan.habit==Layout.Habit.SCEPTRE:
            # Place the second pulse halfway up the exposed stem, below the head.
            var stem := plan.prisms[1]
            var exposed := stem.origin.distance_to(lead.origin)
            glass.set_shader_parameter("stem_y",0.5*(exposed+0.165)/stem.radius)
        var center := lead.origin+lead.frame.y*level*lead.radius
        if root is Enhydro:
            var bounds: Array[Plane] = []
            for plane in lead.planes:
                bounds.append(Plane(lead.frame*plane.normal,plane.d-plane.normal.y*level))
            root.shape(bounds,lead.radius,SHARED.enhydro.grade,plan.warm,plan.hand,lead.frame)
            root.seal(glass)
            center += root.origin*lead.radius
        sites[key] = [_front(crystals,[center,Vector3.BACK])]
    # Preserve the old roll without exposing a second gene or callout.
    if genes.has("chlorite"):
        genes.erase("chlorite")
        genes.phantom = "Phantom"
        sites.phantom = sites.chlorite
        sites.erase("chlorite")
        glass.set_shader_parameter("inclusion",Layout.Inside.GHOST)
        glass.set_shader_parameter("phantom_style",0)
    Inclusions.bind(glass,genes,plan.hand,lead.phase if Inclusions.kept(plan.sd,"smoky") else -1.0,SHARED)

static func _tree(sd: int,plan: Layout,glass: ShaderMaterial,crystals: Batch,
        genes: Dictionary,sites: Dictionary) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x156cdf21
    if plan.window.roll(rng)>=SHARED.inkspots.chance: return
    var lead := plan.prisms[0]
    var target := lead.pin(0.53)
    var visible := _front(crystals,target)
    if target[0].distance_to(visible[0])>0.08*lead.radius: return
    Dendrite.bind(glass,sd,SHARED.inkspots)
    genes[Dendrite.KEY] = Dendrite.LABEL
    sites[Dendrite.KEY] = [visible]

static func _optics(root: Node3D,sd: int,plan: Layout,glass: ShaderMaterial,crystals: Batch,
        genes: Dictionary,sites: Dictionary) -> void:
    if genes.has("phantom"):
        glass.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    var film := Rainbow.new()
    if genes.size()<5:
        film.coat(sd,crystals,SHARED.irid.chance,SHARED.irid.blaze,true)
        if film.area>0.0:
            genes.irid = film.label()
            sites.irid = [film.pin]
    root.set_meta("irid_area",film.area)
    glass.set_shader_parameter("irid_area",film.area)
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x44c381
    if genes.size()<5 and plan.window.roll(rng)<SHARED.zoned.chance:
        genes.zoned = "Zoned"
        sites.zoned = [_front(crystals,plan.prisms[0].pin(0.47))]
        glass.set_shader_parameter("zoned",true)

static func _bud(root: Node3D,rng: RandomNumberGenerator,r: float,length: float) -> MeshInstance3D:
    var plan := Layout.new(rng.randi())
    plan.habit = Layout.Habit.FLOATER
    plan.inside = Layout.Inside.NONE
    plan.morion = false
    plan.warm = 0.94
    var bud := Cut.new(Vector3.ZERO,Vector3.UP,r,length,0,0,rng,0.23)
    plan.prisms.append(bud)
    var mesh := Batch.new()
    bud.emit(mesh)
    var mat := _glass(plan)
    mesh.finish(root,"Bud",mat)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",mesh.positions)
    return body

static func _growth(root: Node3D,sd: int,span: float,genes: Dictionary,sites: Dictionary,
        survey: Sites,rock: Matrix) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x29da781
    var draw := rng.randf()
    if draw<SHARED.sprout.chance:
        var pin := Sprout.grow(root,sd,_bud,SHARED.sprout.radius,Color("ffbb57"))
        if not pin.is_empty():
            genes.sprout = "Living druse"
            sites.sprout = [pin]
    elif draw<SHARED.sprout.chance+SHARED.coral.chance:
        var style: Dictionary = SHARED.coral
        var pin := Coral.new().grow(root,sd,style.radius,style.tint,style.count)
        if not pin.is_empty():
            genes.coral = "Coral"
            sites.coral = [pin]
    elif draw<SHARED.sprout.chance+SHARED.coral.chance+SHARED.bubbles.chance:
        var pins := Bubbles.place(root,sd,span)
        if not pins.is_empty():
            genes.bubbles = "Bubbles"
            sites.bubbles = pins
    elif draw<SHARED.sprout.chance+SHARED.coral.chance+SHARED.bubbles.chance+SHARED.tufts.chance:
        var tufts := Tufts.new()
        var style: Dictionary = SHARED.tufts.duplicate()
        style.radius *= span
        var pin := tufts.grow(root,sd,style,survey.pin,rock.shadow)
        if not pin.is_empty():
            genes[Tufts.KEY] = Tufts.LABEL
            sites[Tufts.KEY] = [pin]
            tufts.finish(root)

static func _coatings(root: Node3D,seed_v: int,rock: Matrix,crystals: Batch,spar: Batch,grains: Batch,
        common: Array[String],genes: Dictionary,sites: Dictionary,shield: Vector4) -> void:
    var plan := rock.plan
    var cover := TriangleMesh.new()
    cover.create_from_faces(crystals.positions+spar.positions)
    var front := func(p: Vector3) -> bool:
        return cover.intersect_segment(p,p+VIEW_AXIS*5.0).is_empty()
    var eye := Planet.VIEW.normalized()
    var reserved := func(p: Vector3,r: float) -> bool:
        if shield.w>0.0:
            var delta := p-Vector3(shield.x,shield.y,shield.z)
            if delta.dot(eye)>0.0 and delta.cross(eye).length()<shield.w+r: return true
        return not spar.positions.is_empty() and Vector2(p.x,p.z).distance_to(plan.visitor)<0.29+r
    var cores := PackedVector4Array()
    var faces: Array[Facets] = []
    for i in plan.leaders:
        var cut := plan.prisms[i]
        var p := cut.origin+cut.frame.y*cut.radius*cut.height*0.49
        cores.append(Vector4(p.x,p.y,p.z,cut.radius))
        if "druzy" in common:
            var gem := Facets.new(cut.origin,cut.frame,cut.radius)
            var original := cut.faces if cut.intact_faces.is_empty() else cut.intact_faces
            for j in original.size():
                gem.add(original[j],cut.planes[j].normal)
            gem.planes.append_array(cut.impacts)
            gem.deepest = cut.impacts
            faces.append(gem)
    if "druzy" in common:
        var windows := {}
        for key in sites: windows[key] = sites[key][0][0]
        var coat := Druzy.new(seed_v,grains,faces,windows,SHARED.druzy,reserved,front)
        if not coat.pin.is_empty():
            genes["druzy"] = LABELS.druzy
            sites["druzy"] = [coat.pin]
    var up := Vector3(-plan.slope.x,1,-plan.slope.y).normalized()
    var frame := Basis(Quaternion(Vector3.UP,up))
    if "silver" in common:
        var ore := Silver.new(seed_v,grains,SHARED.silver,rock.batch,frame,plan.thickness,
                0.095*plan.hand,plan.phase,reserved,front)
        if not ore.pin.is_empty():
            genes["silver"] = LABELS.silver
            sites["silver"] = [ore.pin]
    var mat := Grains.material(cores,Vector3(0.36,0.25,0.18),SHARED.druzy,SHARED.silver)
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("stone",load(Matrix.GRANITE))
    mat.set_shader_parameter("relief",load(Matrix.RELIEF))
    Grains.finish(root,grains,mat)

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
    mat.set_shader_parameter("free_crystal",plan.habit==Layout.Habit.FLOATER)
    if plan.inside==Layout.Inside.GHOST:
        mat.set_shader_parameter("phantom_style",1+mini(2,int(plan.prisms[0].phase*3.0)))
    mat.set_shader_parameter("stone",load(Matrix.MARBLE))
    mat.set_shader_parameter("granite",load(Matrix.GRANITE))
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("smoke_warmth",plan.warm)
    mat.set_shader_parameter("smoke_density",plan.opacity)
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
    var impacts := PackedVector4Array()
    impacts.resize(24)
    for i in Cut.LIMIT:
        var cut := plan.prisms[mini(i,plan.prisms.size()-1)]
        walls.append(cut.walls)
        peaks.append(cut.crown)
        strikes.append(cut.strike)
        if i>=12: continue
        for j in cut.impacts.size():
            var plane := cut.impacts[j]
            var n := plane.normal
            impacts[2*i+j] = Vector4(n.x,n.y,n.z,plane.d)
        var p := cut.origin
        var q := cut.frame.get_rotation_quaternion()
        roots.append(Vector4(p.x,p.y,p.z,cut.radius))
        rotations.append(Vector4(q.x,q.y,q.z,q.w))
        lengths.append(cut.height)
    mat.set_shader_parameter("profiles",walls)
    mat.set_shader_parameter("crowns",peaks)
    mat.set_shader_parameter("strikes",strikes)
    mat.set_shader_parameter("impacts",impacts)
    mat.set_shader_parameter("damaged",not plan.prisms[0].impacts.is_empty())
    mat.set_shader_parameter("roots",roots)
    mat.set_shader_parameter("rotations",rotations)
    mat.set_shader_parameter("lengths",lengths)
    mat.set_shader_parameter("neighbors",mini(12,plan.prisms.size()))
    return mat
