## Calcite on a fractured carbonate or ore vein. All geometry and lookup
## data belong to this build, including the anchors used by the card.
extends RefCounted

const TITLE := "Calcite"
const Batch := preload("res://scripts/astra/batch.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Growth := preload("res://scripts/astra/calcite_growth.gd")
const Companion := preload("res://scripts/astra/calcite_companion.gd")
const Labels := preload("res://scripts/astra/calcite_labels.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Sites := preload("res://scripts/astra/calcite_sites.gd")
const MASS_K := 2.71
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")

const LifeSurvey := preload("res://scripts/astra/life_survey.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Floater := Seam.Floater
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
var film := Rainbow.new()

const SHARED := {
    "tufts":{"forms":[Tufts.Form.PUFF,Tufts.Form.NEEDLES],
        "tones":[Tufts.Tone.GREEN,Tufts.Tone.DARK],"radius":0.19,"count":3},
    "inkspots":{"tones":[Seam.Dendrite.Tone.MANGANESE],
        "habits":[Seam.Dendrite.Habit.CORAL,Seam.Dendrite.Habit.PLUME],"scale":Vector2(2.04,0.82)},
    "irid":{"chance":0.18,"blaze":0.045},
    "enhydro":{"chance":0.16, "max_wear":0.94, "min_light":0.42, "grade":0.73},
    "anomaly":{"chance":0.108, "tint":Vector3(1.0,0.78,0.56), "scale":1.27,
        "density":0.94, "cubic":false, "shift":0.44},
    "chlorite":{"chance":0.14, "zone":0.79, "flakes":true},
    "limonite":{"chance":0.094, "tint":Vector3(1.0,0.86,0.63), "density":0.86, "height":0.93},
    "druzy":{"chance":0.106, "scale":1.24, "density":0.12, "slope":-0.09,
        "front":0.21, "tint":Vector3(1.0,0.91,0.77), "bounce":0.51},
    "silver":{"chance":0.097, "scale":0.81, "clusters":3, "shine":0.76, "bounce":0.59}
}
const VEILS := preload("res://assets/astra/inclusions.png")
const TERRACES := preload("res://assets/astra/calcite_etch.png")

var shared: Array[String] = []
var anomaly := -1.0
var coats: Array[Batch] = []
var seam: Seam
var growth: Growth
var guest: Companion
var labels: Labels
var cores := PackedVector4Array()
var spins := PackedVector4Array()
var axes := PackedVector4Array()
var chips := PackedVector4Array()

const Planet := preload("res://scripts/astra/common/planet.gd")

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Planet.genes(seed_v,"calcite")

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,0.08): return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x45b7e11,Vector3(0.21,0.42,0.61))

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    # This branch's card adapter does not invoke the optional bridge.
    # Load it only for requested layers, after the game autoloads exist.
    var kinds: Array = opts.get("astra_life",[])
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("astra_life="):
            kinds = Array(arg.trim_prefix("astra_life=").split(",",false))
    var bridge: GDScript
    if not kinds.is_empty():
        bridge = load("res://scripts/astra/our_life.gd")
        if bridge.get("kinds")!=kinds: bridge.set("kinds",kinds)
    var root := new()._make(seed_v,clampi(int(opts.get("integ",100)),0,100))
    if bridge: bridge.call("grow",root,seed_v)
    return root

# A short dogtooth fan in clear spar. Pack the actual bevelled teeth
# for the same double refraction as the large crystals, without a deposit.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    var group := new()
    var glass := Batch.new()
    var rng := RandomNumberGenerator.new()
    rng.seed=seed_v ^ 0x384fd91
    var grit := FastNoiseLite.new()
    grit.seed=seed_v ^ 0x7d21295
    grit.frequency=3.2
    grit.fractal_octaves=2
    var count := rng.randi_range(3,5)
    var bias := rng.randf_range(-0.24,0.24)
    for i in count:
        var side := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
        var spread := 0.0 if i==0 else rng.randf_range(0.32,0.82)
        var axis := (Vector3(bias,1,-0.08)+side*spread).normalized()
        var r := 0.41 if i==0 else rng.randf_range(0.18,0.32)
        var h := rng.randf_range(2.27,2.95)
        var at := axis*r*h*0.51+side*spread*0.48
        var gem := Habit.new(at,Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,rng.randf()*TAU),
                r,Habit.Form.TOOTH,h,rng.randf_range(0.207,0.404),rng.randf_range(0.84,1.0),
                rng.randf_range(0.14,0.53),rng.randf())
        gem.finish(rng,Plane(),Plane())
        group._pack(gem)
        gem.emit(glass,i,grit)
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/calcite.gdshader")
    group._bind(mat,count)
    mat.set_shader_parameter("floating",true)
    mat.set_shader_parameter("veils",VEILS)
    mat.set_shader_parameter("terraces",TERRACES)
    mat.set_shader_parameter("water",Seam.COLOURS[Seam.Body.CLEAR][0])
    mat.set_shader_parameter("rim_tint",Seam.COLOURS[Seam.Body.CLEAR][1])
    mat.set_shader_parameter("calcite_density",rng.randf_range(0.75,1.28))
    glass.finish(root,TITLE,mat,"calcite")
    preload("res://scripts/astra/copper_piece.gd").fit(root,glass.positions,size)
    return root

# Recover the mineral hidden behind the common Phantom badge without
# emitting the rough's meshes, matrix or surface colonies.
static func gem_deposit(seed_v: int) -> int:
    var spar := new()
    spar._prepare_seam(seed_v,rock_share(seed_v))
    return spar.seam.deposit

func _prepare_seam(seed_v: int, share: Dictionary) -> void:
    var margin := Vector2(1.17,1.26)
    if share.kind=="compact": margin = Vector2.ONE
    if share.kind=="wide": margin = Vector2(1.39,1.56)
    seam = Seam.new(seed_v,margin,share.kind=="none")
    _draw_shared(seed_v)

func _make(seed_v: int, integ := 100) -> Node3D:
    var share := rock_share(seed_v)
    if share.kind!="none" and LifeSurvey.prefetch.is_valid(): LifeSurvey.prefetch.call(seed_v)
    _prepare_seam(seed_v,share)
    var root: Node3D = Enhydro.new() if "enhydro" in shared else Node3D.new()
    root.name = TITLE
    var grit := FastNoiseLite.new()
    grit.seed = seed_v ^ 0x7d21295
    grit.frequency = 3.2
    grit.fractal_octaves = 2
    growth = Growth.new(seed_v,seam)
    if seam.companion!=Seam.Companion.NONE:
        guest = Companion.new(seed_v,growth)
        guest.finish(root,VEILS)
    var sites: Sites
    if seam.bed:
        sites = Sites.new(seam,guest)
        growth.slot = sites.slot
        growth.grow()
    if integ<88:
        _damage(seed_v,integ)
    var glass := Batch.new()
    for i in seam.gems.size():
        var gem := seam.gems[i]
        _pack(gem)
        gem.emit(glass,i,grit)
    film.coat(seed_v,glass,SHARED.irid.chance,SHARED.irid.blaze)
    root.set_meta("irid_area",film.area)
    labels = Labels.new(glass,growth,guest)
    _inclusions(root,glass)
    var palette: String = Seam.Body.keys()[seam.body].to_lower()
    var primary := seam.gems[0]
    labels._pin(palette,palette.capitalize(),glass,0,primary.center,primary.radius)
    if film.area>0:
        labels.genes["irid"] = film.label()
        labels.grown["irid"] = [film.pin]
    var growth_roll := RandomNumberGenerator.new()
    growth_roll.seed = seed_v ^ 0x29da781
    var draw := growth_roll.randf()
    if sites: _matrix(root,seed_v,glass,sites,draw)
    var mat := _optics(seed_v)
    if root is Enhydro:
        root.seal(mat)
    Planet.bind(root,seed_v,seam.window.draw,labels.genes,labels.grown,mat,glass,primary.center,primary.radius)
    glass.finish(root,"Spar",mat)
    root.get_child(-1).set_meta("crystal",true)
    root.set_meta("rock_share",share)
    if not sites:
        Floater.publish(root)
        LifeSurvey.publish(root,glass.positions,[])
    _weigh(root,glass)
    if sites and labels.genes.size()<5: _growths(root,seed_v,draw)
    root.set_meta("grown",labels.grown)
    root.set_meta("composition",Seam.GROUP_NAMES[seam.group])
    root.set_meta("palette",palette)
    root.set_meta("astra_palette",palette.capitalize())
    root.set_meta("astra_genes",Batch.card_badges(labels.genes,palette))
    root.set_meta("glow",seam.glow)
    return root

func _matrix(root: Node3D,seed_v: int,glass: Batch,sites: Sites,draw: float) -> void:
    if "silver" in shared or "druzy" in shared:
        _surface(root,seed_v,glass)
    # Survey the completed coats before reserving tuft disks. Bake
    # their contact shadows with the rest of the young growth.
    sites.publish(root,glass,growth.young,coats,guest)
    if draw>=0.21 and draw<0.37 and labels.genes.size()<5:
        var tufts := Tufts.new()
        var shadow := func(p: Vector3,r: float,_factor: float) -> void: seam.bed.shade(p,r)
        var pin := tufts.grow(root,seed_v,SHARED.tufts,sites.pin,shadow)
        if not pin.is_empty():
            labels.genes[Tufts.KEY] = Tufts.LABEL
            labels.grown[Tufts.KEY] = [pin]
            tufts.finish(root)
    seam.bed.bake(growth.young)
    var host := ShaderMaterial.new()
    host.shader = load("res://shaders/astra/calcite_host.gdshader")
    _bind(host)
    Inclusions.iron(host,SHARED.limonite if "limonite" in shared else {})
    seam.bed.finish(root,host)
    var late := ShaderMaterial.new()
    late.shader = load("res://shaders/astra/calcite_growth.gdshader")
    _bind(late)
    late.set_shader_parameter("irid_area",film.area)
    late.set_shader_parameter("veils",VEILS)
    late.set_shader_parameter("terraces",TERRACES)
    late.set_shader_parameter("water",seam.core)
    late.set_shader_parameter("rim",seam.rim)
    growth.young.finish(root,"Druse",late)
    if not growth.young.positions.is_empty():
        root.get_child(-1).set_meta("crystal",true)

# Integrate the closed triangle shells in root space. Indexed rock,
# faceted spar and young calcite all have a consistent winding.
func _volume(points: PackedVector3Array, index := PackedInt32Array()) -> float:
    var six := 0.0
    if index.is_empty():
        for i in range(0,points.size(),3):
            six += points[i].dot(points[i+1].cross(points[i+2]))
    else:
        for i in range(0,index.size(),3):
            six += points[index[i]].dot(points[index[i+1]].cross(points[index[i+2]]))
    return absf(six)/6.0

func _weigh(root: Node3D, glass: Batch) -> void:
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var rock := _volume(seam.bed.points,seam.bed.indices) if seam.bed else 0.0
    var mineral := _volume(glass.positions)+_volume(growth.young.positions)
    root.set_meta("mass",{"rock":rock*1.47,"min":mineral*MASS_K,
            "span":bounds.get_longest_axis_size(),"units":mineral})

func _damage(seed_v: int, integ: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x7ad0f13
    var stage := 1 if integ>=70 else (2 if integ>=50 else 3)
    for i in mini(seam.gems.size(),stage+1):
        var level := stage if i==0 or (stage==3 and i==1) else maxi(1,stage-i)
        seam.gems[i].break_corner(level,rng.randf_range(0.33,0.68),seam.hand if i%2==0 else -seam.hand)

func _pack(gem: Habit) -> void:
    var o := gem.center
    var q := gem.frame.transposed().get_rotation_quaternion()
    cores.append(Vector4(o.x,o.y,o.z,gem.radius))
    spins.append(Vector4(q.x,q.y,q.z,q.w))
    var span := gem.spacing
    var attr := Vector3(gem.footprint,span.x/span.y,span.x/span.z)
    for k in 3:
        var v := gem.axes[k]
        axes.append(Vector4(v.x,v.y,v.z,attr[k]))
    chips.append_array(gem.cuts)
    for i in 2-gem.fresh:
        chips.append(Vector4(0,0,0,8))

func _bind(mat: ShaderMaterial, count: int = seam.gems.size()) -> void:
    cores.resize(Seam.MAX_GEMS)
    spins.resize(Seam.MAX_GEMS)
    axes.resize(3*Seam.MAX_GEMS)
    chips.resize(4*Seam.MAX_GEMS)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("axes",axes)
    mat.set_shader_parameter("chips",chips)
    mat.set_shader_parameter("count",count)

func _optics(sd: int) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/calcite.gdshader")
    _bind(mat)
    if seam.bed:
        seam.bed.bind(mat)
        mat.set_shader_parameter("vug_height",seam.bed.hollow)
    else:
        mat.set_shader_parameter("floating",true)
    mat.set_shader_parameter("veils",VEILS)
    mat.set_shader_parameter("terraces",TERRACES)
    if seam.deposit==Seam.Deposit.OXIDE:
        Seam.Dendrite.bind(mat,sd,SHARED.inkspots)
    elif seam.deposit==Seam.Deposit.IRIS:
        Seam.IrisVeil.bind(mat,&"veils",&"growth")
    if guest:
        guest.bind(mat)
    mat.set_shader_parameter("water",seam.core)
    mat.set_shader_parameter("rim_tint",seam.rim)
    mat.set_shader_parameter("calcite_density",seam.density)
    mat.set_shader_parameter("ink_pattern",seam.ink)
    mat.set_shader_parameter("plume",labels.plume)
    mat.set_shader_parameter("axis_height",labels.axis_height)
    mat.set_shader_parameter("focus",labels.focus)
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("group",seam.group)
    mat.set_shader_parameter("deposit",seam.deposit)
    Inclusions.bind(mat,labels.genes,seam.hand,anomaly,SHARED)
    return mat

# One inclusion per specimen, independent of later growth on the faces.
func _draw_shared(seed_v: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x726cab1
    var lead := seam.gems[0]
    var absorption := Vector3.ZERO
    for j in 3:
        absorption[j] = -log(seam.core[j])/log(2.0)*seam.density*lead.radius
    var choices := Inclusions.draw(rng,SHARED,lead.wear,absorption,true,false,seam.window)
    var occupied := seam.deposit!=Seam.Deposit.NONE
    for key in choices:
        if not seam.bed and key in ["limonite","silver","druzy"]: continue
        if key in ["enhydro","anomaly","chlorite"]:
            if occupied: continue
            occupied = true
            # Preserve the old green interval in the common RNG stream.
            if key=="chlorite":
                seam.deposit = Seam.Deposit.GREEN
                continue
            if key=="anomaly": anomaly = rng.randf()
        if key=="silver" and seam.companion!=Seam.Companion.NONE: continue
        shared.append(key)
    if not occupied:
        var draw := seam.window.roll(rng)
        if draw<0.09:
            seam.deposit = Seam.Deposit.PEARL
        elif seam.group==Seam.Group.FREE and seam.body==Seam.Body.CLEAR and draw<0.59:
            seam.deposit = Seam.Deposit.IRIS

func _inclusions(root: Node3D, glass: Batch) -> void:
    var lead := seam.gems[0]
    if root is Enhydro:
        var bounds: Array[Plane] = []
        for plane in lead.planes:
            bounds.append(Plane(lead.frame*plane.normal,plane.d))
        root.shape(bounds,lead.radius,SHARED.enhydro.grade,lead.tone,seam.hand,lead.frame)
        labels._pin("enhydro","Enhydro",glass,0,lead.center+root.origin*lead.radius,lead.radius)
    if "anomaly" in shared:
        labels._pin("anomaly","Anomaly",glass,0,lead.center,lead.radius)
    if "limonite" in shared:
        var target := Vector3.ZERO
        var best := -INF
        var id := 0
        for i in range(0,glass.positions.size(),3):
            var p := glass.positions[i]
            var n := glass.normals[i]
            if n.z<0.24 or glass.tints[i].b>0.9: continue
            var height := p.y-seam.bed.point(p.x,p.z).y
            var score := p.z+0.27*n.z-3.1*absf(height-0.093)
            if score>best:
                best = score
                target = p
                id = roundi(glass.coords[i].x)
        labels._pin("limonite","Limonite stains",glass,id,target,0.23)

func _surface(root: Node3D, sd: int, glass: Batch) -> void:
    var bed := seam.bed
    var frame := Basis(Quaternion(Vector3.UP,Vector3(-bed.slope,1,bed.pitch).normalized()))
    var blockers := TriangleMesh.new()
    blockers.create_from_faces(glass.positions)
    var front := func(p: Vector3) -> bool:
        return blockers.intersect_segment(p,p+Vector3(0,0.86,4)).is_empty()
    var blocked := func(p: Vector3, r: float) -> bool: return not growth._open(p,r)
    var mat := Grains.material(cores,seam.core.lerp(seam.rim,0.42),SHARED.druzy,SHARED.silver)
    bed.bind_stone(mat)
    mat.set_shader_parameter("relief",Seam.Host.RELIEF)
    mat.set_shader_parameter("strata",frame.transposed())
    if "druzy" in shared and labels.genes.size()<5:
        var facets: Array[Facets] = []
        for gem in seam.gems:
            var faces := Facets.new(gem.center,gem.frame,gem.radius)
            for i in gem.faces.size()-gem.fresh:
                var normal := gem.planes[i].normal
                # Leave the broad entrance face clear over a tree or veil.
                # The smaller crystals and the other faces still bear sugar.
                if labels.axis_height>0 and gem==seam.gems[0] and (gem.frame*normal).dot(Labels.EYE)>0.74:
                    continue
                faces.add(gem.faces[i],normal)
            facets.append(faces)
        var windows := {}
        for key in labels.grown:
            windows[key] = labels.grown[key][0][0]
        var grains := Batch.new()
        var coat := Druzy.new(sd,grains,facets,windows,SHARED.druzy,blocked,front)
        _coat(root,"druzy","Druzy coat",grains,coat.pin,mat)
    if "silver" in shared and labels.genes.size()<5:
        var rock := Batch.new()
        for i in bed.indices:
            rock.positions.append(bed.points[i])
            rock.normals.append(bed.normals[i])
        var grains := Batch.new()
        var ore := Silver.new(sd,grains,SHARED.silver,rock,frame,bed.thickness,
                bed.joint.x*0.12,bed.phase,blocked,front)
        _coat(root,"silver","Silver",grains,ore.pin,mat)

func _coat(root: Node3D,key: String,title: String,grains: Batch,pin: Array,mat: ShaderMaterial) -> void:
    if pin.is_empty(): return
    labels.genes[key] = title
    labels.grown[key] = [pin]
    coats.append(grains)
    grains.finish(root,key,mat)
    root.get_child(-1).set_meta("gene",key)

func _growths(root: Node3D,sd: int,draw: float) -> void:
    if draw<0.052:
        var pin := Sprout.grow(root,sd,_bud,0.154,Color(1.0,0.79,0.42))
        if not pin.is_empty():
            labels.genes["sprout"] = "Living druse"
            labels.grown["sprout"] = [pin]
    elif draw<0.13:
        var pin := Coral.new().grow(root,sd,0.21,Color(0.94,0.102,0.043),3)
        if not pin.is_empty():
            labels.genes["coral"] = "Coral"
            labels.grown["coral"] = [pin]
    elif draw<0.21:
        var pins := Bubbles.place(root,sd,root.get_meta("mass").span)
        if not pins.is_empty():
            labels.genes["bubbles"] = "Bubbles"
            labels.grown["bubbles"] = pins

func _bud(root: Node3D,rng: RandomNumberGenerator,r: float,length: float) -> MeshInstance3D:
    var batch := Batch.new()
    var angle := rng.randf_range(0.21,0.38)
    batch.height = length/(2*r)
    batch.scale = r
    batch.origin = Vector3.UP*length*0.5
    Growth.tooth(batch,batch.height,angle,Color(rng.randf(),0.45,0.94,0.63),Vector2(angle,r))
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/calcite_growth.gdshader")
    mat.set_shader_parameter("veils",VEILS)
    mat.set_shader_parameter("terraces",TERRACES)
    mat.set_shader_parameter("water",seam.core)
    mat.set_shader_parameter("rim",seam.rim)
    mat.set_shader_parameter("irid_area",film.area)
    batch.finish(root,"Bud",mat)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",batch.positions)
    return body
