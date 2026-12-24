extends RefCounted

const TITLE := "Native Gold"
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Lode := preload("res://scripts/astra/gold_lode.gd")
const Gold := preload("res://scripts/astra/gold_smith.gd")
const Branches := preload("res://scripts/astra/gold_branches.gd")
const Leaf := preload("res://scripts/astra/gold_leaf.gd")
const Placer := preload("res://scripts/astra/gold_placer.gd")
const Reef := preload("res://scripts/astra/gold_reef.gd")
const Sites := preload("res://scripts/astra/gold_sites.gd")
const Companion := preload("res://scripts/astra/gold_companion.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const Ledges := preload("res://scripts/astra/gold_ledges.gd")

const Batch := preload("res://scripts/astra/batch.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const TUFT_STYLE := {
    forms=[Tufts.Form.NEEDLES,Tufts.Form.PUFF],tones=[Tufts.Tone.DARK,Tufts.Tone.GREEN],
    radius=0.21,count=3
}
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")

# One late deposit on bare finds. Gold has no transmitted ray.
const SHARED := {
    "enhydro":{"reserved":true}, "chlorite":{"reserved":true}, "anomaly":{"reserved":true},
    "druzy":{"chance":0.21, "scale":1.34, "density":0.22, "slope":-0.18, "front":0.19,
        "tint":Vector3(0.94,1.04,1.21), "bounce":0.23, "radius":0.32},
    "limonite":{"chance":0.19, "tint":Vector3(1.16,0.82,0.52), "density":0.93, "height":0.86},
    "silver":{"chance":0.22, "scale":0.89, "clusters":3, "shine":0.85, "bounce":0.31,
        "strike":0.23}
}

enum Habit { FEATHER, LEAF, WIRE, OCTAHEDRA, PLACER, REEF }
const ENABLE_QUARTZ := true
const ENABLE_GARNET := true
const ENABLE_CELESTINE := true
const ENABLE_CHRYSOCOLLA := false
const MINERAL_K := 0.74

var rng := RandomNumberGenerator.new()
var genes := {}
var targets := {}
var hand: float
var habit: int
var bed: Lode
var smith: Gold

static func rock_share(seed_v: int) -> Dictionary:
    return _share(seed_v,traits(seed_v).habit)

static func _share(seed_v: int,habit_id: int) -> Dictionary:
    if habit_id==Habit.PLACER: return {kind="none",open=0.0}
    # Rounded exposed areas from 3,055 bed-normal rays on seeds 1–512.
    return RockShare.roll(seed_v ^ 0x2b70d3cd,Vector3(0.37,0.57,0.73))

static func build(seed_v: int,opts: Dictionary = {}) -> Node3D:
    return new()._make(seed_v,clampi(int(opts.get("integ",100)),0,100))

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _pin(key: String, label: String, p: Vector3) -> void:
    genes[key] = label
    targets[key] = p

static func traits(seed_v: int) -> Dictionary:
    var habit_id: int
    var chooser := RandomNumberGenerator.new()
    chooser.seed = seed_v ^ 0x7d255df
    var roll := chooser.randf()
    if roll<0.24: habit_id = Habit.FEATHER
    elif roll<0.44: habit_id = Habit.LEAF
    elif roll<0.60: habit_id = Habit.WIRE
    elif roll<0.745: habit_id = Habit.OCTAHEDRA
    elif roll<0.885: habit_id = Habit.PLACER
    else: habit_id = Habit.REEF
    var hopper := habit_id==Habit.OCTAHEDRA and chooser.randf()<0.52
    var eye := habit_id==Habit.PLACER and chooser.randf()<0.42
    var alloy := chooser.randf()<0.13 and habit_id<Habit.PLACER
    var pocket := RandomNumberGenerator.new()
    pocket.seed = seed_v ^ 0x16631a97
    var cohabit := pocket.randf()
    var companion := ""
    if cohabit<0.24 and ENABLE_QUARTZ:
        companion = "quartz"
    elif cohabit>=0.24 and cohabit<0.37:
        if ENABLE_CHRYSOCOLLA: companion = "chrysocolla"
        elif ENABLE_GARNET: companion = "garnet"
    elif cohabit>=0.37 and cohabit<0.48 and not alloy and ENABLE_CELESTINE:
        companion = "celestine"
    if habit_id==Habit.PLACER: companion = ""
    # A single late event on the exposed gold. Preserve the original
    # alloy, habit and rock draws, including their order.
    var late := RandomNumberGenerator.new()
    late.seed = seed_v ^ 0x17a5b993
    var event := late.randf()
    var growth := ""
    if not alloy:
        if event<0.14: growth = "irid"
        elif habit_id<Habit.PLACER:
            # Keep each rarer shape inside its original seed interval.
            var odd := Atypical.choose(event,0.15,0.051,[1],0)
            odd = Atypical.choose(event,0.33,0.051,[2],odd)
            growth = ["","comb","silk"][odd]
    var deposit := ""
    if habit_id!=Habit.PLACER and not alloy and growth.is_empty() and companion.is_empty():
        var weather := RandomNumberGenerator.new()
        weather.seed = seed_v ^ 0x794ab23
        var common := Inclusions.draw(weather,SHARED,0.0,Vector3.ZERO,false)
        if not common.is_empty():
            deposit = common[0]
    var effect := RandomNumberGenerator.new()
    effect.seed = seed_v ^ 0x31d5cb9
    # The ink needs a continuous reflecting surface wider than a wire.
    var eclipse := effect.randf()<0.18 and habit_id in [Habit.OCTAHEDRA,Habit.PLACER,Habit.LEAF] and growth!="irid"
    var zoned := effect.randf()<0.18 and not alloy and not eclipse and growth!="irid"
    return {habit=habit_id,eclipse=eclipse,zoned=zoned, hopper=hopper, eye=eye, alloy=alloy, palette=chooser.randi_range(0,2),
            companion=companion,growth=growth,deposit=deposit}

func _make(seed_v: int,integ: int) -> Node3D:
    if Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    rng.seed = seed_v ^ 0x4299c161
    var root := Node3D.new()
    root.name = TITLE
    var picks := traits(seed_v)
    habit = picks.habit
    var share := _share(seed_v,habit)
    root.set_meta("rock_share",share)
    var hopper: bool = picks.hopper
    var eye: bool = picks.eye
    var alloy: bool = picks.alloy
    var palette: int = picks.palette
    hand = -1.0 if rng.randf()<0.5 else 1.0
    if share.kind!="none":
        _make_bed(seed_v,share,palette)
    smith = Gold.new(seed_v,bed)
    var cluster := Branches.new(seed_v,smith,bed,hand)
    var composition := ["dendrite","leaf","wire","hopper" if hopper else "octahedron","eye" if eye else "nugget","reef"]
    root.set_meta("composition",composition[habit])
    match habit:
        Habit.FEATHER:
            cluster.feather()
        Habit.LEAF:
            Leaf.new(seed_v,cluster)
        Habit.WIRE:
            cluster.wire()
        Habit.REEF:
            Reef.new(seed_v,cluster)
        Habit.PLACER:
            Placer.new(seed_v,cluster,eye)
            _pin("floater","Floater",cluster.main)
        Habit.OCTAHEDRA:
            cluster.octahedra(hopper)
    # Both wire and feather use moving stems. The metal shader gets the
    # very same roots, so static nuggets and leaves cannot earn this chip.
    if not smith.roots.is_empty():
        _pin("living_gold","Living gold",cluster.tip)
        var price := {"living_gold":1.0}
        root.set_meta("astra_prices",price)
        root.set_meta("astra_points",price)
    if picks.growth=="comb" or picks.growth=="silk":
        var comb: bool = picks.growth=="comb"
        _pin(Atypical.KEY,Atypical.LABEL,cluster.overgrowth(comb))
    elif picks.growth=="irid":
        _pin("irid","Rainbow film",cluster.main)
    smith.stem_id = 0.0
    var primary_end := smith.positions.size()
    if bed and habit!=Habit.REEF:
        _scatter()
    if integ<88:
        smith.fracture(integ,hand)
    var alloy_scale := 0.0
    if alloy:
        # The last growth zone depends on the height of this particular
        # specimen. A low twin and a long wire should both show the alloy.
        var apex := Vector3.ZERO
        for i in (smith.positions.size() if integ<88 else primary_end):
            var p := smith.positions[i]
            if p.y>apex.y:
                apex = p
        alloy_scale = 1.0/maxf(0.1,apex.y)
        var at := cluster.tip if integ>=88 and cluster.tip.y>apex.y*0.87 else apex
        _pin("electrum","Electrum",at)
    if picks.eclipse:
        _pin("anomaly","Anomaly",cluster.main)
    if picks.zoned:
        smith.zone_range(primary_end if integ>=88 else smith.positions.size())
        var middle := cluster.main
        middle.y = lerpf(smith.zone.x,smith.zone.y,0.48)
        _pin("zoned","Zoned",middle)
    var sites := Sites.new(bed,smith)
    var accessory := PackedVector3Array()
    var companion: String = picks.companion
    var bloom: Companion
    if not companion.is_empty():
        bloom = Companion.new(seed_v,companion,sites)
        _pin(companion,bloom.title,bloom.pin)
        accessory = bloom.grain.positions
    var grown := sites.labels(targets)
    if not picks.deposit.is_empty():
        accessory = _deposit(seed_v,picks.deposit,root,sites,grown,cluster.main,cluster.pit)
    if bed:
        Ledges.new(root,seed_v,sites,smith.positions,accessory)
    else:
        root.set_meta("life_area",[])
        root.set_meta("life_spots",[])
    var field := Field.new(smith.positions,bed.rock.positions if bed else PackedVector3Array(),accessory)
    Survey.publish(root,smith.positions,[bed.rock.positions,accessory] if bed else [])
    if bed and Survey.ground: root.set_meta("life_top",[bed.skin,Lode.SCALE])
    if bed and Survey.crowns:
        root.set_meta("life_field",{rim=PackedVector2Array(),boxes=[],keys_by_part={},measured_base=true})
    # One draw for all ledge growths. Fibres need to cast contact shadows
    # before the lode uploads its texture. Bubbles need the final span.
    var draw := 1.0
    if bed and genes.size()<5:
        var pick := RandomNumberGenerator.new()
        pick.seed = seed_v ^ 0x29da781
        draw = pick.randf()
        if draw>=0.21 and draw<0.37:
            var tufts := Tufts.new()
            var style := TUFT_STYLE.duplicate()
            style.visible = func(p: Vector3,r: float) -> bool:
                return not sites._blocked(p+Vector3.UP*r*0.68,Sites.VIEW)
            var pin := tufts.grow(root,seed_v,style,bed.pin,bed.shade)
            if not pin.is_empty():
                genes[Tufts.KEY]=Tufts.LABEL
                grown[Tufts.KEY]=[pin]
                tufts.finish(root)
        elif draw>=0.37 and draw<0.46 and not genes.has("druzy"):
            _crust(root,seed_v,sites,grown)
    if bloom:
        bloom.finish(root,companion,field)
    if bed: bed.finish(root,field,SHARED.limonite if genes.has("limonite") else {})
    var film := Vector4.ZERO
    var rain := Rainbow.new()
    if grown.has("irid"):
        # Centre the deposition on an exposed patch of metal, even when
        # a younger crystal obscures the original point of nucleation.
        var p: Vector3 = grown.irid[0][0]
        film = Vector4(p.x,p.y,p.z,(0.29+0.15*(bed.width if bed else 0.81))*1.118) # (20.12, owner) +25 % area
        rain.area = smith.coverage(seed_v,film)
        genes.irid = "Rainbow film <1%" if rain.area<0.005 else rain.label()
    root.set_meta("irid_area",rain.area)
    if grown.has("anomaly") and Inclusions.kept(seed_v,"gold"):
        smith.eclipse_center = grown.anomaly[0][0]
    if not genes.has("druzy"): smith.coat_center = Vector3.ZERO
    smith.metal(root,alloy_scale,field,film)
    # Gold's contract uses raw mineral volume for units. Only substantial
    # bodies contribute to it. Thin coatings still affect the outer span.
    var mineral := smith.volume()
    if bloom: mineral += bloom.grain.volume()
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    root.set_meta("mass",{rock=bed.rock.volume()*1.47 if bed else 0.0,min=mineral*MINERAL_K,
            span=bounds.get_longest_axis_size(),units=mineral})
    if draw<0.21:
        _growth(root,seed_v,field,bounds.get_longest_axis_size(),grown,draw)
    if Survey.enabled and not smith.roots.is_empty():
        smith.guard_flight(root)
    # (22.12) the stepped octahedra are named as fluorite's: Hopper, first in the row as a way of growing
    if picks.hopper:
        genes = {"hopper":"Hopper"}.merged(genes)
        grown.hopper = sites.labels({"hopper":cluster.tip}).hopper
    root.set_meta("astra_genes",_tide(genes))
    root.set_meta("grown",_tide(grown))
    Inclusions.settle(root,seed_v,"gold")
    root.set_meta("glow",[Color("454161"),Color("28494b"),Color("573946")][palette])
    return root

# (22.12, owner) The colour that wanders over the metal is the common Living tide, not the still film of the other
# species. Its draw, size and look stay; only the key and the name change, in the same place of the row.
func _tide(record: Dictionary) -> Dictionary:
    if not record.has("irid"): return record
    var out := {}
    for key: String in record:
        out["living_tide" if key=="irid" else key]="Living tide" if key=="irid" and record[key] is String else record[key]
    return out

# Small quartz points on exposed rock. Follow the main split and the
# subsidiary veinlet in gold_lode.gdshader, before the scan perturbation.
func _crust(root: Node3D,sd: int,sites: Sites,grown: Dictionary) -> void:
    var grains := Batch.new()
    var coat := Druzy.new(sd,grains,[],{},SHARED.druzy,Callable(),Callable())
    var strike := bed.frame*Vector3(1,0,bed.fault)
    var along := Vector2(strike.x,strike.z).normalized()
    for k in 4:
        var best := 0.0
        var center := Vector3.ZERO
        var radius := 0.0
        for row: Array in root.get_meta("life_area"):
            var r := minf(0.205,row[2])
            if r<(0.095 if k==0 else 0.061): continue
            var p: Vector3 = row[0]
            var q := bed.frame.transposed()*p
            var split := q.z-bed.fault*q.x+0.46*q.y+0.056*sin(5.6*q.x+bed.phase)
            var gap := minf(absf(split),absf(split-0.43-0.21*q.x))
            if gap>0.105: continue
            var score: float = r*(1.0+0.58*p.z+row[1].dot(Sites.VIEW)-3.0*gap)
            if score>best and not sites._blocked(p,Sites.VIEW):
                best=score
                center=p
                radius=r
        if best==0.0: break
        # Leave space for the leaning tips inside the measured disk.
        var start := coat.coverage
        for i in maxi(10,roundi(1900*radius*radius)):
            var turn := 2.399963*i
            var offset := along*cos(turn)+along.orthogonal()*sin(turn)*0.59
            var xz := Vector2(center.x,center.z)+offset*radius*coat.rng.randf_range(0.0,0.68)
            var p := bed.pin(xz)
            if not p.is_finite(): continue
            var u := Vector3.RIGHT.rotated(Vector3.UP,coat.rng.randf_range(0,TAU))
            var axis := Vector3.UP.rotated(u,coat.rng.randf_range(-0.41,0.41))
            var size := minf(0.029,radius*0.16)*coat.rng.randf_range(0.43,1.0)
            # A tilted foot can emerge through the flank of a steep shelf.
            var bottom := p-axis*size*0.94
            var roof := bed.pin(Vector2(bottom.x,bottom.z))
            if roof.is_finite() and roof.y>bottom.y+0.001:
                coat._grain(p,axis,u,size,true)
        if coat.coverage>start:
            Ground.reserve(root,center,radius)
            bed.shade(center,radius,0.74)
    if coat.pin.is_empty(): return
    genes.crust="Crystal crust"
    grown.crust=[coat.pin]
    if root.has_meta("life_geometry"):
        root.get_meta("life_geometry").append(grains.positions)
    var mat := Grains.material(PackedVector4Array(),Vector3(1,0.81,0.54),SHARED.druzy,SHARED.silver)
    bed.bind_stone(mat)
    grains.finish(root,"Crystal crust",mat,"crust")

func _growth(root: Node3D,sd: int,field: Field,span: float,grown: Dictionary,draw: float) -> void:
    if draw<0.052:
        var pin := Sprout.grow(root,sd,_bud.bind(field),0.17,Color(1.0,0.59,0.12))
        if not pin.is_empty():
            genes.sprout="Living druse"
            grown.sprout=[pin]
    elif draw<0.13:
        var pin := Coral.new().grow(root,sd,0.21,Color("a51321"),3)
        if not pin.is_empty():
            genes.coral="Coral"
            grown.coral=[pin]
    elif draw<0.21:
        var pins := Bubbles.place(root,sd,span)
        if not pins.is_empty():
            genes.bubbles="Bubbles"
            grown.bubbles=pins

func _bud(root: Node3D,pick: RandomNumberGenerator,r: float,h: float,field: Field) -> MeshInstance3D:
    var bud := Gold.new(pick.randi(),null)
    # (24.12, owner) An octahedron drawn out to the height of a prism reads as a calcite tooth. Wire gold sprouts
    # curling wires, feathers - small feathers, the other habits - knots of true octahedra.
    if habit==Habit.WIRE: _bud_wires(bud,r,h)
    elif habit==Habit.FEATHER: _bud_feather(bud,r,h)
    else: _bud_knot(bud,r,h)
    # The growing bodies share the reflection volume, with a private pulse.
    var mat := bud.material(field)
    mat.set_shader_parameter("bud_veil",0.0)
    bud.finish(root,"Octahedron",mat,"sprout")
    var body: MeshInstance3D = root.get_child(-1)
    body.material_override = mat
    body.set_meta("sprout_solid",true)
    body.set_meta("sprout_faces",bud.positions)
    return body

# Feather gold: a chain of octahedra in parallel growth, each on the point of the one below, with side arms.
func _bud_feather(bud: Gold,r: float,h: float) -> void:
    var size := r*0.86
    var y := size*0.55
    var frame := Basis(Vector3.UP,bud._f(0.0,TAU))
    while size>r*0.24 and y+size<h*0.94:
        var turn := frame*Basis(Vector3.RIGHT,bud._f(-0.07,0.07))
        bud.bud(Vector3.UP*y,turn,Vector3.ONE*size,0.13)
        for i in 4:
            if bud.rng.randf()>0.86: continue
            var side := turn*(Vector3.RIGHT if i<2 else Vector3.BACK)*(1.0 if i%2 else -1.0)
            var arm := size*bud._f(0.40,0.62)
            var at := Vector3.UP*(y+size*bud._f(-0.1,0.16))+side*size*bud._f(0.66,0.86)
            bud.bud(at,turn,Vector3.ONE*arm,0.13)
            bud.bud(at+(side+Vector3.UP*0.42)*arm*0.95,turn,Vector3.ONE*arm*0.58,0.13)
        y += size*1.02
        size *= bud._f(0.74,0.84)

# Crystal gold: a knot of true octahedra, a large one with others grown out of its shoulders, every one tipped its own way.
func _bud_knot(bud: Gold,r: float,h: float) -> void:
    var big := minf(r*1.55,h*0.34)
    var spin := bud._f(0.0,TAU)
    var center := Vector3.UP*big*0.86
    bud.bud(center,_tip(bud,0.30),Vector3.ONE*big,0.13,1)
    # the second on its shoulder, the third over them both: the group climbs askew, not as a mast
    var side := Vector3.RIGHT.rotated(Vector3.UP,spin)
    var second := center+(side*0.62+Vector3.UP*0.78)*big
    bud.bud(second,_tip(bud,0.55),Vector3.ONE*big*bud._f(0.60,0.72),0.13)
    bud.bud(second+(Vector3.UP*0.62-side*0.34)*big,_tip(bud,0.7),Vector3.ONE*big*bud._f(0.34,0.44),0.13)
    for i in bud.rng.randi_range(3,5):
        var out := Vector3.RIGHT.rotated(Vector3.UP,spin+1.3+1.15*i+bud._f(-0.3,0.3))
        bud.bud(center+(out*bud._f(0.62,0.84)+Vector3.UP*bud._f(-0.42,0.34))*big,_tip(bud,0.8),
                Vector3.ONE*big*bud._f(0.26,0.46),0.13)

func _tip(bud: Gold,lean: float) -> Basis:
    return Basis(Vector3.UP,bud._f(0.0,TAU))*Basis(Vector3.RIGHT,bud._f(-lean,lean))*Basis(Vector3.BACK,bud._f(-lean,lean))

# A tuft of tapering wires from one foot, each leaning its own way and curling at the tip.
func _bud_wires(bud: Gold,r: float,h: float) -> void:
    var count := bud.rng.randi_range(3,4)
    var start := bud._f(0.0,TAU)
    for i in count:
        var out := Vector3.RIGHT.rotated(Vector3.UP,start+TAU*i/count+bud._f(-0.4,0.4))
        var length_v := h*(0.80 if i==0 else bud._f(0.38,0.66))
        var curl := length_v*bud._f(0.13,0.19)
        var lean := bud._f(0.05,0.16) if i==0 else bud._f(0.20,0.42)
        var turns := bud._f(3.9,6.2)
        var thick := r*(0.36 if i==0 else bud._f(0.20,0.29))
        var path := PackedVector3Array()
        var radii := PackedFloat32Array()
        var p := out*r*0.16
        var heading := lean
        const N := 44
        for k in N+1:
            var t := k/float(N)
            path.append(p)
            radii.append(thick*(1.0-0.66*t)*(1.0+0.10*sin(9.0*t+start)))
            # straight up from the foot, then winding ever tighter
            var bend := smoothstep(0.42,1.0,t)
            heading += turns*bend/(N*0.31)
            var swing := 0.22*sin(5.0*t+start+i)
            var dir := Vector3.UP*cos(heading)+out*sin(heading)+out.cross(Vector3.UP)*swing
            p += dir.normalized()*lerpf(length_v*1.32,curl*4.2,bend)/N
        bud.sweep(path,radii,out.cross(Vector3.UP),0.72,bud._f(-1.6,1.6),0.16,9,0.11)
        bud.clot(path[-1],Basis.IDENTITY,Vector3.ONE*radii[-1]*1.5,0.3)
    bud.clot(Vector3.UP*r*0.12,Basis.IDENTITY,Vector3(0.72,0.5,0.68)*r,0.35)

func _make_bed(seed_v: int,share: Dictionary,palette: int) -> void:
    var tilt := _f(-0.32,0.32)
    var pitch := _f(0.17,0.39)
    var frame := Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,_f(-0.17,0.18))
    # A thin leaf, a hollow wire nest and a solid cluster cast very
    # different footprints. Keep similar margins around each of them.
    var span := Vector2(1.26,0.90)
    if share.kind=="compact":
        span = Vector2(0.656,0.449)
    elif share.kind=="medium":
        span = Vector2(0.935,0.64)
    if habit==Habit.OCTAHEDRA:
        span += Vector2(0.111,0.083)
    var size := Vector3(span.x*_f(0.96,1.10),_f(0.41,0.68),span.y*_f(0.9,1.12))
    if share.kind=="compact":
        size.y *= 0.79
    if habit==Habit.REEF:
        tilt = hand*_f(0.52,1.05)
        frame = Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,_f(1.02,1.39))
        size = Vector3(0.49+span.x*0.76,_f(0.39,0.62),span.y*0.89)
    bed = Lode.new(seed_v,frame,size,palette,habit==Habit.REEF)

# Group nearby metal triangles as growth polygons. The shared module
# embeds each quartz point in the actual curved or stepped surface.
func _faces(sites: Sites, focus: Vector3) -> Array[Facets]:
    var faces: Array[Facets] = []
    var seed_pin := sites._pin(focus+Vector3(hand*0.22,0.19,0),sites.ore)
    if seed_pin.is_empty(): return faces
    var center: Vector3 = seed_pin[0]
    smith.coat_center = center
    var radius: float = SHARED.druzy.radius
    var v := smith.positions
    var patch := Facets.new(center,Basis.IDENTITY,0.5)
    for i in range(0,v.size(),3):
        var mid := (v[i]+v[i+1]+v[i+2])/3.0
        if mid.distance_squared_to(center)>radius*radius: continue
        var n := (v[i+2]-v[i]).cross(v[i+1]-v[i])
        if n.length_squared()<0.000000018: continue
        n = n.normalized()
        if n.y<SHARED.druzy.slope or n.dot(Sites.VIEW)<SHARED.druzy.front: continue
        if patch.intact==0: faces.append(patch)
        patch.add(PackedVector3Array([(v[i]-center)*2,(v[i+1]-center)*2,(v[i+2]-center)*2]),n)
        if patch.intact==12:
            patch = Facets.new(center,Basis.IDENTITY,0.5)
    return faces

func _deposit(seed_v: int,key: String,root: Node3D,sites: Sites,grown: Dictionary,
        focus: Vector3,pit: Vector3) -> PackedVector3Array:
    var grains := Batch.new()
    var pin := []
    if key=="limonite":
        # The folded fault exits the front wall towards the base of the lode.
        pin = sites._pin(bed.frame*Vector3(-hand*bed.width*0.39,-bed.height*0.33,bed.depth*0.72),bed.skin)
        if not pin.is_empty():
            genes[key] = "Limonite stains"
            grown[key] = [pin]
        return grains.positions
    var windows := {}
    for label in grown: windows[label] = grown[label][0][0]
    # Keep deposits off the exposed steps just as before. This is a
    # clearance window only, never a gene or a player-facing callout.
    if pit.is_finite():
        var opening := sites._pin(pit,sites.ore)
        if not opening.is_empty(): windows["terraces"]=opening[0]
    var front := func(p: Vector3) -> bool: return not sites._blocked(p,Sites.VIEW)
    var occupied := func(p: Vector3,r: float) -> bool:
        for anchor: Vector3 in windows.values():
            if (anchor-p).cross(Sites.VIEW).length()<r+0.07: return true
        return false
    if key=="druzy":
        var coat := Druzy.new(seed_v,grains,_faces(sites,focus),windows,SHARED.druzy,occupied,front)
        if coat.coverage>=18: pin = coat.pin
    else:
        var ore := Silver.new(seed_v,grains,SHARED.silver,bed.rock,bed.frame,bed.height,
                bed.fault*SHARED.silver.strike,bed.phase,occupied,front)
        pin = ore.pin
    if pin.is_empty(): return PackedVector3Array()
    sites.include(key,grains)
    var mark := sites._pin(pin[0],sites.associate)
    if mark.is_empty(): return PackedVector3Array()
    genes[key] = "Druzy coat" if key=="druzy" else "Silver"
    grown[key] = [mark]
    var cores := PackedVector4Array([Vector4(focus.x,focus.y,focus.z,0.36)])
    var mat := Grains.material(cores,Vector3(1.0,0.57,0.19),SHARED.druzy,SHARED.silver)
    bed.bind_stone(mat)
    Grains.finish(root,grains,mat)
    return grains.positions

func _scatter() -> void:
    var count := rng.randi_range(15,26)
    for i in count:
        var x := _f(-0.64,0.64)
        var z := bed.fault*x+_f(-0.24,0.24)
        var r := _f(0.027,0.133)
        var basis := bed.frame*Basis.from_euler(Vector3(_f(-0.82,0.86),_f(0.0,TAU),_f(-0.71,0.72)))
        for j in rng.randi_range(2,5):
            var p := bed.point(x+_f(-r,r),z+_f(-r,r))
            var size := Vector3(_f(0.62,1.34),_f(0.7,1.74),_f(0.47,0.89))*r
            if rng.randf()<0.63:
                smith.clot(p,basis,size*_f(0.68,0.97),_f(0.35,0.89),0.92)
            else:
                smith.bud(p,basis,size,_f(0.27,0.89),0,0.91)
            r *= 0.76
    _rootlets()

# Short slips of free gold track the quartz fracture away from a real
# root. They alternate between low, worn flakes and buried pinches.
func _rootlets() -> void:
    var contacts := PackedVector2Array()
    for i in range(0,smith.positions.size(),91):
        var v := bed.frame.transposed()*smith.positions[i]
        if absf(v.y-bed._h(v.x,v.z))<0.042:
            contacts.append(Vector2(v.x,v.z))
    if contacts.is_empty(): return
    var amount := rng.randi_range(2,5)
    for k in amount:
        var start := contacts[rng.randi_range(0,contacts.size()-1)]
        var dir := Vector2(1.0,bed.fault).rotated(_f(-0.49,0.49)).normalized()
        if k%2==0: dir = -dir
        var distance := _f(0.39,0.76)*minf(1.0,bed.width)
        var r := _f(0.031,0.061)
        var s := _f(0.0,TAU)
        var path := PackedVector3Array()
        var radii := PackedFloat32Array()
        var axes := bed.frame.rotated(bed.frame.y,-dir.angle())
        var last := Vector3.ZERO
        for i in 18:
            var t := i/17.0
            var bend := t*(0.092*sin(7.5*t+s)+0.048*sin(16.0*t))
            var p := start+dir*distance*t+dir.orthogonal()*(bend+_f(-0.017,0.017))
            var point := bed.point(p.x,p.y)
            if i>0 and point.distance_to(last)>0.135: break
            if i>0 and point.distance_to(last)<0.009: continue
            last = point
            var a := r*(1.0-0.8*t)*_f(0.67,1.31)
            var across := sin(13.71*t+s)
            path.append(point if i==0 else point-bed.frame.y*(0.24+0.67*across)*a)
            radii.append(a*0.71)
            if across<0.24 or i==0:
                var size := Vector3(_f(1.02,1.82),_f(0.44,0.96),_f(0.58,1.31))*a
                var basis := axes.rotated(axes.x,_f(-0.79,0.71))
                if i%3==0:
                    smith.bud(point,basis,size,0.57,0,0.91)
                else:
                    smith.clot(point,basis,size,0.71,0.97)
        if path.size()>=2:
            smith.sweep(path,radii,bed.frame.y,0.58,_f(-0.47,0.48),0.7,8,0.19)
