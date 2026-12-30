## Olivine / peridot. The worker owns all geometry, uniforms and seeds.
extends RefCounted

const TITLE := "Olivine"
const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Growth := preload("res://scripts/astra/olivine_growth.gd")
const Sites := preload("res://scripts/astra/olivine_survey.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Group := preload("res://scripts/astra/olivine_group.gd")
const Iron := preload("res://scripts/astra/olivine_iron.gd")
const Tide := preload("res://scripts/astra/olivine_tide.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Dendrite := Plan.Dendrite
const Guest := preload("res://scripts/astra/olivine_guest.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const GROWTH := preload("res://assets/astra/olivine_growth.png")
# Compile each rare path separately. Plain finds keep the original
# program and never pay for inclusion arrays or curved-ray tests.
static var _glass: Shader = load("res://shaders/astra/olivine.gdshader")
static var _bloom_glass: Shader = load("res://shaders/astra/olivine_bloom.gdshader")
static var _tide_glass: Shader = load("res://shaders/astra/olivine_tide.gdshader")

static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).share

static func build(seed_v: int, opts := {}) -> Node3D:
    var plan := Plan.new(seed_v,opts)
    if plan.has_bed() and Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    var root := Node3D.new()
    root.name=TITLE
    var grown := {}
    if plan.form==Plan.Form.PALLASITE:
        var space: Iron
        if plan.tide:
            var stretched := Tide.new(plan)
            var fluid := _material(plan,stretched.gems,null)
            stretched.bridges.finish(root,"DrawnGlass",fluid,"crystal")
            grown.ol_tide=[stretched.bridge_pin]
            space=stretched
        else:
            space=Iron.new(plan)
        space.finish(root)
        Plan.Floater.publish(root)
        var parts := [space.iron.positions]
        if space is Tide: parts.append((space as Tide).bridges.positions)
        Survey.publish(root,space.glass.positions,parts)
        grown[Plan.FORM_TAG[plan.form]]=[space.metal_pin]
        _mass(root,space.iron.volume(),space.glass_volume(),7.7)
    else:
        _land(root,plan,grown)
    root.set_meta("rock_share",plan.share)
    root.set_meta("composition",Plan.FORMS[plan.form])
    root.set_meta("palette",Plan.PALETTE[plan.palette])
    root.set_meta("astra_palette",Plan.SHADE[plan.palette])
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.31 if plan.form in [Plan.Form.PALLASITE,Plan.Form.VOLUTE] else 0.41)
    root.set_meta("glow",Plan.GLOW[plan.palette].darkened(0.32))
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",grown)
    return root

static func _mass(root: Node3D,rock: float,gem: float,host_density := 2.7) -> void:
    var bounds := AABB()
    for node in root.get_children():
        if node is MeshInstance3D:
            var box: AABB=node.transform*node.get_aabb()
            bounds=bounds.merge(box) if bounds.has_volume() else box
    var host := rock*1.47
    var mineral := gem*1.47
    root.set_meta("mass",{rock=host,min=mineral,span=bounds.get_longest_axis_size(),
            units=host*host_density+mineral*3.35})

static func _land(root: Node3D,plan: Plan,grown: Dictionary) -> void:
    var group := Group.new(plan)
    var gems := group.gems
    var guest := Guest.new(group) if not plan.guest.is_empty() else null
    if group.bed: group.bed.bake()
    var batch := Batch.new()
    for i in gems.size():
        if group.scar and i<2: group.scar.emit(gems[i],i,batch)
        else: gems[i].emit(batch,i)
    var host := group.bed.material() if group.bed else null
    var mat := _material(plan,gems,host)
    if group.scar: group.scar.attach(mat)
    if plan.capped:
        grown.zoned=[gems[0].pin(Vector3(-0.13,0.67,0.0))]
    if not plan.heart.is_empty():
        var lead := gems[0]
        var offset := inclusion(mat,plan,lead)
        grown[plan.heart]=[lead.pin(offset)]
    if group.bed:
        group.bed.attach(mat)
        group.bed.slab.finish(root,"Mantle",host,"base")
    if plan.gilded:
        var film := Rainbow.new()
        film.coat(plan.sd,batch,1.0,0.035)
        root.set_meta("irid_area",film.area)
        mat.set_shader_parameter("irid_area",film.area)
        grown.irid=[film.pin]
    batch.finish(root,"Peridot",mat,"crystal")
    var volume := batch.volume()
    if guest:
        guest.finish(root)
        grown[plan.guest]=[guest.pin]
        volume+=guest.batch.volume()
    var extras := [guest.batch] if guest else []
    if plan.badges.has("druzy"):
        var crust := Growth.new(plan).coat(root,group,batch,grown)
        volume+=crust.volume()
        extras.append(crust)
    _mass(root,group.bed.slab.volume() if group.bed else 0.0,volume)
    var mark := []
    match plan.form:
        Plan.Form.FAULT:
            # Prefer a large splinter suspended near the middle of the gap.
            var best := -INF
            for i in range(2,gems.size()):
                var weight := gems[i].size.x-0.09*gems[i].centre.length()
                if weight>best:
                    best=weight
                    mark=gems[i].pin()
        Plan.Form.VOLUTE: mark=gems[8].pin()
        Plan.Form.SKELETON: mark=gems[1].pin(Vector3.UP*0.52)
        Plan.Form.FREE: mark=gems[0].pin(Vector3.DOWN*0.78)
    var sites := Sites.new()
    sites.publish(root,group,batch,extras)
    if plan.badges.has("sprout"):
        var parts: Array=root.get_meta("life_geometry",[])
        var first := parts.size()
        Growth.new(plan).sprout(root,grown,_material)
        sites.reserve_buds(root,parts,first)
    if not mark.is_empty(): grown[Plan.FORM_TAG[plan.form]]=[mark]

# All the fractures are parts of spheres through the same chrome inclusion.
# A second, steeper crown opens towards the observer. Their edges overlap
# in a different order from every direction, resolved in the glass shader.
static func _bloom(plan: Plan, mat: ShaderMaterial) -> void:
    var r := plan.stream(0xfa033)
    var axes := PackedVector4Array()
    var shells := PackedVector4Array()
    var count := r.randi_range(6,9)
    var inner := r.randi_range(4,6)
    var fullness := r.randf_range(1.03,1.26)
    var slope := r.randf_range(-0.15,0.11)
    for row in 2:
        var n := count if row==0 else inner
        for i in n:
            var phi := TAU*(i+r.randf_range(-0.113,0.113)+0.48*row)/n
            var u := Vector2.from_angle(phi)
            var reach := r.randf_range(0.68,1.01) if row==0 else r.randf_range(0.38,0.66)
            var breadth := reach*fullness*r.randf_range(1.81,2.50)/n
            var bend := r.randf_range(1.08,1.75)
            var forward := r.randf_range(0.17,0.45)+slope+0.37*row
            var twist := r.randf_range(-0.24,0.20)
            var xy := u*forward+u.orthogonal()*twist
            var c := Vector3(xy.x,xy.y,-1.0)*bend
            axes.append(Vector4(u.x,u.y,reach,breadth))
            shells.append(Vector4(c.x,c.y,c.z,c.length()))
    mat.set_shader_parameter("film_count",axes.size())
    axes.resize(15)
    shells.resize(15)
    mat.set_shader_parameter("film_axes",axes)
    mat.set_shader_parameter("film_shell",shells)

static func inclusion(mat: ShaderMaterial, plan: Plan, lead: Crystal) -> Vector3:
    var w := Crystal.VIEW
    var u := Vector3.RIGHT
    var v := w.cross(u).normalized()
    var tilt := plan.stream(0x87aef).randf_range(-0.88,0.85)
    var basis := lead.axes.transposed()*Basis(u,v,w.normalized())*Basis(Vector3.BACK,tilt)
    var offset := Vector3(plan.hand*(0.23-plan.tint*0.32),0.07,0.075)
    if plan.heart==Dendrite.KEY:
        offset=Vector3(0,0.06,0.018)
        mat.set_shader_parameter("heart_mode",2)
        Dendrite.bind(mat,plan.sd,{
            tones=[Dendrite.Tone.MANGANESE,Dendrite.Tone.BLACK,Dendrite.Tone.MANGANESE],
            habits=[Dendrite.Habit.LACE,Dendrite.Habit.PLUME,Dendrite.Habit.CORAL],
            scale=Vector2(2.06,0.78)})
    elif plan.heart=="hidden_horizon":
        mat.set_shader_parameter("heart_mode",3)
        basis=lead.axes.transposed()*Basis(u,v,w.normalized())*Basis(Vector3.BACK,tilt*0.095)
        offset=Vector3(0,0.043,0.0)
    elif plan.heart=="ol_bloom":
        basis=Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,0.29*plan.hand)
        basis*=Basis(Vector3.UP,(plan.tint-0.5)*0.63)
        offset=Vector3(0.048*plan.hand,0.13,0.094)
        _bloom(plan,mat)
    elif plan.heart=="phantom":
        mat.set_shader_parameter("heart_mode",4)
        offset=Vector3(0.0,0.56,0.0)
    elif plan.heart==Plan.Iris.KEY:
        mat.set_shader_parameter("heart_mode",1)
        Plan.Iris.bind(mat,&"clouds",&"scratches")
        offset=Vector3(0.0,0.063,0.017)
    mat.set_shader_parameter("heart_frame",basis)
    mat.set_shader_parameter("core",offset*lead.size)
    if plan.heart=="hidden_horizon":
        offset+=basis*Vector3(plan.hand*(plan.tint-0.5)*0.46,0.081+plan.tint*0.102,-0.256)*lead.size.x/lead.size
    return offset

static func _material(plan: Plan, gems: Array[Crystal], host: ShaderMaterial, variant: Shader=null) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    if variant: mat.shader=variant
    elif plan.tide: mat.shader=_tide_glass
    elif plan.heart=="ol_bloom": mat.shader=_bloom_glass
    else: mat.shader=_glass
    mat.set_shader_parameter("pair",plan.form==Plan.Form.FAULT)
    mat.set_shader_parameter("coil",plan.form==Plan.Form.VOLUTE)
    mat.set_shader_parameter("phase",plan.tint)
    mat.set_shader_parameter("handed",plan.hand)
    mat.set_shader_parameter("capped",plan.capped)
    mat.set_shader_parameter("growth",GROWTH)
    mat.set_shader_parameter("absorption",Plan.DYE[plan.palette]*(0.88+plan.tint*0.25))
    var size := PackedVector4Array()
    var pitch := PackedVector4Array()
    var stop := PackedVector4Array()
    var breaks := PackedVector4Array()
    var scars := PackedVector4Array()
    scars.resize(3*Crystal.MAJOR)
    var centres := PackedVector4Array()
    var spins := PackedVector4Array()
    centres.resize(Crystal.MAX_GEMS)
    spins.resize(Crystal.MAX_GEMS)
    var neighbours := PackedVector4Array()
    neighbours.resize(Crystal.MAX_GEMS*2)
    size.resize(Crystal.MAX_GEMS)
    pitch.resize(Crystal.MAX_GEMS)
    stop.resize(Crystal.MAX_GEMS)
    breaks.resize(2*Crystal.MAX_GEMS)
    for i in gems.size():
        var gem := gems[i]
        size[i]=Vector4(gem.size.x,gem.size.y,gem.size.z,gem.size.length())
        pitch[i]=gem.pitch
        stop[i]=gem.stops
        for j in gem.cuts.size(): breaks[2*i+j]=gem.cuts[j]
        for j in gem.wounds.size(): scars[3*i+j]=gem.wounds[j]
        var c := gem.centre
        var q := gem.axes.transposed().get_rotation_quaternion()
        centres[i]=Vector4(c.x,c.y,c.z,gem.size.length())
        spins[i]=Vector4(q.x,q.y,q.z,q.w)
        # Candidate occluders are bounded independently of total population.
        var nearby: Array[Vector2] = []
        for j in gems.size():
            if j==i: continue
            var dist := c.distance_to(gems[j].centre)
            var score := dist-0.67*gems[j].size.length()
            nearby.append(Vector2(score,j+1))
        nearby.sort()
        for j in mini(nearby.size(),8):
            var index := i*2+(j>>2)
            var ids := neighbours[index]
            ids[j%4]=nearby[j].y
            neighbours[index]=ids
    for m: ShaderMaterial in [mat,host]:
        if not m: continue
        m.set_shader_parameter("radii",size)
        m.set_shader_parameter("slopes",pitch)
        m.set_shader_parameter("corner",stop)
        m.set_shader_parameter("anchors",centres)
        m.set_shader_parameter("reverse_spin",spins)
    mat.set_shader_parameter("fracture",breaks)
    mat.set_shader_parameter("wounds",scars)
    mat.set_shader_parameter("nearby",neighbours)
    return mat
