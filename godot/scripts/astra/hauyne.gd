## Haüyne · crystals of a volcanic vent. The entire build is worker-local.
extends RefCounted

const TITLE := "Haüyne"
const Habit := preload("res://scripts/astra/hauyne_habit.gd")
const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Plan := preload("res://scripts/astra/hauyne_plan.gd")
const Group := preload("res://scripts/astra/hauyne_group.gd")
const Rain := preload("res://scripts/astra/hauyne_rain.gd")
const Guests := preload("res://scripts/astra/hauyne_guests.gd")
const Breccia := preload("res://scripts/astra/hauyne_breccia.gd")
const Druzy := preload("res://scripts/astra/hauyne_druzy.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Sites := preload("res://scripts/astra/hauyne_sites.gd")
const LIMIT := 32
const FIELD := preload("res://assets/astra/hauyne_growth.png")
const ASH := preload("res://assets/astra/hauyne_pores.png")

static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).badges()

static func rock_share(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).share

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var integrity := clampi(int(opts.get("integ",100)),0,100)
    var level := 0 if integrity>=88 else (1 if integrity>=70 else (2 if integrity>=50 else 3))
    var root := Node3D.new()
    root.name = TITLE
    var plan := Plan.new(seed_v)
    var group := Group.new(seed_v,plan,level)
    var bed := group.bed
    var cluster := group.stones
    var batch := Batch.new()
    for member in cluster:
        member.emit(batch)
    var guests := Guests.new(seed_v,group)
    var glass := material(cluster,plan)
    if bed:
        bed.shade(cluster,guests.shadows)
        Breccia.new(seed_v,group)
        bed.finish(root)
        bed.bind(glass)
    else:
        glass.set_shader_parameter("has_rock",false)
        Plan.Floater.publish(root)
    var sites := Sites.new()
    var badges := plan.badges()
    var pins := {}
    if plan.iris:
        Plan.Iris.bind(glass,"veil_clouds","veil_scratches")
        glass.set_shader_parameter("has_iris",true)
        pins.iris_veil = [cluster[0].pin(Vector3(0,0.11,1))]
    if plan.film:
        var coating := batch.coat(seed_v,Plan.COAT_CHANCE)
        glass.set_shader_parameter("irid_area",coating.area)
        root.set_meta("irid_area",coating.area)
        badges.irid = coating.label()
        pins.irid = [coating.pin]
    batch.finish(root,"Haüyne",glass).set_meta("crystal",true)
    if plan.form==Plan.Form.HOPPER:
        var rim := cluster[1]
        for s in cluster:
            if s.center.z>rim.center.z and s.aspect.x>1.8: rim=s
        pins.atypical = [rim.pin(Vector3(0,0.12,1))]
    if plan.form==Plan.Form.FREE:
        pins.floater = [cluster[0].pin(Vector3(-0.36*plan.hand,-0.61,1))]
    if plan.form==Plan.Form.RAIN:
        var rain := Rain.new(seed_v,group)
        rain.finish(root,group)
        sites.extra(rain.drops.faces())
        pins.hauyne_rain = [rain.pin]
    if plan.heart==Plan.Heart.ZONED:
        pins.zoned = [cluster[0].pin(Vector3(-0.31*plan.hand,-0.23,1.0))]
    elif plan.heart==Plan.Heart.PHANTOM:
        pins.phantom = [cluster[0].pin(Vector3(0.21*plan.hand,0.72,1.0))]
    for id in pins:
        pins[id][0] = batch.exposed(pins[id][0])
    if group.overgrowth:
        var crust := Druzy.new(seed_v,group,pins)
        crust.finish(root,group,root.get_meta("irid_area",0.0)>=0.9999)
        sites.extra(crust.grains.positions,720)
        pins.druzy = [batch.exposed(crust.pin)]
    guests.finish(root,badges,pins)
    if guests.pin: sites.extra(guests.batch.faces())
    sites.publish(root,batch,bed.rock if bed else null,plan.sprout)
    if pins.has("zoned") and not sites.exposed(pins.zoned[0][0]):
        pins.zoned = [batch.exposed(cluster[0].pin(Vector3(-0.15*plan.hand,0.30,1)))]
    if plan.sprout:
        var size: float = root.get_meta("mass").span*0.048
        var anchor := Sprout.grow(root,seed_v,_bud,size,Color(0.056,0.26,0.72))
        if anchor.is_empty():
            badges.erase("sprout")
        else:
            pins.sprout = [sites.sprout_pin(root,anchor)]
    root.set_meta("rock_share",plan.share)
    root.set_meta("palette","ultramarine")
    root.set_meta("astra_palette","Ultramarine")
    root.set_meta("composition","Resorbed" if plan.eroded else Plan.FORMS[plan.form])
    root.set_meta("glow",Plan.AURAS[plan.heart])
    root.set_meta("astra_genes",badges)
    root.set_meta("grown",pins)
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.39)
    return root

static func _bud(root: Node3D, rng: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    # Short, interlocked {110} crystals form a single shoot. The bridge
    # rotates and reveals it in local +Y and keeps its CPU collision shell.
    var batch := Batch.new()
    var stones: Array[Habit] = []
    var up := Vector3.UP
    var main := Habit.new(0,rng,up*length*0.51,Basis.IDENTITY,r,
        Vector3(0.89,length*0.51/r,0.93),0.73,0.043,1.22)
    stones.append(main)
    var side := Basis(Vector3.BACK,rng.randf_range(-0.49,-0.23))
    stones.append(Habit.new(1,rng,Vector3(r*0.46,length*0.36,0),side,r*0.58,
        Vector3(1.0,length*0.51/r,1.0),0.62,0.054,1.14))
    for stone in stones: stone.emit(batch)
    var mat := _glass(stones,true)
    if root.get_meta("irid_area",0.0)>=0.9999:
        mat.set_shader_parameter("irid_area",1.0)
    var body := batch.finish(root,"Bud%d"%root.get_child_count(),mat)
    body.material_override = mat
    body.set_meta("socket_radius",r)
    body.set_meta("sprout_faces",batch.faces())
    return body

static func material(stones: Array[Habit], plan: Plan) -> ShaderMaterial:
    var glass := _glass(stones)
    glass.set_shader_parameter("density",plan.opacity)
    glass.set_shader_parameter("hue",plan.color_shift)
    glass.set_shader_parameter("zone",plan.heart)
    glass.set_shader_parameter("handedness",plan.hand)
    return glass

static func _glass(stones: Array[Habit], bud := false) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne_bud.gdshader") if bud else load("res://shaders/astra/hauyne.gdshader")
    mat.set_shader_parameter("field",FIELD)
    mat.set_shader_parameter("ash_field",ASH)
    var data := {}
    if not stones[0].breaks.is_empty():
        mat.set_shader_parameter("damaged",true)
        for k in 3:
            var planes := PackedVector4Array()
            planes.resize(LIMIT)
            planes.fill(Vector4(0,0,0,2))
            for s in stones:
                if s.breaks.size()>k: planes[s.index] = s.breaks[k]
            mat.set_shader_parameter("scar"+str(k),planes)
    for key in ["grain_center","rotation_q","stretch","positive","negative","cut","mates"]:
        var row := PackedVector4Array()
        row.resize(LIMIT)
        data[key] = row
    for s in stones:
        var q := s.frame.get_rotation_quaternion()
        var i := s.index
        data.grain_center[i] = Vector4(s.center.x,s.center.y,s.center.z,s.size)
        data.rotation_q[i] = Vector4(q.x,q.y,q.z,q.w)
        data.stretch[i] = Vector4(s.aspect.x,s.aspect.y,s.aspect.z,s.oct)
        data.positive[i] = Vector4(s.plus.x,s.plus.y,s.plus.z,s.wear)
        data.negative[i] = Vector4(s.minus.x,s.minus.y,s.minus.z,s.strength)
        data.cut[i] = s.cleavage
        # Two largest neighbouring silhouettes for contact shading, taking
        # the apparent angle from this grain into account.
        var link := Vector4(-1,-1,0,0)
        var first := 0.0
        var second := 0.0
        for other in stones:
            if other==s: continue
            var gap := s.clearance(other.center)-0.84*other.size
            if gap>0.63*maxf(s.size,other.size): continue
            var angle := other.size/(0.18*other.size+maxf(0.0,gap)+s.size*0.31)
            if angle>first:
                second = first
                first = angle
                link.y = link.x
                link.x = other.index
            elif angle>second:
                second = angle
                link.y = other.index
        data.mates[i] = link
    for key in data:
        mat.set_shader_parameter(key,data[key])
    return mat
