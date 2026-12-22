## Pyrite. The growth plan lives in bed coordinates. A separate roll
## expands the rock without rescaling or moving the primary crystals.
extends RefCounted

const TITLE := "Pyrite"
const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
const Bed := preload("res://scripts/astra/pyrite_bed.gd")
const Growth := preload("res://scripts/astra/pyrite_growth.gd")
const Barite := preload("res://scripts/astra/pyrite_barite.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")

const LifeSurvey := preload("res://scripts/astra/life_survey.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Sites := preload("res://scripts/astra/amethyst_sites.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")

# Only exterior deposits can be seen on an opaque conductor.
const SHARED := {
    "enhydro":{"reserved":true}, "anomaly":{"reserved":true}, "chlorite":{"reserved":true},
    "druzy":{"chance":0.115, "scale":1.07, "density":-0.09, "slope":0.04, "front":0.04,
        "tint":Vector3(0.82,0.93,1.0), "bounce":0.33},
    "limonite":{"chance":0.13, "tint":Vector3(1.05,0.84,0.62), "density":0.87, "height":0.82},
    "silver":{"chance":0.11, "scale":0.91, "clusters":3, "shine":0.86, "bounce":0.32}
}
const INCLUDE_BARITE := false

enum Form { CLUSTER, HOPPER, ELBA, RIDGE, SUN, SPIRE }
const LOOKS := ["cluster","hopper","pyritohedron","ridge","sun","spire"]

var rng := RandomNumberGenerator.new()
var traits: Dictionary
var form: Form
var frame: Basis
var size: Vector3
var hand: float
var age: float
var crystals: Array[Crystal] = []
var metal := Batch.new()
var bed: Bed
var genes := {}
var grown := {}
var solar := Vector4.ZERO
var spray := Vector4.ZERO
var grains := Batch.new()
var sites: Sites

static func rock_share(seed_v: int) -> Dictionary:
    # Mean exposed bed under the six primary silhouettes. Independent
    # of the composition and the subsequent growth of small satellites.
    if seed_v!=1 and Floater.occurs(seed_v,0.08): return {kind="none",open=0.0}
    return RockShare.roll(seed_v ^ 0x6da210d,Vector3(0.21,0.42,0.61))

static func roll(seed_v: int) -> Dictionary:
    var stream := RandomNumberGenerator.new()
    stream.seed = seed_v ^ 0x4bec10d
    var style := stream.randf()
    var type := Form.CLUSTER
    if style>=0.89:
        type = Form.SUN
    elif style>=0.74:
        type = Form.RIDGE
    elif style>=0.57:
        type = Form.ELBA
    elif style>=0.41:
        type = Form.HOPPER
    elif style>=0.31:
        type = Form.SPIRE
    var film := stream.randf()<0.18
    var age_roll := stream.randf()
    var wear := stream.randf_range(0.21,0.63)
    if age_roll<0.046:
        wear = stream.randf_range(0.015,0.09)
    elif age_roll>0.81:
        wear = stream.randf_range(0.7,0.97)
    var ornament := RandomNumberGenerator.new()
    ornament.seed = seed_v ^ 0x4bec105
    var flowers := type!=Form.SUN and ornament.randf()<0.24
    var hollow := Atypical.choose(style,0.41,0.072,[1],0)==1
    return {form=type, hollow=hollow, peacock=film, age=wear, gold=stream.randf(), barite=INCLUDE_BARITE and flowers,
        rise=ornament.randf(), tilt=ornament.randf_range(-1.0,1.0)}

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new()._make(seed_v,opts)

# Use the ordinary intergrown cubes, with their real etching and cuts.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    var group := new()
    group.traits=roll(seed_v)
    group.age=group.traits.age
    group.rng.seed=seed_v ^ 0x315e61b
    group.hand=-1.0 if group.rng.randf()<0.5 else 1.0
    group.frame=Basis.IDENTITY
    group._cluster()
    for i in group.crystals.size():
        var gem := group.crystals[i]
        gem.center.y=minf(gem.center.y,gem.radius*0.65)
        gem.emit(group.metal,i)
    var mat := Crystal.metal(group.crystals,Vector3.UP,Vector3.ZERO,group.traits.gold,false)
    mat.set_shader_parameter("free_crystal",true)
    group.metal.finish(root,TITLE,mat,"pyrite")
    preload("res://scripts/astra/copper_piece.gd").fit(root,group.metal.positions,size)
    return root

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _make(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var integ := clampi(int(opts.get("integ",100)),0,100)
    traits = roll(seed_v)
    form = traits.form
    age = traits.age
    rng.seed = seed_v ^ 0x315e61b
    hand = -1.0 if rng.randf()<0.5 else 1.0
    var share := rock_share(seed_v)
    if share.kind=="none":
        return _free_crystal(seed_v,integ,share)
    if LifeSurvey.prefetch.is_valid(): LifeSurvey.prefetch.call(seed_v)
    _layout()
    if integ<88:
        _damage(integ)
    var margin := Vector3(1.17,1.0,1.24)
    if share.kind=="compact":
        margin = Vector3.ONE
    elif share.kind=="wide":
        margin = Vector3(1.40,1.06,1.54)
    bed = Bed.new(seed_v,frame,size*margin,form==Form.SUN)
    var root := Node3D.new()
    root.name = TITLE
    for i in crystals.size():
        crystals[i].emit(metal,i)
    var barite: Barite
    if traits.barite:
        barite = Barite.new(seed_v,bed,crystals)
        var p := barite.home
        spray = Vector4(p.x,p.y,p.z,barite.span*0.68)
    var growth := Growth.new(seed_v,metal,bed,age)
    var pin := _spot(crystals[2] if form==Form.SPIRE else crystals[0])
    if form==Form.SUN:
        var middle := Vector3(solar.x,solar.y,solar.z)
        pin = growth.sun(middle,solar.w,integ)
    else:
        growth.collar(crystals,spray)
        if form==Form.SPIRE:
            growth.terraces(crystals)
    pin = _visible(metal,pin)
    root.set_meta("composition","frame" if traits.hollow else LOOKS[form])
    if traits.hollow:
        _mark(Atypical.KEY,Atypical.LABEL,pin)
    elif form==Form.SUN:
        _mark("sun","Pyrite sun",pin)
    _finish_film(root,seed_v)
    sites = Sites.new(seed_v,bed.rock,bed.lip,PackedVector4Array(),metal,
            barite.mesh if barite else Batch.new())
    var common := _deposits(seed_v,root,pin)
    var rust: Dictionary = SHARED.limonite if "limonite" in common else {}
    bed.finish(root,crystals,solar,spray,rust)
    var mat := Crystal.metal(crystals,frame.y,bed.display_color,traits.gold,traits.peacock)
    if form==Form.SUN:
        var focus := frame*Vector3(solar.x,solar.y,solar.z)
        mat.set_shader_parameter("nucleus",Vector4(focus.x,focus.y,focus.z,solar.w))
    Inclusions.iron(mat,rust)
    if not rust.is_empty():
        mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
        mat.set_shader_parameter("phase",bed.phase)
    _surface(root,seed_v,mat,pin)
    metal.finish(root,"Pyrite",mat,"crystal")
    if barite:
        barite.finish(root)
        _mark("barite","Barite",_visible(barite.mesh,barite.pin))
    _mass(root)
    sites.publish(root,grains)
    _publish_rock(root,barite)
    _growth(root,seed_v,mat)
    root.set_meta("rock_share",share)
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",grown)
    Inclusions.settle(root,seed_v,"pyrite")
    root.set_meta("glow",Color("3b406b") if traits.peacock else [Color("644628"),Color("614725"),Color("485843")][bed.tone])
    return root

# A single closed crystal, with both ends exposed and no ground bounce.
func _free_crystal(seed_v: int, integ: int, share: Dictionary) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    frame = Basis.IDENTITY
    var habit := Crystal.Habit.CUBE if rng.randf()<0.57 else Crystal.Habit.ELBA
    Floater.grow(rng,func(foot: Vector3, axis: Vector3, length: float, radius: float,
            turn: float, _both: bool) -> void:
        var basis := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,turn)
        crystals.append(Crystal.new(foot+axis*length*0.5,basis,radius,habit,age,rng.randi())),
        1.6,0.8,0)
    var gem := crystals[0]
    if integ<88: gem.strike(integ,hand,1.0)
    gem.emit(metal,0)
    var pin := _spot(gem)
    _mark("floater","Floater",pin)
    var mat := Crystal.metal(crystals,Vector3.UP,Vector3.ZERO,traits.gold,traits.peacock)
    mat.set_shader_parameter("free_crystal",true)
    _finish_film(root,seed_v)
    _surface(root,seed_v,mat,pin)
    metal.finish(root,"Pyrite",mat,"crystal")
    _mass(root)
    LifeSurvey.publish(root,metal.positions,[])
    Floater.publish(root)
    root.set_meta("composition","free_cube" if habit==Crystal.Habit.CUBE else "free_pyritohedron")
    root.set_meta("rock_share",share)
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",grown)
    Inclusions.settle(root,seed_v,"pyrite")
    root.set_meta("glow",Color("3b406b") if traits.peacock else Color("644628"))
    return root

func _publish_rock(root: Node3D, barite: Barite) -> void:
    # Preserve the dense sampler. Extend the certified disks conservatively
    # to nearby points, always respecting the reserved companion cylinder.
    var measured: Array = root.get_meta("life_spots")
    var area: Array = root.get_meta("life_area")
    for j in area.size():
        if j<measured.size():
            area[j] = measured[j]
            continue
        var p: Vector3 = area[j][0]
        var room := 0.0
        for row: Array in measured:
            var delta: Vector3 = p-row[0]
            room = maxf(room,row[2]-Vector2(delta.x,delta.z).length())
        area[j].append(room)
    var rest := [bed.rock.positions,grains.positions]
    if barite: rest.append(barite.mesh.positions)
    LifeSurvey.publish(root,metal.positions,rest)
    if LifeSurvey.ground: root.set_meta("life_top",[sites.ground,Sites.SCALE])
    if not LifeSurvey.crowns: return
    var rim := PackedVector2Array()
    for v in bed.lip: rim.append(Vector2(v.x,v.z))
    var boxes := []
    for gem in crystals:
        var box := AABB()
        for face in gem.faces:
            for v in face: box = box.expand(v*gem.radius)
        boxes.append({bounds=box,inverse=Transform3D(gem.frame,gem.center).inverse()})
    root.set_meta("life_field",{rim=rim,boxes=boxes,keys_by_part={},flower_limit=157000})

func _bud(root: Node3D, stream: RandomNumberGenerator, radius: float, _length: float) -> MeshInstance3D:
    var mesh := Batch.new()
    var tilt := Basis.from_euler(Vector3(stream.randf_range(-0.15,0.15),0,stream.randf_range(-0.16,0.16)))
    var gem := Crystal.new(Vector3.UP*radius*1.52,tilt,radius,Crystal.Habit.CUBE,0.13,stream.randi())
    gem.emit(mesh,0)
    var mat := Crystal.metal([gem],Vector3.UP,bed.display_color,traits.gold,false)
    mesh.finish(root,"Bud",mat)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",mesh.positions)
    return body

func _rock_pin(xz: Vector2) -> Vector3:
    var top := Vector3(xz.x,5.0,xz.y)*Sites.SCALE
    var hit := sites.ground.intersect_segment(top,top-Vector3.UP*10.0*Sites.SCALE)
    return Vector3.INF if hit.is_empty() else hit.position/Sites.SCALE

func _growth(root: Node3D, sd: int, mat: ShaderMaterial) -> void:
    if sd==1 or genes.size()>=5: return
    var pick := RandomNumberGenerator.new()
    pick.seed = sd ^ 0x29da781
    var draw := pick.randf()
    if draw<0.052:
        var pin := Sprout.grow(root,sd,_bud,0.18,Color("ffad3d"))
        if not pin.is_empty(): _mark("sprout","Living druse",pin)
    elif draw<0.13:
        var pin := Coral.new().grow(root,sd,0.225,Color("c61b42"),3)
        if not pin.is_empty(): _mark("coral","Coral",pin)
    elif draw<0.21:
        var pins := Bubbles.place(root,sd,root.get_meta("mass").span)
        if not pins.is_empty():
            genes["bubbles"]="Bubbles"
            grown["bubbles"]=pins
    elif draw<0.37:
        var tufts := Tufts.new()
        var style := {forms=[Tufts.Form.FAN,Tufts.Form.NEEDLES],
            tones=[Tufts.Tone.RUST,Tufts.Tone.DARK],radius=root.get_meta("mass").span*0.08,count=3}
        var pin := tufts.grow(root,sd,style,_rock_pin,_tuft_shadow)
        if not pin.is_empty():
            bed.bind_shadows()
            tufts.finish(root)
            _mark(Tufts.KEY,Tufts.LABEL,pin)
    elif draw<0.49 and form!=Form.SUN:
        var coat := Batch.new()
        var crust := Growth.new(sd ^ 0x712e,coat,bed,age*0.45)
        var pin := crust.crust(root,crystals,_rock_pin,_front)
        if not pin.is_empty():
            bed.bind_shadows()
            if root.has_meta("life_geometry"): root.get_meta("life_geometry").append(coat.positions)
            coat.finish(root,"Crust",mat,"crust")
            _mark("crust","Crystal crust",_visible(coat,pin))

func _tuft_shadow(p: Vector3, r: float, factor: float) -> void:
    # Only the narrow foot of the fan touches the rock.
    bed.shade_root(p,r*0.34,factor)

# Preserve the original peacock draw. UV is already the striation chart,
# so use a separate face list for Rainbow. Our fans store the centre second.
func _finish_film(root: Node3D, sd: int) -> void:
    var film := Rainbow.new()
    root.set_meta("irid_area",0.0)
    if not traits.peacock: return
    var shell := Batch.new()
    var count := metal.positions.size() if form==Form.SUN else crystals[-1].end
    while count>0 and metal.optical[count*4-1]==9: count-=3
    shell.positions = metal.positions.slice(0,count)
    shell.normals = metal.normals
    shell.tints = metal.tints
    shell.coords.resize(count)
    for i in range(0,count,3):
        shell.coords[i] = Vector2(metal.optical[4*i+3],0)
        shell.positions[i] = metal.positions[i+1]
        shell.positions[i+1] = metal.positions[i]
    film.coat(sd,shell,1.0,0.045)
    if film.pin.is_empty(): return
    if not shell.film.is_empty():
        metal.film = shell.film
        metal.film.resize(metal.positions.size())
        for i in range(0,count,3):
            metal.film[i+1] = shell.film[i]
            metal.film[i] = shell.film[i+2]
    root.set_meta("irid_area",film.area)
    _mark("irid",film.label(),_visible(metal,film.pin))

func _surface(root: Node3D, sd: int, mat: ShaderMaterial, pin: Array) -> void:
    mat.set_shader_parameter("irid_area",root.get_meta("irid_area"))
    if sd==1: return
    var roll_v := RandomNumberGenerator.new()
    roll_v.seed = sd ^ 0x7d43211
    if roll_v.randf()<0.144 and genes.size()<5:
        mat.set_shader_parameter("zoned",true)
        _mark("zoned","Zoned",_band_pin(pin))
    # A moving reflection on the broad faces of one solid. No volume,
    # refraction or window into a neighbour through the metal.
    roll_v.seed = sd ^ 0x6a12b
    if roll_v.randf()<0.074 and genes.size()<5:
        var lead := 1 if crystals[0].habit==Crystal.Habit.HOPPER else 0
        mat.set_shader_parameter("eclipse_id",float(lead))
        mat.set_shader_parameter("growth",load("res://assets/astra/garnet_growth.png"))
        mat.set_shader_parameter("anomaly",roll_v.randf() if Inclusions.kept(sd,"pyrite") else -1.0)
        mat.set_shader_parameter("flank",hand)
        mat.set_shader_parameter("eclipse_tint",Vector3(0.13,0.83,1.0))
        mat.set_shader_parameter("eclipse_cube",true)
        mat.set_shader_parameter("eclipse_scale",1.24)
        mat.set_shader_parameter("eclipse_density_scale",1.0)
        _mark("anomaly","Anomaly",_visible(metal,_spot(crystals[lead])))

# Aim at the actual broad band, not the habit's pin. The sun's own
# anchor is already on a blade at about 0.45 radii.
func _band_pin(fallback: Array) -> Array:
    if solar.w>0.0: return fallback
    var best := -INF
    var pin := fallback
    for gem in crystals:
        for i in range(gem.start,gem.end,3):
            var n := metal.normals[i]
            var facing := n.dot(Vector3(0,0.2,1))
            if facing<0.2 or metal.tints[i].b>0.5: continue
            var a := metal.positions[i]
            var b := metal.positions[i+1]
            var c := metal.positions[i+2]
            var p := (a+b+c)/3.0
            var y := (p-gem.center).dot(frame.y)/gem.radius
            var score := facing+0.65*p.z-5.0*absf(y+0.04)+0.4*gem.radius
            if score>best and (not sites or _front(p+n*0.001)):
                pin = [p,n]
                best = score
    return pin

# The game uses a calibrated mineral contribution, but needs the unscaled
# mineral volume separately. The thin outer deposits affect only the span.
func _mass(root: Node3D) -> void:
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var units := metal.volume()
    root.set_meta("mass",{rock=bed.rock.volume()*1.47 if bed else 0.0, min=units*0.78,
        span=bounds.get_longest_axis_size(), units=units})

# Start at the exposed end of the screw. On the other habits the largest
# crystal is the first in the growth plan. Do not reroll natural wear.
func _damage(integ: int) -> void:
    var first := 4 if form==Form.SPIRE else 0
    var second := 3 if form==Form.SPIRE else 1
    crystals[first].strike(integ,hand,1.0)
    crystals[second].strike(integ,-hand,0.78)
    if integ<50:
        crystals[2].strike(integ,hand,0.62)

# Keep the growth, age and accessory rolls independent. No late deposits
# on the story gift. The barite roll above still consumes its original draw.
func _deposits(seed_v: int, root: Node3D, pin: Array) -> Array[String]:
    var picks := RandomNumberGenerator.new()
    picks.seed = seed_v ^ 0x5971b2
    var common := Inclusions.draw(picks,SHARED,age,Vector3.ZERO,false)
    if seed_v==1:
        common.clear()
    if common.is_empty():
        return common
    if "limonite" in common:
        _mark("limonite","Limonite stains",_rust_pin())
    if "druzy" in common:
        var hosts: Array[Facets] = []
        for gem in crystals:
            # The hopper's hollow faces cannot support a flat patch.
            if gem.habit!=Crystal.Habit.HOPPER:
                hosts.append(gem.coating())
        var windows := {}
        # Preserve the bare focal facet even when the habit has no chip.
        if form in [Form.ELBA,Form.RIDGE,Form.HOPPER] and not traits.hollow:
            windows["habit"] = pin[0]
        for key in grown:
            windows[key] = grown[key][0][0]
        var coat := Druzy.new(seed_v,grains,hosts,windows,SHARED.druzy,_occupied,_front)
        if not coat.pin.is_empty():
            _mark("druzy","Druzy coat",coat.pin)
    if "silver" in common:
        var ore := Silver.new(seed_v,grains,SHARED.silver,bed.rock,frame,bed.thickness,
                bed.strike.x,bed.phase,_occupied,_front)
        if not ore.pin.is_empty():
            _mark("silver","Silver",ore.pin)
    if not grains.positions.is_empty():
        var centers := PackedVector4Array()
        for gem in crystals:
            var c := gem.center
            centers.append(Vector4(c.x,c.y,c.z,gem.radius))
        var mat := Grains.material(centers,Vector3(0.84,0.58,0.19),SHARED.druzy,SHARED.silver)
        mat.set_shader_parameter("strata",frame.transposed())
        mat.set_shader_parameter("phase",bed.phase)
        mat.set_shader_parameter("stone",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
        mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
        Grains.finish(root,grains,mat)
    return common

func _occupied(p: Vector3, r: float) -> bool:
    if spray.w>0.0 and p.distance_to(Vector3(spray.x,spray.y,spray.z))<spray.w+r:
        return true
    return frame.y.dot(p)<-bed.thickness*0.84

func _front(p: Vector3) -> bool:
    var eye := Vector3(0,1.37,7)*Sites.SCALE
    var source := p*Sites.SCALE
    return sites.cover.intersect_segment(source,eye).is_empty() and sites.ground.intersect_segment(source,eye).is_empty()

func _rust_pin() -> Array:
    var best := -INF
    var pin := _spot(crystals[0])
    for i in range(0,metal.positions.size(),3):
        var n := metal.normals[i]
        var facing := n.dot(Vector3(0,0.19,1))
        if facing<0.24: continue
        var p := (metal.positions[i]+metal.positions[i+1]+metal.positions[i+2])/3.0
        var score := 0.32*facing+0.58*p.z-3.0*absf(frame.y.dot(p)-0.055)
        if score>best and _front(p+n*0.001):
            best = score
            pin = [p,n]
    return pin

func _mark(key: String, label: String, pin: Array) -> void:
    genes[key] = label
    grown[key] = [pin]

# Project the candidate onto the front shell. Thin, folded blades often
# overlap one another at the centre of a sun or a barite fan.
func _visible(mesh: Batch, pair: Array) -> Array:
    var eye := Vector3(0,1.37,7.0)
    var p: Vector3 = pair[0]
    var dir := (p-eye).normalized()
    var best := eye.distance_squared_to(p)
    var hit := pair
    for i in range(0,mesh.positions.size(),3):
        if mesh.normals[i].dot(dir)>-0.01:
            continue
        var q = Geometry3D.ray_intersects_triangle(eye,dir,mesh.positions[i],mesh.positions[i+1],mesh.positions[i+2])
        if q!=null and eye.distance_squared_to(q)<best:
            hit = [q,mesh.normals[i]]
            best = eye.distance_squared_to(q)
    return hit

# A pin must land on a real outward triangle, including inside the hopper.
func _spot(gem: Crystal) -> Array:
    var best := -INF
    var pair := []
    var eye := Vector3(0.13,0.21,1).normalized()
    for i in range(gem.start,gem.end,3):
        var n := metal.normals[i]
        if n.dot(eye)<0.18:
            continue
        var a := metal.positions[i]
        var b := metal.positions[i+1]
        var c := metal.positions[i+2]
        var p := a*0.23+b*0.54+c*0.23
        var local := (p-gem.center)/gem.radius
        var area := (a-b).cross(c-b).length()/pow(gem.radius,2.0)
        var score := 0.86*n.dot(eye)+0.68*local.dot(eye)+0.28*local.y+0.46*minf(1.0,area)
        score -= 0.22*hand*local.x
        # The blue channel identifies a horizontal tread. Its shade
        # decreases with depth, so aim two or three steps past the lip.
        if gem.habit==Crystal.Habit.HOPPER and absf(metal.tints[i].b-0.16)<0.02:
            var depth := 1.0-metal.tints[i].a
            score += (1.2+0.55*n.dot(eye))*(1.0-smoothstep(0.048,0.20,absf(depth-0.214)))
        if metal.tints[i].b>0.56:
            score -= 0.46
        for other in crystals:
            if other!=gem:
                score -= 2.0*(1.0-smoothstep(-0.02,0.069,other.distance_to(p)))
        if score>best:
            best = score
            pair = [p,n]
    return pair

func _grow(x: float, y: float, z: float, r: float, angle: Vector3,
        habit := Crystal.Habit.CUBE) -> void:
    var p := frame*Vector3(x*hand,y,z)
    var turn := frame*Basis.from_euler(Vector3(angle.x,hand*angle.y,hand*angle.z))
    var wear := age if crystals.is_empty() else clampf(age+_f(-0.18,0.23),0.015,1.0)
    crystals.append(Crystal.new(p,turn,r,habit,wear,rng.randi()))

func _angle() -> Vector3:
    return Vector3(_f(-0.45,0.61),_f(-0.87,0.73),_f(-0.61,0.59))

func _layout() -> void:
    var slope := hand*_f(-0.30,0.29)
    var pitch := _f(0.17,0.46)
    var thickness := _f(0.52,0.75)
    size = Vector3(_f(1.07,1.18),thickness,_f(0.76,0.87))
    if form==Form.RIDGE:
        slope = hand*_f(0.55,0.96)
        pitch = _f(0.31,0.68)
        size = Vector3(_f(1.19,1.34),thickness*0.78,_f(0.61,0.74))
    elif form==Form.SUN:
        pitch = _f(0.87,1.16)
        slope = _f(-0.62,0.66)
        size = Vector3(1.19,thickness*0.64,1.04)
    elif form==Form.SPIRE:
        slope = hand*_f(-0.26,0.17)
        pitch = _f(0.01,0.21)
        size = Vector3(0.84,thickness*0.82,0.63)
    elif form==Form.HOPPER:
        size = Vector3(1.01,thickness*0.89,0.81)
    elif form==Form.ELBA:
        pitch = _f(0.26,0.56)
        slope = hand*_f(-0.53,-0.06)
    frame = Basis(Vector3.BACK,slope)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,_f(-0.15,0.15))
    match form:
        Form.CLUSTER: _cluster()
        Form.HOPPER: _hopper()
        Form.ELBA: _elba()
        Form.RIDGE: _ridge()
        Form.SUN: _sun()
        Form.SPIRE: _spire()

# The first gift. The tallest cube is flanked by an uneven stair of
# intergrown, progressively smaller and more tilted individuals.
func _cluster() -> void:
    var lift: float = traits.rise
    var cant: float = traits.tilt
    var r := _f(0.407,0.525)+0.041*lift
    var orient := Vector3(_f(-0.24,0.31),_f(0.26,0.81),_f(-0.35,0.28)+cant*0.41)
    var x := _f(-0.31,-0.14)+0.15*lift
    _grow(x,r*(_f(0.71,0.87)+0.51*lift),_f(-0.19,-0.072),r,orient)
    var right := _f(0.31,0.45)+0.065*(0.5-lift)
    _grow(_f(0.397,0.568),right*_f(0.55,1.08),_f(-0.23,0.21),right,
            Vector3(_f(-0.38,0.51),_f(-0.94,-0.13),_f(-0.63,0.36)))
    _grow(-0.649,_f(0.082,0.26),_f(-0.046,0.296),_f(0.19,0.34),_angle())
    _grow(_f(-0.15,0.29),_f(0.075,0.235),_f(0.32,0.51),_f(0.163,0.296),_angle())
    if rng.randf()<0.69:
        _grow(_f(0.17,0.37),r*(_f(0.72,1.25)+0.72*lift),-0.30,_f(0.236,0.338),_angle())
    if rng.randf()<0.77:
        _grow(0.76,0.09,0.24,_f(0.14,0.22),_angle())
    if rng.randf()<0.63:
        _grow(-0.40,0.07,0.44,_f(0.12,0.201),_angle())

func _hopper() -> void:
    var r := _f(0.51,0.615)
    _grow(-0.075,0.82*r,-0.06,r,Vector3(_f(-0.22,0.13),_f(-0.66,-0.23),
            _f(0.11,0.53)),Crystal.Habit.HOPPER)
    crystals[0].open_frame = traits.hollow
    _grow(0.63,_f(0.08,0.21),_f(0.05,0.27),_f(0.189,0.29),_angle())
    _grow(-0.53,0.085,0.38,_f(0.11,0.19),_angle())
    if rng.randf()<0.49:
        _grow(0.43,0.11,-0.401,0.212,_angle())

func _elba() -> void:
    var pent := Crystal.Habit.ELBA
    var rise: float = traits.rise
    var r := _f(0.526,0.653)+0.044*rise
    _grow(-0.274+rise*0.18,r*(_f(0.68,0.86)+0.35*rise),-0.12,r,_angle(),pent)
    _grow(0.49,_f(0.18,0.37),0.01,_f(0.367,0.497),_angle(),pent)
    _grow(-0.68,0.16,0.145,_f(0.24,0.37),_angle(),pent)
    _grow(0.01,0.113,0.43,_f(0.221,0.315),_angle(),pent)
    _grow(0.61,0.12,0.411,_f(0.14,0.241),_angle(),pent)
    if rng.randf()<0.72:
        _grow(0.26,0.51,-0.34,_f(0.26,0.39),_angle(),pent)

func _ridge() -> void:
    var oct := Crystal.Habit.OCTAHEDRON
    var rise: float = traits.rise
    var r := _f(0.453,0.537)+0.063*rise
    var dir := Vector3(_f(-0.48,0.09),_f(-0.36,0.31),_f(-0.23,0.29))
    _grow(0.05,r*(0.61+0.31*rise),-0.054,r,dir,oct)
    _grow(-0.55,0.24,0.024,_f(0.34,0.453),dir*_f(0.41,1.63),oct)
    _grow(0.628,0.19+0.15*rise,_f(-0.11,0.103),_f(0.291,0.393),_angle(),oct)
    _grow(-0.948,0.113,-0.04,_f(0.159,0.233),_angle(),oct)
    _grow(0.949,0.117,0.102,_f(0.159,0.254),_angle(),oct)
    _grow(-0.22,0.124,0.335,_f(0.184,0.28),_angle(),oct)
    if rng.randf()<0.71:
        _grow(0.30,0.13,-0.31,_f(0.156,0.25),_angle(),oct)

# Screw growth. The next generation overtakes an edge of the previous
# cube, turning a little about the same inclined axis. At the root a
# second, shorter growth front fans out away from the rising stack.
func _spire() -> void:
    var twist := _f(0.198,0.457)
    var angle := _f(-0.49,0.35)
    var rise: float = traits.rise
    var cant: float = traits.tilt
    var start := _f(0.082,0.21)
    var base := _f(0.372,0.415)
    var span := _f(1.09,1.31)+0.25*rise
    for i in 5:
        var t := 0.25*i
        var a := angle+twist*i
        var r := base*(1.0-0.53*t*t)*_f(0.946,1.046)
        var x := start-0.51*t+0.25*t*t+0.17*cos(a*2.7+0.81)
        var z := -0.061+0.105*sin(2.7*a)+t*0.06
        var y := 0.19+span*(1.28*t-0.28*t*t)
        var turn := Vector3(0.08+cant*0.24+_f(-0.083,0.063),a,0.17*cant-0.19*t+_f(-0.097,0.072))
        if i==4:
            turn += Vector3(0.29*cant,0.34+0.22*cant,-0.41*rise-0.13)
            y -= 0.073*rise
            x += 0.081*cant
        _grow(x,y,z,r,turn)
    _grow(-0.41,0.22,0.06,_f(0.234,0.327),Vector3(-0.16,angle-0.44,0.36))
    _grow(0.497,0.16,-0.06,_f(0.213,0.294),Vector3(0.27,angle+0.31,-0.19))
    _grow(0.18,0.096,0.341,_f(0.197,0.246),_angle())

func _sun() -> void:
    var r := _f(0.963,1.045)
    solar = Vector4(-0.057*hand,0.0,0.016,r)
    _grow(-0.054,0.115,0.01,_f(0.176,0.228),_angle(),Crystal.Habit.ELBA)
    _grow(0.104,0.12,0.1,0.122,_angle())
    _grow(-0.218,0.13,-0.112,0.098,_angle())
    _grow(-0.20,0.09,0.106,0.084,_angle(),Crystal.Habit.ELBA)
