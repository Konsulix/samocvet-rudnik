## Selenite — light across the cleavage of transparent gypsum.
extends RefCounted

const TITLE := "Selenite"
const Blade := preload("res://scripts/astra/selenite_blade.gd")
const Bed := preload("res://scripts/astra/selenite_bed.gd")
const Satin := preload("res://scripts/astra/selenite_satin.gd")
const Horn := preload("res://scripts/astra/selenite_horn.gd")
const Fall := preload("res://scripts/astra/selenite_fall.gd")
const Reunion := preload("res://scripts/astra/selenite_reunion.gd")
const Sulfur := preload("res://scripts/astra/selenite_sulfur.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Motion := preload("res://scripts/astra/selenite_motion.gd")
const Coats := preload("res://scripts/astra/selenite_coats.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Rutile := preload("res://scripts/astra/common/rutile.gd")
const LIMIT := 12
enum Form { CATHEDRAL, TWINS, GALE, ROSE, CLOCK, HORN, REUNION, FALL, FLOAT }
const FORMS := ["Cathedral","Swallowtail","Following wind","Desert rose","Sandglass","Ram's horn",
        "Reunion","Silkfall","Floater"]
const TINTS := [Vector3(1.02,0.52,0.29),Vector3(0.32,1.02,2.17),
        Vector3(1.79,0.44,0.77),Vector3(0.39,1.21,1.32)]
const HALOS := [Color("638499"),Color("be8553"),Color("5ba093"),Color("a96f86")]
const VARIETIES := ["White selenite","Honey","Celadon","Peach"]
const KEYS := ["","sel_honey","sel_tide","sel_peach"]

var badges := {}
var grown := {}
var rng := RandomNumberGenerator.new()
var blades: Array[Blade] = []
var hand: float
var age: float
var haze: float
var form: int
var tint: int
var inclusion := 0
var tide := false
var waterline: Vector4
var sulfur := false
var dye: Vector3
var span := Vector2(0.99,0.54)

var share: Dictionary
var stage: int
var clarity: float
var source_seed: int

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new().assemble(seed_v,opts)

# No mesh, texture or scene work in the inventory pass.
static func genes(seed_v: int) -> Dictionary:
    var plan := new()
    plan.choose(seed_v)
    return plan.badges

static func rock_share(seed_v: int) -> Dictionary:
    var plan := new()
    plan.choose(seed_v)
    return plan.share

func roll(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func choose(sd: int,opts: Dictionary = {}) -> void:
    badges={}
    inclusion=0
    sulfur=false
    tide=false
    rng.seed = sd ^ 0x5E1E9
    var choice := rng.randi_range(0,99)
    hand = -1.0 if rng.randf()<0.5 else 1.0
    age = 0.06 + 0.91*sqrt(rng.randf())
    haze = 0.016 + 0.66*pow(rng.randf(),1.42)
    var color_roll := rng.randi_range(0,99)
    tint = 0 if color_roll<52 else (1 if color_roll<74 else (2 if color_roll<89 else 3))
    dye = TINTS[tint]*roll(0.84,1.24)
    var integ := clampi(int(opts.get("integ",100)),0,100)
    stage = int(integ<88)+int(integ<70)+int(integ<50)
    # Reserve 3% of each former rare range. The displaced ordinaries
    # keep the old hand, age, transparency, colour and crystal streams.
    form = Form.CATHEDRAL if choice<30 or (choice>=62 and choice<78) else Form.GALE
    if choice>=30 and choice<42: form=Form.TWINS
    if choice>=78 and choice<87: form=Form.CLOCK
    form = Atypical.choose(choice,72.0,3.0,[Form.ROSE],form)
    form = Atypical.choose(choice,97.0,3.0,[Form.HORN],form)
    if form<=Form.GALE:
        var fissure := rng.randi_range(0,99)
        inclusion = 1 if fissure<18 else (2 if fissure<38 else 0)
    if form<=Form.GALE or form==Form.HORN:
        sulfur = rng.randi_range(0,99)<18
    var wonder := RandomNumberGenerator.new()
    wonder.seed = sd ^ 0xC1EA7A
    var lot := wonder.randi_range(0,99)
    if form<=Form.GALE and inclusion==0:
        if form==Form.TWINS:
            tide=lot>=74
        elif choice<25 or (choice>=44 and choice<62):
            if lot<11: form=Form.REUNION
            elif lot>=12 and lot<15:
                tide=true
                form=Form.CATHEDRAL
    # Silkfall is available only through an explicit legacy request.
    # An untagged seed is indistinguishable from a new discovery.
    var saved: Variant = opts.get("legacy_genes",opts.get("astra_genes",[]))
    if opts.get("sel_fall",false) or "sel_fall" in saved:
        form=Form.FALL
        tide=false
        inclusion=0
    if not tide and form in [Form.CATHEDRAL,Form.GALE] and Floater.occurs(sd,0.12):
        form=Form.FLOAT
        sulfur=false
    if not opts.get("companions",true) or not opts.get("sulphur",true): sulfur=false
    var plain := not tide and form in [Form.CATHEDRAL,Form.TWINS,Form.GALE,Form.FLOAT]
    var details := RandomNumberGenerator.new()
    details.seed = sd ^ 0x195EA
    var inside := details.randf()
    if plain and inclusion==0:
        if inside<0.24: inclusion=3
        elif inside<0.58: inclusion=4
    var wave := plain and inclusion==0 and details.randf()<0.13
    var film := plain and not wave and inclusion!=2 and details.randf()<0.26
    var sugar := plain and not wave and not film and form!=Form.FLOAT and details.randf()<0.205
    clarity = smoothstep(0.025,0.63,haze)
    if inclusion!=0 or tide: clarity*=0.64
    haze = 0.016+0.93*clarity
    share = {"kind":"none","open":0.0} if form in [Form.CLOCK,Form.FLOAT] else \
            RockShare.roll(sd ^ 0x7EA4,Vector3(0.21,0.41,0.64))
    if form==Form.TWINS: badges.twin="Twin"
    if form==Form.ROSE or form==Form.HORN: badges[Atypical.KEY]=Atypical.LABEL
    if form==Form.CLOCK: badges.zoned="Zoned"
    if form==Form.FLOAT: badges.floater="Floater"
    if form==Form.REUNION: badges.sel_rejoin="Reunion"
    if form==Form.FALL: badges.sel_fall="Silkfall"
    if tide: badges.sel_brine="Countertide"
    if inclusion==1: badges[Dendrite.KEY]=Dendrite.LABEL
    if inclusion==2: badges[Iris.KEY]=Iris.LABEL
    if inclusion==3: badges[Rutile.KEY]=Rutile.LABEL
    if inclusion==4: badges.phantom="Phantom"
    if wave: badges.living_tide="Living tide"
    if film: badges.irid="Rainbow film"
    if sugar: badges.druzy="Druzy"
    if tint!=0: badges[KEYS[tint]]=VARIETIES[tint]
    if sulfur: badges.sulphur="With sulphur"


func assemble(sd: int,opts: Dictionary = {}) -> Node3D:
    source_seed=sd
    choose(sd,opts)
    var root := Node3D.new()
    root.name = TITLE
    rng.seed = sd ^ 0xA7D202
    var satin: Satin
    var horn: Horn
    var split: Reunion
    var fall: Fall
    match form:
        Form.CATHEDRAL: cathedral()
        Form.TWINS:
            if tide: countertide()
            else: swallowtail()
        Form.GALE: gale()
        Form.ROSE: desert()
        Form.CLOCK: sandglass()
        Form.FLOAT:
            Floater.grow(rng,free_blade,roll(2.32,2.77),roll(0.43,0.58),rng.randi_range(3,6))
            anchor("floater",blades[0].pin(0.31,0.72))
        Form.FALL:
            fall = Fall.new()
            silkfall(fall,sd)
            satin = fall
        Form.REUNION:
            split = Reunion.new()
            split.build(sd,hand,haze,age,stage)
            anchor("sel_rejoin",split.pin)
            span = Vector2(0.82,0.51)
            stand(0.02,-0.01,0.65,0.53,4,-3,6,0.52,0.53)
            stand(-0.15,-0.13,roll(0.60,0.85),0.28,-33,-9,-28,-0.72)
            stand(0.19,-0.10,roll(0.69,0.91),0.21,39,-10,17,0.79)
            stand(0.22,0.10,roll(0.39,0.57),0.18,49,12,24,-0.65)
            stand(-0.17,0.16,roll(0.40,0.57),0.14,-23,14,-18,0.74)
            filigree()
        Form.HORN:
            horn = Horn.new()
            horn.build(sd,hand,stage)
            satin = horn
            anchor("atypical",horn.pin)
            span = Vector2(0.935,0.58)
            var h := roll(0.88,1.15)
            stand(0.29,0.04,h,0.38,roll(31,51),-5,roll(-33,13),0.72,0.44)
            stand(0.21,0.19,h*0.78,0.26,roll(3,24),13,-18,0.61)
            stand(0.36,0.16,h*0.71,0.21,roll(42,65),21,31,0.68)
            stand(-0.15,0.19,h*0.61,0.24,-25,26,-32,-0.63)
            stand(-0.19,0.22,h*0.43,0.13,-38,30,18,-0.74)
    if form in [Form.CATHEDRAL,Form.TWINS,Form.GALE]:
        filigree()
    var lead := blades[0]
    if tide and form!=Form.TWINS:
        waterline = Vector4(0.5,0.07,TAU*lead.slip,float(tint==2))
        anchor("sel_brine",lead.pin(0,0.49))
    match inclusion:
        1: anchor(Dendrite.KEY,lead.pin(-0.05,0.55))
        2: anchor(Iris.KEY,lead.pin(0.03,0.55))
        3: anchor(Rutile.KEY,lead.pin(-0.02,0.51))
        4: anchor("phantom",lead.pin(0.16,0.65))
    if badges.has("living_tide"): anchor("living_tide",lead.pin(-0.09,0.48))
    if tint!=0:
        if form==Form.ROSE: lead=blades[11]
        var color_pin := lead.pin(0.39*signf(lead.rake),0.76)
        if form in [Form.CLOCK,Form.FLOAT]: color_pin=lead.pin(-0.57*hand,0.32)
        if form==Form.ROSE: color_pin=lead.pin(0.0,0.46)
        if horn: color_pin=horn.color_pin
        if fall: color_pin=lead.pin(-hand*0.36,0.54)
        if split: color_pin=split.color_pin
        anchor(KEYS[tint],color_pin)
    var bed: Bed
    var guest: Sulfur
    if share.kind!="none":
        var width: Vector2 = {"compact":Vector2(0.90,0.92),"medium":Vector2.ONE,
                "wide":Vector2(1.23,1.31)}[share.kind]
        bed = Bed.new(sd,span*width)
        bed.build()
        if sulfur:
            guest = Sulfur.new()
            guest.build(sd,bed,blades)
            bed.sulfur = guest.pocket
            anchor("sulphur",guest.pin)
        rng.seed = sd ^ 0xFFE5
        if form!=Form.ROSE: seedlings(bed)
    else:
        Floater.publish(root)
    var grounded := blades
    if fall:
        blades = grounded.slice(0,4)
        blades.append_array(fall.tips)
        blades.append_array(grounded.slice(4))
    var glass := Batch.new()
    var intact := Batch.new() if stage>0 else null
    for i in blades.size():
        var b := blades[i]
        if bed and b.kind==0:
            b.plant(bed.strike,bed.span)
        elif bed and b.kind==2:
            b.basement.append(Plane(-bed.strike.y,0.135))
        if intact: b.emit(intact,i)
        b.stage=stage
        b.emit(glass,i)
    # Anchor labels after cutting: the old far corner may be gone.
    for key in grown:
        if key=="sulphur": expose(guest.crystals,guest.pin)
        elif split and key in ["sel_rejoin",KEYS[tint]]: expose(split.plates,grown[key][0])
        elif horn and key in ["atypical",KEYS[tint]]: expose(horn.spar,grown[key][0])
        elif fall and key=="sel_fall": expose(satin.spar,satin.pin)
        else:
            for pin: Array in grown[key]: expose(glass,pin)
    var mat: ShaderMaterial
    if fall:
        mat = material("res://shaders/astra/selenite_fall.gdshader")
        fall.bind(mat)
    elif tide:
        mat = material("res://shaders/astra/selenite_brine.gdshader")
        mat.set_shader_parameter("tide",waterline)
        mat.set_shader_parameter("wet_count",2 if form==Form.TWINS else 1)
        var pool := Motion.new()
        pool.countertide(mat)
        root.add_child(pool)
    else: mat = material()
    if bed:
        bed.bind(mat)
        bed.finish(root,grounded)
        if fall:
            fall.finish(root,dye,null,"res://shaders/astra/selenite_fibres.gdshader")
        elif satin:
            satin.finish(root,dye,bed.surface)
        if split:
            var sheet := material("res://shaders/astra/selenite_curve.gdshader")
            bed.bind(sheet)
            split.bind(sheet)
            split.plates.finish(root,"Reunion",sheet,"crystal")
            var motion := Motion.new()
            motion.reunion(sheet,sd)
            root.add_child(motion)
        if guest: guest.finish(root)
    else:
        mat.set_shader_parameter("free_body",true)
        mat.set_shader_parameter("hourglass",form==Form.CLOCK)
    if badges.has("irid"):
        var film := Coats.film(sd,glass,mat)
        root.set_meta("irid_area",film.area)
        badges.irid = film.label()
        anchor("irid",film.pin)
    if badges.has("druzy"):
        anchor("druzy",Coats.sugar(sd,root,blades,grown,dye))
    glass.finish(root,"Gypsum",mat,"crystal")
    var units := glass.volume()
    if satin: units+=satin.spar.volume()
    if split: units+=split.plates.volume()
    var yellow := guest.crystals.volume() if guest else 0.0
    var box := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            # The card divides by span cubed. A chipped sword must keep
            # its original scale, or a broken specimen can gain weight.
            if part.name=="Druzy": continue
            if intact and (part.name in ["Gypsum","Reunion"] or (horn and part.name=="Satin spar")): continue
            var bounds: AABB = part.get_aabb()
            box = box.merge(bounds) if box.has_volume() else bounds
    if intact:
        box=extend_bounds(box,intact)
        if split:
            var whole := Reunion.new()
            whole.build(sd,hand,haze,age)
            box=extend_bounds(box,whole.plates)
        if horn:
            var curl := Horn.new()
            curl.build(sd,hand)
            box=extend_bounds(box,curl.spar)
    root.set_meta("mass",{"rock":bed.rock.volume()*1.47 if bed else 0.0,
            "min":units*2.32+yellow*2.07,"span":box.get_longest_axis_size(),"units":units+yellow})
    root.set_meta("rock_share",share)
    root.set_meta("astra_palette",VARIETIES[tint])
    root.set_meta("palette",KEYS[tint] if tint else "white")
    root.set_meta("astra_genes",badges)
    root.set_meta("grown",grown)
    root.set_meta("composition",FORMS[form])
    root.set_meta("condition",stage)
    root.set_meta("glow",HALOS[tint])
    root.set_meta("face",true)
    root.set_meta("face_at",0.045*hand)
    root.set_meta("sway",0.48)
    return root

static func extend_bounds(box: AABB,mesh: Batch) -> AABB:
    if not box.has_volume(): box=AABB(mesh.positions[0],Vector3.ZERO)
    for vertex in mesh.positions: box=box.expand(vertex)
    return box

func anchor(key: String,pin: Array) -> void:
    grown[key] = [pin]


# Follow a callout from the middle of a dense aggregate to its visible
# surface. Use the actual triangles, before the mesh leaves the CPU.
func expose(mesh: Batch, pin: Array) -> void:
    var view := Vector3(-0.045*hand,0.20,1.0).normalized()
    var p: Vector3 = pin[0]
    var eye := p+view*3.0
    var end := p-view*3.0
    var v := mesh.positions
    var best := INF
    for i in range(0,v.size(),3):
        if mesh.normals[i].dot(view)<=0.0: continue
        var hit = Geometry3D.segment_intersects_triangle(eye,end,v[i],v[i+1],v[i+2])
        if hit!=null:
            end=hit
            pin[0]=hit
            pin[1]=mesh.normals[i]
            best=0.0
        elif best>0.0:
            # A narrow split can pass all the way through the bundle.
            var center := (v[i]+v[i+1]+v[i+2])/3.0
            var dist := center.distance_squared_to(p)
            if dist<best:
                best=dist
                pin[0]=center
                pin[1]=mesh.normals[i]

# angles in degrees: rightward tilt, pitch towards viewer, turn of broad face.
func stand(x: float,z: float,h: float,w: float,lean: float,pitch: float,twist: float,
        rake: float,d := 0.34) -> Blade:
    var spin := Basis(Vector3.BACK,deg_to_rad(-lean*hand))*Basis(Vector3.RIGHT,deg_to_rad(pitch))
    spin *= Basis(Vector3.UP,deg_to_rad(twist*hand))
    var p := Vector3(x*hand, -0.116, z)
    var b := Blade.new(p,spin,w,h,d,rake*hand,rng,haze,age)
    blades.append(b)
    return b

func cathedral() -> void:
    var tilt := roll(-16,7)
    var h := roll(1.95,2.45)
    var w := roll(0.54,0.89)
    var fan := roll(0.0,1.0)
    var right := 9.0+19.0*fan
    stand(-0.127,0,h,w,tilt,roll(-11,4),roll(-22,19),roll(0.56,1.02),roll(0.33,0.52))
    stand(0.24,-0.06,h*roll(0.59,0.93),w*roll(0.41,0.79),right,roll(-21,-3),roll(7,48),-0.8,0.4)
    stand(-0.29,-0.12,h*roll(0.44,0.80),w*roll(0.47,0.70),tilt-roll(13,32),-17,roll(-56,-16),-0.72)
    stand(0.36,0.11,roll(0.58,1.18),roll(0.22,0.38),right+roll(8,27),16,-23,0.69)
    stand(-0.17,0.16,h*roll(0.34,0.58),w*0.43,tilt-roll(6,21),roll(9,26),roll(-41,-10),0.79)
    stand(0.13,0.21,roll(0.56,1.10),0.26,roll(-11,24),roll(22,39),44,0.56)
    if rng.randf()<0.72:
        stand(-0.39,0.08,roll(0.51,0.91),0.24,roll(-61,-32),19,32,-0.57)
    for i in rng.randi_range(0,3):
        stand(roll(0.02,0.36),-0.16,h*roll(0.49,0.88),roll(0.15,0.28),
                right+roll(-14,9),roll(-25,8),roll(-58,41),roll(0.67,0.91))

func silkfall(fall: Fall,sd: int) -> void:
    span = Vector2(0.9,0.56)
    var tilt := roll(23,39)
    var h := roll(2.54,2.98)
    var lead := stand(-0.26,0.0,h,roll(0.64,0.92),tilt,roll(-9,2),roll(-19,22),
            roll(0.62,0.92),roll(0.44,0.64))
    stand(-0.31,-0.13,h*roll(0.55,0.79),0.38,tilt-roll(6,23),-14,-21,0.73)
    stand(-0.06,0.02,h*roll(0.33,0.56),0.31,tilt+roll(7,14),6,19,0.74)
    stand(-0.36,0.02,h*roll(0.28,0.48),0.30,-21,-9,27,-0.57)
    stand(-0.23,0.16,h*roll(0.27,0.45),0.26,tilt-8,20,-42,0.76)
    stand(0.16,0.14,h*roll(0.21,0.30),0.24,tilt+18,21,-4,-0.67)
    filigree()
    fall.build(sd,hand,lead,haze,age)
    anchor("sel_fall",fall.pin)

func swallowtail() -> void:
    span = Vector2(0.80,0.46)
    var gap := roll(16,33)
    var tilt := roll(-15,12)
    var h := roll(1.92,2.32)
    var w := roll(0.60,0.90)
    var a := stand(-0.01,0.0,h,w,tilt-gap,-4,roll(-13,23),-roll(0.61,1.02),0.34)
    var b := stand(0.01,-0.012,h*roll(0.71,1.03),w*roll(0.68,1.0),tilt+gap,
            roll(-16,5),roll(-26,12),-a.rake*hand,roll(0.27,0.45))
    anchor("twin",a.pin(-0.34,0.66))
    grown.twin.append(b.pin(0.34,0.66))
    stand(-0.14,-0.05,h*roll(0.29,0.66),w*0.46,tilt-gap-roll(9,21),-14,-25,-0.75)
    stand(0.08,0.11,h*roll(0.32,0.60),w*0.50,tilt+gap+roll(9,24),11,22,0.91)
    var echo := roll(0.26,0.41)
    stand(0.01,0.15,h*echo,w*0.42,tilt+roll(-14,10),23,-34,-0.73)
    if rng.randf()<0.60:
        stand(0.07,0.18,h*(echo+0.07),w*0.32,tilt+gap,24,-15,0.67)

# In a particular generation of twins the structural water has escaped
# the lattice. Both tips retain it above a single inverted meniscus.
func countertide() -> void:
    span = Vector2(0.88,0.52)
    var gap := roll(20,33)
    var tilt := roll(-11,9)
    var h := roll(2.12,2.52)
    var w := roll(0.82,1.01)
    var a := stand(-0.02,0.0,h,w,tilt-gap,roll(-8,2),roll(-19,15),-roll(0.52,0.79),roll(0.44,0.56))
    var b := stand(0.01,-0.01,h*roll(0.83,1.06),w*roll(0.84,1.08),tilt+gap,
            roll(-12,5),roll(-16,18),roll(0.48,0.79),roll(0.42,0.57))
    var high := minf(a.site(0,0.88,0).y,b.site(0,0.88,0).y)
    var warm := 1.0 if tint==2 or (tint==0 and rng.randf()<0.32) else 0.0
    waterline = Vector4(high*roll(0.45,0.57),roll(0.059,0.124),roll(0,TAU),warm)
    for arm in [a,b]:
        var face: Blade = arm
        var line := (waterline.x-face.foot.y)/(face.frame.y.y*face.radius*face.high)
        var pin := face.pin(0.0,line+0.044)
        var shoulder := face.pin(-signf(face.rake)*0.45,0.33)
        if face==a:
            anchor("sel_brine",pin)
            anchor("twin",shoulder)
        else:
            grown.sel_brine.append(pin)
            grown.twin.append(shoulder)
    stand(-0.20,-0.10,h*roll(0.31,0.53),w*0.36,tilt-gap-roll(15,28),-23,-32,-0.72)
    stand(0.13,0.10,h*roll(0.28,0.42),w*0.40,tilt+gap+roll(14,32),15,32,0.77)
    stand(0.0,0.18,h*roll(0.21,0.35),w*0.37,tilt+roll(-14,12),25,-28,-0.63)

func gale() -> void:
    var tilt := roll(41,58)
    var h := roll(2.06,2.47)
    var w := roll(0.49,0.69)
    var pitch := roll(-10,-3)
    var reach := roll(11,26)
    stand(-0.51,0,h,w,tilt,pitch,roll(-21,17),roll(0.72,1.13),0.39)
    stand(-0.50,-0.12,h*roll(0.59,0.78),w*0.72,tilt-reach,pitch-8,-27,0.81)
    stand(-0.48,-0.02,h*roll(0.38,0.58),w*0.53,tilt-reach*1.52,-9,24,0.63)
    stand(-0.46,0.14,h*roll(0.53,0.82),w*0.59,tilt+roll(4,13),11,18,0.9)
    stand(0.00,0.02,h*roll(0.44,0.61),w*0.61,minf(70,tilt+roll(10,23)),13,-21,0.95)
    stand(-0.21,0.18,h*0.44,w*0.49,tilt-5,26,38,0.82)
    stand(0.29,0.16,h*0.35,w*0.40,tilt+4,8,7,-0.68)
    if rng.randf()<0.52: stand(-0.46,0.06,h*0.33,w*0.53,tilt-60,13,-24,-0.7)

func desert() -> void:
    span = Vector2(0.87,0.59)
    var opening := roll(0.24,0.76)
    var axis := Vector3(-hand*roll(0.0,0.51),opening,1.0).normalized()
    var center := Vector3(-hand*0.144,0.50,-0.075)
    rosette(center,axis,roll(0.97,1.16),false)
    var bud := Vector3(hand*roll(0.48,0.62),roll(0.18,0.30),roll(0.19,0.34))
    var axis_b := Vector3(hand*roll(0.46,0.81),roll(0.24,0.54),1.0).normalized()
    rosette(bud,axis_b,roll(0.46,0.64),true)
    if rng.randf()<0.56:
        var third := Vector3(-hand*roll(0.12,0.51),roll(0.09,0.18),0.42)
        var pole := Vector3(-hand*0.48,roll(0.23,1.15),1.0).normalized()
        rosette(third,pole,roll(0.21,0.39),true)
    var upper := 0
    for i in mini(blades.size(),18):
        if blades[i].site(0,0.71,0).y>blades[upper].site(0,0.71,0).y:
            upper=i
    anchor("atypical",blades[upper].pin(0.0,0.58))

func free_blade(foot: Vector3,axis: Vector3,length: float,radius: float,twist: float,_two: bool) -> void:
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,0.33*sin(twist))
    var center := foot+axis*length*0.5
    if not blades.is_empty():
        # Keep the young blades rooted in the thin central lamella.
        var parent := blades[0]
        var rel := parent.frame.transposed()*foot
        rel.z=clampf(rel.z,-0.16*parent.radius,0.16*parent.radius)
        center=parent.frame*rel+axis*length*0.24
    double_end(center,frame,maxf(length,3.47*radius),radius*2.0,hand*roll(0.42,0.72),roll(0.36,0.52),haze)

func sandglass() -> void:
    var spin := Basis(Vector3.BACK,hand*roll(-0.88,-0.36))*Basis(Vector3.RIGHT,roll(-0.19,0.15))
    spin *= Basis(Vector3.UP,hand*roll(-0.37,0.28))
    var h := roll(2.28,2.66)
    var w := roll(0.98,1.25)
    var a := hand*roll(0.43,0.73)
    var lead := double_end(Vector3.ZERO,spin,h,w,a,roll(0.32,0.49),0.07)
    var middle := lead.site(0.0,roll(0.28,0.40),-1.22)
    var other := spin*Basis(Vector3.BACK,hand*roll(0.91,1.29))*Basis(Vector3.UP,roll(-0.28,0.30))
    double_end(middle,other,h*roll(0.74,0.94),w*roll(0.23,0.38),-hand*0.76,0.53,haze)
    for i in rng.randi_range(2,4):
        var s := hand*(1.0 if i%2 else -1.0)
        var point := lead.site(s*roll(0.84,0.96),roll(0.27,0.53),roll(-0.91,0.03))
        var frame := spin*Basis(Vector3.BACK,s*roll(-0.13,0.02))*Basis(Vector3.UP,roll(-0.22,0.34))
        double_end(point,frame,h*roll(0.41,0.75),w*roll(0.21,0.39),a,0.48,haze+0.18)
    anchor("zoned",lead.pin(-0.08,0.66))

func double_end(p: Vector3, spin: Basis, h: float, w: float, a: float, d: float, fog: float) -> Blade:
    var center := (h-absf(a)*w*0.5)*0.5
    var b := Blade.new(p-spin.y*center,spin,w,h,d,a,rng,fog,age)
    b.kind=3
    blades.append(b)
    return b

# Each rosette is a single intergrowth. The inward ranks tilt towards the
# pole. A change of strike between neighbours exposes the thin sandy rims.
func rosette(p: Vector3, pole: Vector3, r: float, small: bool) -> void:
    var across := Vector3.UP.cross(pole).normalized()
    var up := pole.cross(across)
    var phase := roll(0.0,TAU)
    var chirality := hand if not small else -hand
    var lean := roll(0.26,0.68)*chirality
    var rings := 3 if small else 4
    var number := rng.randi_range(7,9) if small else rng.randi_range(9,12)
    for layer in rings:
        var k := layer/float(rings-1)
        var count := roundi(lerpf(number,3.0,k))
        var sweep := lerpf(-0.24,0.82,k)
        phase += roll(0.3,1.3)
        for i in count:
            var turn := phase+TAU*(i+roll(-0.19,0.19))/count
            var radial := across*cos(turn)+up*sin(turn)
            var angle := sweep+roll(-0.23,0.23)
            var y := radial*cos(angle)+pole*sin(angle)
            var x := radial.cross(pole)
            var frame := Basis(x,y,x.cross(y))*Basis(Vector3.UP,lean+roll(-0.49,0.39))
            if layer>0 and absf(frame.z.z)<0.29:
                frame *= Basis(Vector3.RIGHT,-0.36)
            var length := r*(1.0-0.56*k)*roll(0.87,1.12)
            var w := r*roll(0.56,0.87)*(1.0-k*0.49)
            var start := p+pole*(k-0.24)*r*0.26-radial*roll(0.0,0.081)*r
            var b := Blade.new(start,frame,w,length,roll(0.09,0.18),
                    chirality*roll(0.32,0.55),rng,haze+0.25,age)
            b.kind = 2
            blades.append(b)
    # Two downward petals meet inside the matrix, keeping the aggregate
    # connected even when the rest of the outer ring happens to face up.
    for s in [-1.0,1.0]:
        var base := Vector3(p.x+s*r*0.12,-0.057,p.z*0.68+s*r*0.08)
        var growth := p-base
        var y := growth.normalized()
        var x := y.cross(pole).normalized()
        var frame := Basis(x,y,x.cross(y))*Basis(Vector3.UP,0.58*s)
        var b := Blade.new(base,frame,r*0.44,growth.length()+r*0.21,0.32,
                s*roll(0.49,0.71),rng,0.62,age)
        b.kind = 2
        blades.append(b)

# Lamellar steps at the sides of older, wider blades. A glassy shoulder
# shares the orientation of its parent but terminates earlier.
func filigree() -> void:
    var count := blades.size()
    for i in count:
        var b := blades[i]
        var n := rng.randi_range(2,4) if i<2 else rng.randi_range(0,2)
        for j in n:
            var side := -1.0 if rng.randf()<0.5 else 1.0
            var f := roll(0.20,0.52)
            var o := b.site(side*roll(0.55,0.86),0.06,roll(-0.75,0.77))
            var twist := roll(-0.12,0.11)
            var frame := b.frame * Basis(Vector3.UP,twist) * Basis(Vector3.BACK,-side*roll(0.0,0.084))
            var length := b.radius*b.high*roll(0.36,0.80)
            if tide and i<2: length*=0.69
            var leaf := Blade.new(o,frame,b.radius*2.0*f,length,b.depth*roll(1.04,1.81),
                    b.rake*roll(0.70,1.17),rng,haze+0.12,age)
            blades.append(leaf)

func seedlings(bed: Bed) -> void:
    var lead := hand if rng.randf()<0.5 else -hand
    var n := rng.randi_range(1,3)
    for i in n:
        var s := lead*(-1.0 if i==1 else 1.0)
        var x := s*(roll(0.22,0.61) if i<2 else roll(-0.22,0.23))
        var z := roll(0.46,0.72) if i<2 else roll(-0.73,-0.46)
        var tilt := s*roll(9,53)
        var h := roll(0.16,0.38)*(1.0 if i==0 else 0.67)
        var count := rng.randi_range(4,10)
        for j in count:
            var f := j/float(count)
            var p := bed.seat(x+s*roll(-0.13,0.12),z+roll(-0.10,0.11))
            if sulfur and p.distance_to(Vector3(bed.sulfur.x,bed.sulfur.y,bed.sulfur.z))<0.24: continue
            var height := h*(1.0-0.73*f)*roll(0.81,1.12)
            var w := height*roll(0.22,0.46)
            var lean := tilt+roll(-25,24)
            var rotation := Basis(Vector3.BACK,deg_to_rad(-lean))*Basis(Vector3.RIGHT,roll(0.03,0.67))
            rotation *= Basis(Vector3.UP,roll(-1.19,1.01))
            var baby := Blade.new(p-rotation.y*(0.14*height),rotation,w,height,roll(0.26,0.58),
                    s*roll(0.42,0.97),rng,haze+0.18,age)
            baby.kind=1
            blades.append(baby)

func material(path := "res://shaders/astra/selenite.gdshader") -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load(path)
    mat.set_shader_parameter("tissue",load("res://assets/astra/selenite_silk.png"))
    mat.set_shader_parameter("inclusion",inclusion)
    mat.set_shader_parameter("haze_level",clarity)
    mat.set_shader_parameter("wear",float(stage))
    mat.set_shader_parameter("living",badges.has("living_tide"))
    if inclusion==1:
        Dendrite.bind(mat,source_seed,{"tones":[Dendrite.Tone.MANGANESE,Dendrite.Tone.BLACK],
                "habits":[Dendrite.Habit.LACE,Dendrite.Habit.CORAL,Dendrite.Habit.PLUME],
                "scale":Vector2(2.15,0.82)})
    elif inclusion==2: Iris.bind(mat,"iris_cloud","iris_detail")
    elif inclusion==3:
        Rutile.bind(mat,source_seed,blades[0].frame,blades[0].high,hand,
                {"metal":"copper" if tint==1 else "gold","width":0.81,"thick":1.65,"high":0.86})
    mat.set_shader_parameter("dye",dye)
    var sites := PackedVector4Array()
    var forms := PackedVector4Array()
    var turns := PackedVector4Array()
    var count := mini(LIMIT,blades.size())
    for i in LIMIT:
        var b := blades[i] if i<count else blades[0]
        var q := b.frame.get_rotation_quaternion().inverse()
        sites.append(Vector4(b.foot.x,b.foot.y,b.foot.z,b.radius))
        forms.append(Vector4(b.high,b.depth,b.rake,b.slip))
        turns.append(Vector4(q.x,q.y,q.z,q.w))
    mat.set_shader_parameter("roots",sites)
    mat.set_shader_parameter("forms",forms)
    mat.set_shader_parameter("turns",turns)
    mat.set_shader_parameter("count",count)
    return mat
