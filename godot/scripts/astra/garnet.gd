extends RefCounted

const TITLE := "Garnet"
const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const Schist := preload("res://scripts/astra/garnet_schist.gd")
const Mica := preload("res://scripts/astra/garnet_mica.gd")
const Companion := preload("res://scripts/astra/garnet_companion.gd")
const Sites := preload("res://scripts/astra/garnet_sites.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Labels := preload("res://scripts/astra/garnet_labels.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")
const Tufts := Outcrop.Tufts
const FIBRES := {forms=[Tufts.Form.NEEDLES,Tufts.Form.FAN],
    tones=[Tufts.Tone.GOLD,Tufts.Tone.WHITE,Tufts.Tone.RUST],radius=0.20,count=3}
var film := Rainbow.new()
var floating := false
var phantom_style := -1
const INCLUDE_COMPANIONS := false # Legacy kyanite, quartz and mica rosettes.
const LIMIT := 8 # A seam is the largest group of individually tracked crystals.
enum Form { OUTCROP, PAIR, SEAM, CROWN, STELLATE }
enum Variety { WINE, SPESSARTINE, HESSONITE, DEMANTOID }
enum Interior { PLAIN, HORSETAIL, AMBER, IRIS }

const SHARED := {
    "enhydro":{"chance":0.14, "max_wear":0.43, "min_light":0.18},
    "chlorite":{"chance":0.115, "zone":0.376, "flakes":true},
    "anomaly":{"chance":0.142, "tint":Vector3(1.0,0.85,0.68), "scale":0.97,
        "density":0.94, "cubic":false, "shift":1.0},
    "limonite":{"chance":0.128, "tint":Vector3(0.92,1.08,0.78), "density":0.68, "height":0.76},
    "druzy":{"chance":0.119, "scale":1.02, "density":0.02, "slope":0.08,
        "front":-0.09, "tint":Vector3(1.0,0.89,0.76), "bounce":0.29},
    "silver":{"chance":0.138, "scale":0.96, "clusters":4, "shine":0.81, "bounce":0.36}
}

var rng := RandomNumberGenerator.new()
var traits := RandomNumberGenerator.new()
var gems: Array[Crystal] = []
var bed: Schist
var sites: Sites
var share: Dictionary
var badges := {}
var grown := {}
var anchors := {}
var common: Array[String] = []
var windows := {}
var form := Form.OUTCROP
var variety := Variety.WINE
var interior := Interior.PLAIN
var inclusion_frame := Vector4.ZERO
var pocket := Vector3.ZERO
var axes := Vector3.ZERO
var hand: float
var cut: float
var wear: float
var integ := 100
var extinction: Vector3
var anomaly := -1.0
var natural := []   # colour and glow without the anomaly (Inclusions.kept)
var water_frame := Basis.IDENTITY
var glow: Color

const Planet := preload("res://scripts/astra/common/planet.gd")
var window: Planet.OpticalWindow

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Planet.genes(seed_v,"garnet")

static func rock_share(seed_v: int) -> Dictionary:
    var layout := RandomNumberGenerator.new()
    layout.seed = seed_v ^ 0x7fe45903
    if layout.randf()>=0.48 and Floater.occurs(seed_v,0.154):
        return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x53db2671, Vector3(0.29,0.55,0.73))

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return Outcrop.build(seed_v,opts,new()._make)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _make(seed_v: int, opts: Dictionary = {}) -> Node3D:
    window = Planet.OpticalWindow.new(genes(seed_v))
    integ = clampi(int(opts.get("integ",100)),0,100)
    _layout(seed_v)
    _palette()
    _inclusions()
    _common(seed_v)
    var root: Node3D = Enhydro.new() if "enhydro" in common else Node3D.new()
    if root is Enhydro:
        var lead := gems[0]
        Sites.water_shape(root,hand,gems,bed)
        pocket = root.origin
        axes = root.axes
        water_frame = root.pocket
        _pin("enhydro","Enhydro",lead,pocket+Vector3(0,0.12,0.58))
    if "druzy" in common:
        # Seed the coat on the original growth faces. A missing piece
        # removes its grains without reseeding the rest of the specimen.
        for key in anchors:
            var gem: Crystal = anchors[key][0]
            var direction: Vector3 = anchors[key][1]
            windows[key] = gem.surface(direction)[0]
    if integ<88 or "druzy" in common:
        _damage(seed_v)
    if root is Enhydro:
        var lead := gems[0]
        anchors["enhydro"][1] = root.anchor(lead.surface,lead.center,lead.radius)[0]-lead.center
    root.name = TITLE
    root.set_meta("composition","Floater" if floating else ["Outcrop","Intergrowth","Garnet seam","Crown","Stellate"][form])
    var palette: String = Variety.keys()[variety].to_lower()
    root.set_meta("palette",palette)
    root.set_meta("astra_palette",palette.capitalize())
    root.set_meta("phantom_style",phantom_style)
    root.set_meta("rock_share",share)
    _pin(palette,palette.capitalize(),gems[0],Vector3(-0.41*hand,0.27,1))
    _finish(root,seed_v)
    root.set_meta("astra_genes",Batch.card_badges(badges,palette))
    root.set_meta("grown",grown)
    Inclusions.settle(root,seed_v,"garnet")
    root.set_meta("glow",glow)
    return root

# In a crowded crown all the small shelves can be roofed over. Expose a
# wider shoulder of the same rock before cutting any damage into the gems.
func _layout(seed_v: int, frame_only := false) -> void:
    share = rock_share(seed_v)
    floating = share.kind=="none"
    var margin := Vector2(1.27,1.43)
    if share.kind == "compact": margin = Vector2.ONE
    if share.kind == "wide": margin = Vector2(1.65,1.86)
    for spread: float in [1.0,1.15,1.36]:
        rng.seed = seed_v ^ 0x7a381d90
        traits.seed = seed_v ^ 0x7fe45903
        gems.clear()
        badges.clear()
        anchors.clear()
        _arrange(seed_v,margin*spread,frame_only)
        if floating or frame_only: break
        sites = Sites.new(seed_v,bed,gems)
        if sites.life.size()>=(12 if share.kind == "compact" else 22) and sites.slot.size>=0.061:
            break

# Independent stream. The starting shape, orientation, age and matrix are
# identical for all conditions of one find. Cut away from embedded roots.
func _damage(seed_v: int) -> void:
    var fracture := RandomNumberGenerator.new()
    fracture.seed = seed_v ^ 0x5935a1d
    var side := -hand if form==Form.PAIR else (1.0 if fracture.randf()>0.5 else -1.0)
    for i in gems.size():
        var g := gems[i]
        var sign_x := side if i==0 else signf(g.center.x-gems[0].center.x)
        var strike := Vector3(sign_x*fracture.randf_range(0.61,1.22),
            fracture.randf_range(0.39,0.87),fracture.randf_range(0.17,0.50))
        # A water-bearing specimen keeps its sealed pocket. Favour the
        # far shoulder for the deepest impact, away from the liquid.
        if i==0 and axes.x>0.0:
            if form!=Form.PAIR and absf(pocket.x)>0.073:
                strike.x = -signf(pocket.x)*absf(strike.x)
            strike.z -= 0.47
        var away := Vector3.UP if floating else bed.frame.y
        if form==Form.CROWN and i==1:
            away = -Vector3.BACK
        strike = (strike+away*maxf(0.0,0.29-strike.dot(away))).normalized()
        var depth := 1.0 if i==0 else fracture.randf_range(0.19,0.69)
        if form==Form.CROWN and i==1:
            depth *= 0.51
        # Keep the central girdle supporting the small radial crystals.
        if form==Form.STELLATE and i==0:
            depth *= 0.24
        g.break_corner(integ,strike,depth,pocket,axes if i==0 else Vector3.ZERO,water_frame)

func _pin(key: String, title: String, host: Crystal, direction: Vector3) -> void:
    badges[key] = title
    anchors[key] = [host,direction]

# Keep the previous rolls independent of these six. Rare combinations
# that exceed the space on a card keep their original growth traits.
func _common(seed_v: int) -> void:
    var picks := RandomNumberGenerator.new()
    picks.seed = seed_v ^ 0x3f145c92
    var lead := gems[0]
    var depth := (0.54+0.87*lead.radius)*(0.67+0.44*lead.tone+0.47*lead.wear)
    common = Inclusions.draw(picks,SHARED,lead.wear,extinction*depth,variety==Variety.WINE,false,window)
    if floating:
        for key in ["limonite","silver","druzy"]: common.erase(key)
    var capacity := 5-badges.size()-(1 if INCLUDE_COMPANIONS else 0)
    while common.size()>capacity:
        common.remove_at(picks.randi_range(0,common.size()-1))
    if "anomaly" in common:
        anomaly = picks.randf()
        natural = [extinction,glow]
        extinction = Inclusions.tint(anomaly)
        if "enhydro" in common and not Enhydro.eligible(0.0,SHARED.enhydro,lead.wear,extinction*depth):
            common.erase("enhydro")
        glow = Color("494067")
        _pin("anomaly","Anomaly",lead,Vector3(-hand*0.23,0.41,1.0))
    # Use the same estimate of transmitted light as the fluid test. Keep
    # horsetails and amber cores readable and avoid hiding a water pocket.
    var visible := Enhydro.eligible(0.0,SHARED.enhydro,lead.wear,extinction*depth)
    if not visible and interior!=Interior.PLAIN:
        var key := "horsetail" if interior==Interior.HORSETAIL else "phantom"
        badges.erase(key)
        anchors.erase(key)
        interior = Interior.PLAIN
    var clear_core := visible and interior==Interior.PLAIN and not "enhydro" in common
    if not clear_core: common.erase("chlorite")
    var draw := window.roll(picks)
    if clear_core and "chlorite" not in common and common.size()<capacity:
        if draw<0.24: common.append("phantom")
        elif draw<0.48: common.append(Dendrite.KEY)
        elif draw<0.76:
            common.append(IrisVeil.KEY)
            interior = Interior.IRIS
            _pin(IrisVeil.KEY,IrisVeil.LABEL,lead,lead.sightline(Vector3(0,0.04,0.14)))
    if visible and common.size()<capacity and window.roll(picks)<0.31:
        common.append("zoned")
        _pin("zoned","Zoned",lead,Vector3(0.33*hand,-0.23,1))
    if Dendrite.KEY in common:
        _pin(Dendrite.KEY,Dendrite.LABEL,lead,lead.sightline(Vector3(0,0.05,0.14)))
    if "chlorite" in common or "phantom" in common:
        phantom_style = 0 if "chlorite" in common else (1 if lead.tone<0.5 else 2)
        var target := Vector3(0.27*hand,-0.072,0.32)*lead.cut*0.5
        _pin("phantom","Phantom",lead,lead.sightline(target))
    if "limonite" in common:
        bed.limonite = SHARED.limonite
        var host := gems[4] if form==Form.CROWN else lead
        _pin("limonite","Limonite",host,Vector3(-hand*0.42,-0.38,1.0))
    if "anomaly" in common and not Inclusions.kept(seed_v,"garnet"):
        anomaly = -1.0
        extinction = natural[0]
        glow = natural[1]

func _arrange(seed_v: int, margin: Vector2, frame_only: bool) -> void:
    var roll := traits.randf()
    if roll<0.20:
        form = Form.PAIR
    elif roll<0.35:
        form = Form.SEAM
    elif roll<0.48:
        form = Form.CROWN
    elif not floating:
        form = Atypical.choose(roll,0.48,0.077,[Form.STELLATE],Form.OUTCROP)
    hand = -1.0 if rng.randf()<0.5 else 1.0
    var style := traits.randf()
    if style<0.19:
        cut = 1.5
    elif style<0.44:
        cut = _f(1.59,1.88)
    elif style<0.89:
        cut = _f(1.81,1.93)
    else:
        cut = minf(2.0,_f(1.956,2.041))
    var age := traits.randf()
    wear = _f(0.0,0.07) if age<0.047 else (_f(0.77,1.0) if age<0.23 else _f(0.22,0.72))
    var slope := hand*_f(-0.49,0.32)
    var pitch := _f(0.22,0.58)
    var size := Vector3(_f(0.96,1.11),_f(0.54,0.83),_f(0.64,0.81))
    if form == Form.SEAM:
        slope = hand*_f(0.62,1.22)
        pitch = _f(0.79,1.21)
        size = Vector3(_f(1.08,1.28),_f(0.32,0.52),_f(0.56,0.73))
    elif form == Form.PAIR:
        slope = -hand*_f(0.16,0.51)
        size.x += 0.06
    elif form == Form.CROWN:
        slope *= 0.53
        pitch *= 0.68
        size.y *= 0.82
    var frame := Basis(Vector3.BACK,slope)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,_f(-0.22,0.22))
    # Present the mineral side throughout the turn from the side view
    # into +Z. Apply the same yaw to the schist, roots and facet frames.
    var turn := Basis.IDENTITY
    if form==Form.SEAM:
        turn = Basis(Vector3.UP,0.40-atan2(frame.y.x,frame.y.z))
        frame = turn*frame
    if floating:
        Floater.grow(rng,_free_gem,1.52,0.76,rng.randi_range(0,4))
        _pin("floater","Floater",gems[0],Vector3(0.37,0.53,1.0))
        return
    bed = Schist.new(seed_v,frame,size,margin,frame_only)
    match form:
        Form.PAIR: _pair()
        Form.SEAM:
            _seam()
            for gem in gems:
                gem.frame = turn*gem.frame
        Form.CROWN: _crown()
        Form.STELLATE: _stellate()
        _: _outcrop()

func _free_gem(foot: Vector3, axis: Vector3, length: float, r: float, roll: float, _closed: bool) -> void:
    var center := Vector3.ZERO if gems.is_empty() else foot+axis*minf(0.65*r,length*0.5)
    var gem := _grow(center,r)
    gem.frame = Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)

func _grow(p: Vector3, size: float) -> Crystal:
    var q := Basis.from_euler(Vector3(_f(-0.76,0.83),_f(-1.5,1.5),_f(-0.79,0.79)))
    var habit := cut if cut==1.5 else clampf(cut+_f(-0.044,0.048),1.53,2.0)
    var age := clampf(wear+_f(-0.17,0.17),0.015,1.0)
    var c := Crystal.new(p,q,size,habit,age,rng)
    gems.append(c)
    return c

func _plant(x: float, z: float, size: float, exposure: float) -> Crystal:
    var site := bed.point(hand*x,z)
    return _grow(site+bed.frame.y*size*exposure,size)

func _outcrop() -> void:
    _plant(_f(-0.23,0.095),_f(-0.24,0.03),_f(0.63,0.84),_f(0.28,0.54))
    _plant(_f(0.49,0.68),_f(-0.24,0.34),_f(0.23,0.38),_f(0.25,0.49))
    _plant(_f(-0.79,-0.58),_f(-0.31,0.31),_f(0.12,0.27),_f(0.11,0.43))
    if rng.randf()<0.69:
        _plant(_f(-0.47,0.38),_f(0.51,0.68),_f(0.13,0.23),0.21)

# Check the true radii along the line of centres, including the fracture
# planes. Leave room for the notches cut when the surface is triangulated.
func _join(first: Crystal, other: Crystal) -> void:
    var axis := (other.center-first.center).normalized()
    var a: Vector3 = first.surface(axis)[0]
    var b: Vector3 = other.surface(-axis)[0]
    var margin := 0.105*(first.radius+other.radius)
    var shift := maxf(0.0,axis.dot(b-a)+margin)
    first.center += axis*(shift*0.5)
    other.center -= axis*(shift*0.5)

func _pair() -> void:
    var size := _f(0.55,0.68)
    var first := _plant(-0.385,_f(-0.24,0.02),size,_f(0.38,0.55))
    var other := _plant(0.38,_f(-0.01,0.26),size*_f(0.80,1.04),_f(0.26,0.49))
    _join(first,other)
    _plant(-0.22,0.54,_f(0.17,0.28),0.27)
    _plant(0.06,-0.58,_f(0.17,0.33),0.41)

func _seam() -> void:
    _plant(_f(-0.12,0.05),_f(-0.23,0.17),_f(0.39,0.54),_f(0.14,0.34))
    _plant(0.54,-0.19,_f(0.26,0.37),0.41)
    _plant(0.31,0.44,_f(0.17,0.24),0.26)
    _plant(-0.51,0.12,_f(0.25,0.37),0.32)
    _plant(-0.24,-0.48,_f(0.16,0.24),0.44)
    _plant(-0.68,-0.27,_f(0.11,0.21),0.37)
    _plant(0.11,0.59,_f(0.09,0.16),0.18)
    _plant(0.72,0.17,_f(0.09,0.17),0.44)

func _crown() -> void:
    var foot := bed.point(_f(-0.14,0.14),-0.21)
    var rise := _f(0.77,0.90)
    var summit := foot + bed.frame.y*rise
    var head := _grow(summit,_f(0.48,0.59))
    var base := _plant(0.0,-0.26,0.55,0.49)
    _join(head,base)
    _plant(-0.51,0.06,_f(0.33,0.48),0.44)
    _plant(0.52,-0.09,_f(0.36,0.52),0.58)
    _plant(0.19,0.40,_f(0.29,0.38),0.47)
    _plant(-0.28,0.54,_f(0.21,0.34),0.36)

# Radial regrowth around the exposed girdle of a single garnet.
# Each point is keyed into the actual face, with its long axis outwards.
func _stellate() -> void:
    var r := _f(0.53,0.66)
    var head := _plant(0,-0.10,r,0.60)
    var ring := Basis(Vector3.BACK,_f(-0.26,0.26))*Basis(Vector3.RIGHT,_f(-0.38,0.04))
    var rays := rng.randi_range(5,7)
    for i in rays:
        var frame := ring*Basis(Vector3.BACK,TAU*i/rays)
        var p: Vector3 = head.surface(frame.y)[0]
        var size := r*_f(0.38,0.53)
        var point := _grow(p+frame.y*size*0.31,size)
        point.frame = frame*Basis(Vector3.UP,_f(-0.35,0.35))
    _pin(Atypical.KEY,Atypical.LABEL,gems[1],Vector3(0,0.52,1))

# Optical densities in red, green and blue. Thin slivers pass all three.
func _palette() -> void:
    var roll := traits.randf()
    var tone := traits.randf()
    if roll<0.17:
        variety = Variety.SPESSARTINE
        extinction = Vector3(0.44,1.96,4.87).lerp(Vector3(0.51,2.79,4.11),tone)
        glow = Color("7a3925")
    elif roll<0.31:
        variety = Variety.HESSONITE
        extinction = Vector3(0.56,1.19,3.55).lerp(Vector3(0.55,1.68,4.04),tone)
        glow = Color("715029")
    elif roll<0.42:
        variety = Variety.DEMANTOID
        extinction = Vector3(1.48,0.83,2.95).lerp(Vector3(2.54,0.91,2.21),tone)
        glow = Color("384f35")
    else:
        extinction = Vector3(0.76,4.04,3.13).lerp(Vector3(1.23,3.82,4.07),tone)
        glow = Color("642233").lerp(Color("643928"),tone)

# The cut inherits the original drawing, including older finds. The random
# stream restarts on each layout retry. Neither the ledge survey nor the
# palette advances it, so one arrangement suffices.
static func horsetail_frame(seed_v: int) -> Vector4:
    var g := new()
    g._layout(seed_v,true)
    return g._roll_frame()

# The amber dodecahedron and the common pale deposit share a badge.
# Replay the growth draws without building the schist, glass or life.
static func gem_core(seed_v: int) -> Dictionary:
    var g := new()
    g.window = Planet.OpticalWindow.new(genes(seed_v))
    g._layout(seed_v,true)
    g._palette()
    g._inclusions()
    g._common(seed_v)
    return {pale=g.interior!=Interior.AMBER and g.phantom_style==2,
            phase=g.anomaly, tone=g.gems[0].tone, hand=g.hand}

func _roll_frame() -> Vector4:
    var tilt := Vector2.from_angle(_f(-0.49,0.42))
    return Vector4(tilt.x,tilt.y,_f(0.10,0.26),_f(0.91,1.19))

func _inclusions() -> void:
    var roll := window.roll(traits)
    if form == Form.SEAM:
        return
    var lead := gems[0]
    if variety == Variety.DEMANTOID and roll < 0.71:
        interior = Interior.HORSETAIL
        inclusion_frame = _roll_frame()
        var tilt := Vector2(inclusion_frame.x,inclusion_frame.y)
        lead.wear *= 0.71
        var spot := Vector2(-0.126,-0.032).rotated(tilt.angle())
        var target := Vector3(spot.x,spot.y,inclusion_frame.z)
        _pin("horsetail","Horsetail",lead,lead.sightline(target))
    elif variety == Variety.WINE and roll < 0.13:
        interior = Interior.AMBER
        _pin("phantom","Phantom",lead,lead.sightline(Vector3.ZERO))

func _finish(root: Node3D, seed_v: int) -> void:
    var centers := PackedVector4Array()
    var spins := PackedVector4Array()
    var cuts := PackedVector4Array()
    var chips := PackedVector4Array()
    var glass := Batch.new()
    for i in gems.size():
        var c := gems[i]
        var p := c.center
        var q := c.frame.get_rotation_quaternion()
        centers.append(Vector4(p.x,p.y,p.z,c.radius))
        spins.append(Vector4(-q.x,-q.y,-q.z,q.w))
        cuts.append(Vector4(c.cut,c.wear,c.tone,c.planes.size()-c.intact))
        chips.append_array(c.scars)
        var first := glass.positions.size()
        c.draw(glass,i)
        for key in anchors:
            if anchors[key][0]==c:
                grown[key] = [c.pin(glass,first,anchors[key][1])]
    centers.resize(LIMIT)
    spins.resize(LIMIT)
    cuts.resize(LIMIT)
    chips.resize(LIMIT*Crystal.MAX_SCARS)
    # Only the central triangles of natural faces are fans. The two
    # bevel triangles per edge keep their original wear in COLOR.b.
    var film_input := Batch.new()
    film_input.positions = glass.positions
    film_input.coords = glass.coords
    film_input.normals = glass.normals
    film_input.tints = glass.tints.duplicate()
    for i in range(0,glass.tints.size(),3):
        if glass.tints[i].b>0.0: film_input.tints[i] = Color.WHITE
    if badges.size()+int("silver" in common)+int("druzy" in common)<5:
        film.coat(seed_v,film_input,0.18,0.045)
    root.set_meta("irid_area",film.area)
    if film.area>0:
        badges.irid = film.label()
        grown.irid = [film.pin]
    if floating:
        Floater.publish(root)
        Outcrop.Survey.publish(root,glass.positions,[])
    else:
        _matrix(root,seed_v,glass,centers)
    if not film_input.film.is_empty():
        glass.film = film_input.film
        glass.film.resize(glass.positions.size())
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/garnet.gdshader")
    if floating:
        mat.set_shader_parameter("cores",centers)
        mat.set_shader_parameter("strata",Basis.IDENTITY)
        mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    else:
        bed.bind(mat,centers)
        mat.set_shader_parameter("bed_profile",bed.profile())
    mat.set_shader_parameter("floating",floating)
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("zoned",badges.has("zoned"))
    mat.set_shader_parameter("phantom_style",phantom_style)
    if badges.has(Dendrite.KEY):
        Dendrite.bind(mat,seed_v,{tones=[Dendrite.Tone.GOLD,Dendrite.Tone.SILVER],
            habits=[Dendrite.Habit.LACE,Dendrite.Habit.PLUME],scale=Vector2(1.34,0.90)})
    mat.set_shader_parameter("growth",load("res://assets/astra/garnet_growth.png"))
    mat.set_shader_parameter("inclusion",interior)
    var optical_genes := badges.duplicate()
    if phantom_style==0: optical_genes.chlorite = true
    Inclusions.bind(mat,optical_genes,hand,anomaly,SHARED)
    if root is Enhydro:
        root.seal(mat)
    if interior == Interior.HORSETAIL:
        mat.set_shader_parameter("sheet",inclusion_frame)
        mat.set_shader_parameter("fibres",load("res://assets/astra/garnet_fibres.png"))
    elif interior == Interior.IRIS:
        IrisVeil.bind(mat,&"veils",&"striae")
    mat.set_shader_parameter("habit",cuts)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("chips",chips)
    mat.set_shader_parameter("count",gems.size())
    mat.set_shader_parameter("extinction",extinction)
    Planet.bind(root,seed_v,window.draw,badges,grown,mat,glass,gems[0].center,gems[0].radius)
    glass.finish(root,"Garnets",mat,"crystal")
    glass.set_mass(root,Batch.new() if floating else bed.rock,2.75,4.1)
    Outcrop.grow(root,seed_v,badges,grown,_bud,Color(1.0,0.63,0.22),Color(1.0,0.31,0.15))

func _bud(root: Node3D, source: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    var mesh := Batch.new()
    for i in 3:
        var axis := Basis(Vector3.BACK,source.randf_range(-0.6,0.6))
        var size := r*(0.94-0.12*i)
        var pos := Vector3.UP*(r+length*0.22*i)
        Crystal.new(pos,axis,size,cut,0.14,source).draw(mesh,i)
    var tint := Vector3(pow(2.0,-extinction.x),pow(2.0,-extinction.y),pow(2.0,-extinction.z))
    return Outcrop.finish_bud(root,mesh,tint,film.area)

func _matrix(root: Node3D, seed_v: int, glass: Batch, centers: PackedVector4Array) -> void:
    bed.finish(root,centers)
    root.set_meta("companion_slot",sites.slot)
    var scatter := Mica.new(seed_v,bed,gems,sites)
    scatter.grow(glass)
    if "druzy" in common:
        var faces: Array[Facets] = []
        for gem in gems:
            faces.append(gem.coating())
        var coat := Druzy.new(seed_v,scatter.grains,faces,windows,SHARED.druzy,sites.occupied,sites._front)
        if not coat.pin.is_empty():
            badges["druzy"] = "Druzy"
            grown["druzy"] = [coat.pin]
    if "silver" in common:
        var ore := Silver.new(seed_v,scatter.grains,SHARED.silver,bed.rock,bed.frame,bed.thickness,
                bed.strike,bed.phase,sites.occupied,sites._front)
        if not ore.pin.is_empty():
            badges["silver"] = "Silver"
            grown["silver"] = [ore.pin]
    if INCLUDE_COMPANIONS:
        var friend := Companion.new(seed_v,scatter,traits.randf())
        if not friend.id.is_empty():
            badges[friend.id] = friend.label
            grown[friend.id] = [[friend.pin,friend.normal]]
    Labels.new(glass,scatter,grown,anchors)
    Outcrop.reserve(root,seed_v)
    Grains.publish_life(root,sites.life,sites.area,glass,[scatter.grains],bed.lip_ring,bed.rock,260)
    Outcrop.tufts(root,seed_v,badges,grown,FIBRES,bed.rock.positions)
    scatter.finish(root,centers,extinction,SHARED.druzy,SHARED.silver)
