## Aragonite. Only the textures and shader program are shared between specimens.
## All growth, optical frames and contact points belong to this worker.
extends RefCounted

const TITLE := "Aragonite"
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const MARCASITE_ENABLED := false
const WONDERS := 0.015
const ROCKY := ["towers","fan","flower","crest","breath"]
const NAMED := {
    flower=["ar_flower","Iron flower"], crest=[Atypical.KEY,Atypical.LABEL],
    cradle=["ar_cradle","Sun cradle"], well=["ar_well","Bottomless"],
    breath=["ar_breath","Stone breath"], molt=["ar_molt","Pearl molt"],
    floater=["floater","Floater"],
}
const Well := preload("res://scripts/astra/aragonite_well.gd")
const Breath := preload("res://scripts/astra/aragonite_breath.gd")
const Molt := preload("res://scripts/astra/aragonite_molt.gd")
const Marcasite := preload("res://scripts/astra/aragonite_marcasite.gd")
const Cradle := preload("res://scripts/astra/aragonite_cradle.gd")
const Branches := preload("res://scripts/astra/aragonite_branches.gd")
const Sprays := preload("res://scripts/astra/aragonite_sprays.gd")
const Bed := preload("res://scripts/astra/aragonite_bed.gd")
const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const SILK := preload("res://assets/astra/aragonite_silk.png")
const CLOUD := preload("res://assets/astra/aragonite_cloud.png")
static var glass_program: Shader = load("res://shaders/astra/aragonite.gdshader")
const HONEY := 0
const SEA := 1
const FROST := 2
const LILAC := 3
const ROSE := 4
const IDS := ["ar_honey","ar_sea","ar_frost","ar_lilac","ar_rose"]
const COLOURS := ["Honeycomb","Sea silk","Hoarfrost","Lilac smoke","Wild peach"]
const DYE := [Vector3(0.15,1.23,3.12), Vector3(2.94,0.48,0.55), Vector3(0.82,0.42,0.22),
    Vector3(0.89,1.81,0.28), Vector3(0.18,1.48,1.94)]
const PEARL := [Vector3(1.0,0.94,0.83),Vector3(0.83,1.0,0.97),Vector3(0.98,0.98,1.0),
    Vector3(1.0,0.91,1.0),Vector3(1.0,0.91,0.86)]
const HEART := [Vector3(0.98,0.50,0.17),Vector3(0.15,0.72,0.79),Vector3(0.59,0.78,0.95),
    Vector3(0.53,0.35,0.73),Vector3(1.0,0.43,0.23)]
const GLOW := [Color("bd7648"),Color("36a2ac"),Color("7196bd"),Color("9773bd"),Color("b4756b")]

var stone: Node3D
var rng := RandomNumberGenerator.new()
var growth: Prism
var carpet: Batch
var guest_faces := PackedVector3Array()
var bed: Bed
var branches: Branches
var well: Well
var breath: Breath
var molt: Molt
var form: String
var tone: int
var badges := {}
var pins := {}
var hand := 1.0
var zoned := false
var share: Dictionary
var horizon := false

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new()._grow(seed_v,opts)

static func genes(seed_v: int) -> Dictionary:
    return roll(seed_v).genes

static func rock_share(seed_v: int) -> Dictionary:
    return roll(seed_v).rock

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _mark(id: String,where: Vector3,n: Vector3) -> void:
    if not badges.has(id): return
    pins[id]=[[where,n.normalized()]]

# Resolve each chosen growth point to an actual exposed face in the
# initial viewing direction. Narrow tips can end on either side of a seam.
func _seat_pins(guest: bool) -> TriangleMesh:
    if pins.is_empty() and not guest and not badges.has("druzy"): return null
    var surface := TriangleMesh.new()
    var facets := growth.glass.positions
    if branches:
        facets=facets.duplicate()
        facets.append_array(branches.body.positions)
    if well:
        facets=facets.duplicate()
        facets.append_array(well.core.positions)
    # Pins must survive all phases. Target the permanent lead crystal
    # and nacre, and the two fixed welds of the breathing twin.
    if molt:
        facets=molt.leading.duplicate()
        facets.append_array(molt.shell.positions.slice(0,molt.skin_vertices))
    surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*Bed.SCALE)*facets)
    var eye := Vector3(-0.06,0.12,1.0).normalized()
    for id: String in pins:
        if id=="ar_cradle": continue
        var pin: Array = pins[id][0]
        var target: Vector3 = pin[0]
        for j in 25:
            var offset := Vector2.from_angle(2.4*j)*0.0005*j*j
            var p := target+Vector3(offset.x,offset.y,0)
            var hit := surface.intersect_segment((p+eye*5.0)*Bed.SCALE,(p-eye*5.0)*Bed.SCALE)
            if hit.is_empty(): continue
            # A growth axis often lands on the very vertex shared by all
            # three terraces. Nudge the contact inside the chosen triangle.
            var i: int = hit.face_index*3
            var middle := (facets[i]+facets[i+1]+facets[i+2])/3.0
            var meet: Vector3 = hit.position/Bed.SCALE
            pin[0]=meet.lerp(middle,0.017)
            pin[1]=hit.normal
            break
    if breath and guest:
        facets=facets.duplicate()
        facets.append_array(breath.silk.positions)
        facets.append_array(breath.spurs.glass.positions)
        surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*Bed.SCALE)*facets)
    return surface

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/aragonite_molt.gdshader") if molt else glass_program
    mat.set_shader_parameter("striae",SILK)
    mat.set_shader_parameter("cloud",CLOUD)
    mat.set_shader_parameter("phase",rng.randf())
    mat.set_shader_parameter("zoned",zoned)
    mat.set_shader_parameter("horizon",horizon)
    mat.set_shader_parameter("phantom",badges.has("phantom"))
    mat.set_shader_parameter("dye",DYE[tone]*_r(0.87,1.29))
    mat.set_shader_parameter("pearl",PEARL[tone])
    mat.set_shader_parameter("core_tint",HEART[tone])
    return mat

# Reserve disjoint pieces of the original layout roll. A wonder always
# replaces an ordinary habit. Palette and growth have independent streams.
static func _rare(x: float, start: float) -> bool:
    return x>=start and x<start+WONDERS

static func roll(sd: int, layout: RandomNumberGenerator = null) -> Dictionary:
    if layout==null: layout=RandomNumberGenerator.new()
    layout.seed=sd ^ 0x6732b70
    var shade := layout.randi_range(0,4)
    var sense := -1.0 if layout.randf()<0.5 else 1.0
    var lot := RandomNumberGenerator.new()
    lot.seed = sd ^ 0x370c5f8
    var stain := lot.randf()<0.19
    var x := lot.randf()
    # Colourless 35%, each of the four colours 16.25%.
    if lot.randf()>=0.8125: shade=FROST
    var choice := "star" if x<0.22 else ("towers" if x<0.43 else "fan")
    var morning := _rare(x,0.335)
    var living := _rare(x,0.490)
    if _rare(x,0.054): choice="well"
    elif _rare(x,0.398): choice="breath"
    elif _rare(x,0.787): choice="molt"
    elif _rare(x,0.970): choice="cradle"
    elif living: choice="towers"
    elif Atypical.choose(x,0.805,0.065,[1],0)==1: choice="crest"
    elif x>=0.70 and x<0.782: choice="flower"
    elif not morning:
        if Floater.occurs(sd,0.082): choice="floater"
        elif x>=0.64: choice=["star","fan","towers"][lot.randi_range(0,2)]
    var rock := {kind="none",open=0.0}
    if choice in ROCKY:
        rock=RockShare.roll(sd ^ 0x4a2d107,Vector3(0.12,0.28,0.44))
    var g := {}
    if NAMED.has(choice): g[NAMED[choice][0]]=NAMED[choice][1]
    if shade!=FROST: g[IDS[shade]]=COLOURS[shade]
    # A common gene, about 5% of all finds: the old slice and a stream of its own.
    var young := RandomNumberGenerator.new()
    young.seed = sd ^ 0x59d1a37
    if choice=="towers" and not morning and (living or young.randf()<0.155): g.sprout="Living druse"
    if morning: g.hidden_horizon="Hidden horizon"
    elif living: pass
    elif stain and choice in ["star","towers","fan","floater"]: g.zoned="Zoned"
    elif choice in ["towers","floater"] and lot.randf()<0.34: g.phantom="Phantom"
    if not morning and choice in ["towers","star","floater","fan"]:
        if lot.randf()<0.17: g.irid="Rainbow film"
        if choice!="fan" and lot.randf()<0.16: g.druzy="Druzy"
    if MARCASITE_ENABLED and choice in ROCKY and lot.randf()<0.27:
        g.ar_marcasite="Marcasite"
    return {form=choice,tone=shade,hand=sense,rock=rock,genes=g}

func _grow(sd: int, opts: Dictionary) -> Node3D:
    var integ := clampi(int(opts.get("integ",100)),0,100)
    growth=Prism.new(sd,integ)
    var draw := roll(sd,rng)
    badges=draw.genes
    share=draw.rock
    zoned=badges.has("zoned")
    horizon=badges.has("hidden_horizon")
    growth.collect_faces=badges.has("druzy")
    if badges.has("phantom"): growth.milk=minf(growth.milk,0.19)
    form=draw.form
    stone=Cradle.new() if form=="cradle" else Node3D.new()
    stone.name=TITLE
    stone.set_meta("aragonite_seed",sd)
    stone.set_meta("integ",integ)
    tone=draw.tone
    hand=draw.hand
    match form:
        "star": _rosette()
        "floater": _floater()
        "towers": _towers(sd)
        "fan": _fan(sd)
        "flower": _flower(sd)
        "crest": _crest(sd)
        "cradle": _cradle(sd)
        "well":
            well=Well.new(sd,growth,hand)
            _mark("ar_well",well.window,well.axis)
            _mark(IDS[tone],well.hue,Vector3.BACK)
        "breath":
            _foundation(sd,Vector3(_r(1.05,1.36),_r(0.48,0.68),_r(1.01,1.23)))
            breath=Breath.new(sd,growth,bed,hand)
            _mark("ar_breath",breath.fork,Vector3.BACK)
            _mark(IDS[tone],breath.peak,breath.axis)
            for i in rng.randi_range(10,18):
                _sugar(_r(-0.74,0.77),_r(0.14,0.61),_r(0.061,0.20),rng.randi_range(4,11))
        "molt":
            molt=Molt.new(sd,growth,hand)
            _mark("ar_molt",molt.pearl,Vector3.BACK)
            _mark(IDS[tone],molt.tip,molt.axis)
    var mat := _material()
    if badges.has("irid"): _rainbow(sd,mat)
    var guest := badges.has("ar_marcasite")
    var surface := _seat_pins(guest)
    if badges.has("druzy"): _druzy(sd,surface)
    if guest:
        var blades := Marcasite.new(sd,bed,surface)
        blades.finish(stone,SILK)
        guest_faces=blades.blades.positions
        _mark("ar_marcasite",blades.anchor,blades.normal)
    if bed:
        bed.bind(mat)
        bed.finish(stone)
    if branches: branches.finish(stone,mat)
    if well: well.finish(stone,mat,growth)
    if breath: breath.finish(stone,mat)
    if molt: molt.finish(stone,mat)
    growth.finish(stone,mat)
    _weigh()
    if bed: _habitat(sd,mat)
    else: Floater.publish(stone)
    stone.set_meta("rock_share",share)
    stone.set_meta("palette",IDS[tone])
    stone.set_meta("astra_palette",COLOURS[tone])
    stone.set_meta("astra_genes",badges)
    stone.set_meta("grown",pins)
    stone.set_meta("glow",GLOW[tone])
    stone.set_meta("face",true)
    stone.set_meta("sway",0.58)
    stone.set_meta("composition",form)
    return stone

func _habitat(sd: int,mat: ShaderMaterial) -> void:
    var solids := []
    if branches: solids.append(branches.body.positions)
    if breath:
        solids.append(breath.silk.positions)
        solids.append(breath.spurs.glass.positions)
    if carpet: solids.append(carpet.positions)
    if not guest_faces.is_empty(): solids.append(guest_faces)
    bed.publish(stone,growth.glass.positions,growth.ends,solids,breath!=null)
    if badges.has("sprout"):
        var hue := Color(HEART[tone].x,HEART[tone].y,HEART[tone].z)
        var pin := Sprout.grow(stone,sd,_bud.bind(mat),stone.get_meta("mass").span*0.041,hue)
        _mark("sprout",pin[0],pin[1])
        bed.protect_buds(stone)

func _bud(root: Node3D,stream: RandomNumberGenerator,r: float,h: float,base: ShaderMaterial) -> MeshInstance3D:
    var young := Prism.new(stream.randi())
    young.milk*=0.33
    young.grow(Vector3.ZERO,Vector3.UP,h,r,0.0,Prism.TWIN,0.1,0.83)
    for i in 3:
        var side := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.0)
        var axis := (Vector3.UP+side*0.16).normalized()
        young.grow(side*0.55*r,axis,h*stream.randf_range(0.47,0.81),0.29*r,0.0,Prism.SPAR)
    var mat := base.duplicate() as ShaderMaterial
    mat.set_shader_parameter("bed_dims",Vector3.ZERO)
    mat.set_shader_parameter("irid_area",0.0)
    mat.set_shader_parameter("phase",stream.randf())
    young.bind(mat)
    young.glass.finish(root,"YoungTwin",mat,"sprout")
    var node := root.get_child(-1) as MeshInstance3D
    node.material_override=mat
    node.set_meta("sprout_faces",young.glass.positions)
    return node

# UV2 belongs to the optical envelope. Pack the distance to the edge of
# the shared face mask in the unused alpha of ordinary prism batches.
func _rainbow(sd: int,mat: ShaderMaterial) -> void:
    var glass := growth.glass
    var envelope := glass.film
    var film := Rainbow.new()
    film.coat(sd,glass,1.0,0.052)
    if film.area<1.0:
        for i in glass.film.size():
            var uv := glass.film[i]
            var c := glass.tints[i]
            c.a=0.5+0.45*(uv.y-uv.x) if uv.y>0.0 else 0.0
            glass.tints[i]=c
        glass.film=envelope
    mat.set_shader_parameter("irid_area",film.area)
    stone.set_meta("irid_area",film.area)
    _mark("irid",film.pin[0],film.pin[1])

func _druzy(sd: int,surface: TriangleMesh) -> void:
    carpet=Batch.new()
    var windows := {}
    for key in pins: windows[key]=pins[key][0][0]
    var blocked := func(p: Vector3,r: float) -> bool:
        if not bed: return false
        var q := (p-Vector3.UP*r)*Bed.SCALE
        return not bed.terrain.intersect_segment(q,q+Vector3.UP*Bed.SCALE*2.0).is_empty()
    var front := func(p: Vector3) -> bool:
        var eye := p+Vector3(-0.06,0.12,1.0)*5.0
        return surface.intersect_segment(p*Bed.SCALE,eye*Bed.SCALE).is_empty()
    var style := {scale=1.58,density=0.18,slope=-0.42,front=0.12}
    var place := Druzy.new(sd,carpet,growth.facets,windows,style,blocked,front)
    var look := {tint=PEARL[tone]*1.3,bounce=0.62}
    var mat := Grains.material(growth.centres,HEART[tone],look,{shine=0.0,bounce=0.0})
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    mat.set_shader_parameter("stone",Bed.SLAB)
    mat.set_shader_parameter("relief",Bed.GRAIN)
    Grains.finish(stone,carpet,mat)
    _mark("druzy",place.pin[0],place.pin[1])

# Volumes of closed shells in their authored coordinates. Optical
# coatings and later guests have no influence on the base mass.
func _weigh() -> void:
    var rock := bed.mesh.volume() if bed else 0.0
    var mineral := growth.glass.volume()
    if well: mineral+=well.core.volume()
    if breath: mineral+=breath.silk.volume()+breath.spurs.glass.volume()
    if branches: mineral+=branches.body.volume()
    if molt: mineral+=molt.shell.volume()
    if stone is Cradle: mineral+=stone.sun_volume
    var bounds := AABB()
    for part in stone.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.transform*part.get_aabb()
            bounds=bounds.merge(box) if bounds.has_volume() else box
    # Match the game bridge. Units is mineral volume before weighting.
    # The host uses the same game coefficient as quartz and calcite.
    stone.set_meta("mass",{rock=rock*1.47,min=mineral*2.94,
            span=bounds.get_longest_axis_size(),units=mineral})

func _floater() -> void:
    var length_v := _r(2.18,2.77)
    var radius := length_v*_r(0.17,0.239)
    Floater.grow(rng,_free_twin,length_v,radius,rng.randi_range(1,5))

func _free_twin(foot: Vector3,axis: Vector3,h: float,r: float,spin: float,both: bool) -> void:
    var lead := growth.centres.is_empty()
    growth.grow(foot,axis,h,r,spin,Prism.TWIN if lead or r>0.14 else Prism.SPAR,
            0.0,1.0,both)
    if not lead: return
    foot=growth.glass.origin
    _mark("floater",foot+axis*growth.reach*0.94,axis)
    _mark(IDS[tone],foot+axis*growth.reach*0.18,-axis)
    _mark("phantom",foot+axis*growth.reach*0.70,Vector3.BACK)
    if zoned: _mark("zoned",foot+axis*growth.reach*growth.oxide_level(),Vector3.BACK)

# A nucleus split into a ring of long penetration twins and two offset
# flights of stockier prisms. The three do not share a plane or a centre.
func _rosette() -> void:
    var main := rng.randi_range(6,12)
    var roll := _r(0.0,TAU)
    var spin := _r(-0.49,0.49)
    var inclination := _r(-0.26,0.15)
    var plane := Basis(Vector3(0,1,0),spin)*Basis(Vector3(1,0,0),inclination)
    var long := _r(1.05,1.46)
    var broad := _r(0.165,0.265)
    var drift := _r(0.0,0.18)
    var slope := _r(0.0,TAU)
    var tallest := 0.0
    var seeds := []
    for layer in 3:
        var count := main if layer==0 else rng.randi_range(3,7)
        var phase := roll+layer*2.39
        for i in count:
            var a := phase+TAU*(i+_r(-0.25,0.25))/count
            var z := _r(-0.32,0.33) if layer==0 else _r(0.55,1.39)*(1.0 if layer==1 else -1.0)
            var axis := (plane*Vector3(cos(a),sin(a),z)).normalized()
            var reach := _r(0.77,1.18)*(long if layer==0 else 0.96)*(1.0+drift*cos(a-slope))
            var radius := minf(0.44*reach,broad*_r(0.54,1.31))
            var foot := plane*Vector3(_r(-0.11,0.11),_r(-0.09,0.09),_r(-0.084,0.08))
            var twist := _r(0.0,TAU)
            seeds.append([foot,axis,reach,radius,twist])
            growth.grow(foot,axis,reach,radius,twist,Prism.TWIN if radius>0.127 else Prism.SPAR)
            var score := reach*(1.0+axis.z*0.52+axis.y*0.17)
            if zoned and layer==0 and score>tallest:
                tallest=score
                _mark("zoned",foot+axis*growth.reach*growth.oxide_level(),Vector3.BACK)
            if layer==1 and i==1: _mark(IDS[tone],foot+axis*growth.reach*0.82,axis)
    for recipe in seeds:
        var axis: Vector3 = recipe[1]
        var spin_v: float = recipe[4]
        var r: float = recipe[3]
        var frame := Prism.basis(axis,spin_v)
        var side := _r(0.0,TAU)
        for i in rng.randi_range(1,6):
            var a := side+2.35*i
            var radial := frame.x*cos(a)+frame.z*sin(a)
            var foot: Vector3 = recipe[0]+radial*r*_r(0.50,0.76)+axis*_r(0.04,0.19)
            var dir := (axis+radial*_r(0.02,0.42)).normalized()
            var reach: float = recipe[2]*_r(0.39,0.91)
            var sapling := minf(reach*0.33,r*_r(0.14,0.58))
            growth.grow(foot,dir,reach,sapling,spin_v+_r(-0.14,0.15),Prism.SPAR,0.55)
        # Second-generation laths along the edges of a mother crystal.
        if rng.randf()<0.74:
            var delta := rng.randi_range(0,5)*PI/3.0
            var width := _r(0.12,0.31)
            var from: float = recipe[2]*_r(0.19,0.52)
            var portion := _r(0.51,0.92)
            for i in rng.randi_range(3,9):
                var a := delta+_r(-0.61,0.61)
                var radial := frame.x*cos(a)+frame.z*sin(a)
                var foot: Vector3 = recipe[0]+radial*r*_r(0.67,0.81)+axis*from
                var dir := (axis+radial*_r(0.073,0.26)).normalized()
                var reach: float = (recipe[2]-from)*portion*_r(0.71,1.18)
                var w := minf(0.29*reach,r*width*_r(0.45,1.23))
                growth.grow(foot,dir,reach,w,spin_v+_r(-0.08,0.07),Prism.SPAR,0.83)

func _foundation(sd: int,dim: Vector3) -> void:
    var frame := Basis(Vector3.BACK,_r(-0.25,0.22))*Basis(Vector3.RIGHT,_r(0.06,0.26))
    match share.kind:
        "compact": dim*=Vector3(0.89,0.92,0.90)
        "medium": dim*=Vector3(1.05,1.0,1.09)
        "wide": dim*=Vector3(1.23,1.05,1.38)
    if badges.has("sprout"):
        dim.z=maxf(1.26,dim.z)
        dim.x=maxf(1.33,dim.x)
    bed=Bed.new(sd,frame,dim)

# Tiny later generations follow cracks between the major growth centres.
func _sugar(x: float,z: float,size: float,number: int) -> void:
    if badges.has("sprout"): z=minf(z*0.62,0.32)-0.07
    var mark := bed.seat(x,z,size*0.83)
    var up := bed.frame.y
    var start := mark-up*size*0.24
    var bias := bed.frame*Vector3(_r(-0.53,0.51),1,_r(-0.43,0.46)).normalized()
    for i in number:
        var a := i*2.399+_r(-0.41,0.41)
        var v := bed.frame*Vector3(cos(a),0,sin(a))
        var d := (bias+v*_r(0.18,1.79)).normalized()
        var reach := size*_r(0.51,1.26)
        growth.grow(start,bed.emerging(mark,d,reach),reach,reach*_r(0.068,0.258),a,Prism.SPAR,0.88)

func _towers(sd: int) -> void:
    _foundation(sd,Vector3(_r(1.02,1.29),_r(0.49,0.83),_r(0.66,0.93)))
    var h := _r(1.53,2.13)
    var width := _r(0.31,0.456)
    var lean := _r(0.06,0.34)
    var pose := _r(-0.48,0.42)
    if horizon:
        width=0.44+(width-0.31)*0.53
        pose=-PI/6+pose*0.13
        lean*=0.51
    var pillars := []
    # Each entry describes a place on the sloping rock and a line of growth.
    pillars.append([_r(-0.27,-0.01),_r(-0.21,0.04),-lean,_r(-0.19,0.11),h,width,pose])
    pillars.append([_r(0.32,0.51),_r(-0.34,0.08),_r(0.16,0.61),_r(-0.12,0.19),
            h*_r(0.55,0.89),width*_r(0.52,0.86),_r(-1.3,1.3)])
    pillars.append([_r(-0.65,-0.41),_r(-0.21,0.28),_r(-0.94,-0.45),_r(0.11,0.48),
            h*_r(0.26,0.62),width*_r(0.46,0.72),_r(-1.1,1.1)])
    for i in rng.randi_range(2,5):
        var a := 2.37*i+_r(0.47,1.14)
        var f := _r(0.26,0.59)
        var forward := sin(a)
        var size := _r(0.23,0.52)*(1.0-0.31*forward)
        pillars.append([f*cos(a),f*forward,_r(0.41,1.04)*cos(a),_r(0.21,0.92)*forward,
                h*size,width*_r(0.26,0.58),_r(-1.24,2.04)])
    for k in pillars.size():
        var row: Array = pillars[k]
        var axis := (bed.frame*Vector3(row[2]*hand,1,row[3])).normalized()
        var radius: float = row[5]
        var reach: float = row[4]
        if horizon and k==0: axis=Vector3(axis.x,1.0,clampf(axis.z,-0.09,0.06)).normalized()
        var shift := -0.19 if badges.has("sprout") else 0.0
        var site := bed.seat(row[0]*hand,row[1]+shift,radius*1.52)
        var buried := 0.63*radius+0.026
        var root := site-axis*buried
        var twist: float = row[6]
        growth.grow(root,axis,reach+buried,radius,twist,Prism.TWIN if k<=3 else Prism.SPAR)
        if k==0:
            _mark("phantom",root+axis*0.72*growth.reach,Vector3.BACK)
            if horizon: _mark("hidden_horizon",root+axis*0.67*growth.reach+Vector3.BACK*radius*0.83,Vector3.BACK)
            if zoned: _mark("zoned",root+axis*growth.reach*growth.oxide_level(),Vector3.BACK)
        if k==1:
            _mark(IDS[tone],root+axis*growth.reach*0.58+Vector3.BACK*radius,Vector3.BACK)
        _mantle(root,axis,reach+buried,radius,twist,k)
    var trail := _r(0.27,0.62)
    for i in rng.randi_range(7,14):
        var x := _r(-0.84,0.77)
        var z := trail+0.17*sin(x*5.2)+_r(-0.18,0.19)
        _sugar(x*hand,z,_r(0.083,0.215),rng.randi_range(5,18))
    var spur := _r(0.18,0.54)
    for i in rng.randi_range(17,31):
        var x := _r(-0.79,0.83)
        var z := spur+0.136*sin(x*5.2)+_r(-0.12,0.16)
        _sugar(x*hand,z,_r(0.023,0.091),rng.randi_range(2,7))

func _mantle(root: Vector3,axis: Vector3,h: float,r: float,twist: float,rank: int) -> void:
    var frame := Prism.basis(axis,twist)
    var first := _r(0.0,TAU)
    var count := rng.randi_range(7,15) if rank<=2 else rng.randi_range(3,8)
    for i in count:
        var a := first+i*2.38+_r(-0.14,0.16)
        var out := frame.x*cos(a)+frame.z*sin(a)
        var dir := (axis+out*_r(0.046,0.35)).normalized()
        var foot := root+out*_r(0.59,0.77)*r+axis*_r(0.02,0.19)*h
        var reach := h*_r(0.31,0.78)
        if out.z>0.42 and rank==0: reach*=0.57
        var radius := minf(0.28*reach,r*_r(0.146,0.42))
        growth.grow(foot,dir,reach,radius,twist+_r(-0.22,0.17),Prism.SPAR,0.42)
        for j in rng.randi_range(1,4):
            var skirt := out.rotated(axis,_r(-0.32,0.32))
            var stem := foot+skirt*radius*0.73
            var point := (dir+skirt*_r(0.05,0.18)).normalized()
            var size := reach*_r(0.36,0.87)
            growth.grow(stem,point,size,radius*_r(0.28,0.57),twist,Prism.SPAR,0.64)

func _fan(sd: int) -> void:
    _foundation(sd,Vector3(_r(0.93,1.22),_r(0.53,0.85),_r(0.62,0.87)))
    var sprays := Sprays.new(sd,growth,bed,hand)
    sprays.fan()
    _mark(IDS[tone],sprays.heart,sprays.arc)
    if zoned: _mark("zoned",sprays.oxide,Vector3.BACK)
    for i in rng.randi_range(12,21):
        _sugar(_r(-0.69,0.67),_r(0.24,0.63),_r(0.037,0.16),rng.randi_range(3,9))

func _flower(sd: int) -> void:
    _foundation(sd,Vector3(_r(0.85,1.16),_r(0.54,0.78),_r(0.61,0.85)))
    branches=Branches.new(sd,growth,bed,hand)
    branches.flower()
    _mark("ar_flower",branches.tip,branches.direction)
    _mark(IDS[tone],branches.heart,Vector3.BACK)
    for i in rng.randi_range(17,29):
        var x := _r(-0.71,0.77)
        var z := _r(-0.41,0.51)+0.17*sin(x*5.2)
        _sugar(x*hand,z,_r(0.048,0.24),rng.randi_range(4,12))

func _crest(sd: int) -> void:
    _foundation(sd,Vector3(_r(1.02,1.22),_r(0.42,0.64),_r(0.65,0.84)))
    branches=Branches.new(sd,growth,bed,hand)
    branches.crest()
    _mark(Atypical.KEY,branches.tip,branches.direction)
    _mark(IDS[tone],branches.heart,Vector3.BACK)
    for i in rng.randi_range(14,24):
        _sugar(_r(-0.83,0.83),_r(-0.31,0.64),_r(0.068,0.23),rng.randi_range(4,10))

func _cradle(sd: int) -> void:
    var orbit := stone as Cradle
    orbit.corona(sd,growth,hand)
    var mat := _material()
    var accent := SEA if tone in [ROSE,HONEY] else HONEY
    mat.set_shader_parameter("dye",DYE[accent]*1.17)
    mat.set_shader_parameter("pearl",PEARL[accent])
    mat.set_shader_parameter("core_tint",HEART[accent])
    orbit.satellite(sd,mat)
    _mark("ar_cradle",orbit.point,orbit.facet)
    orbit.sun_pin=pins["ar_cradle"][0]
    _mark(IDS[tone],orbit.hue,Vector3.BACK)
