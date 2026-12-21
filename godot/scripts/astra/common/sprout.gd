## The card drives the existing sprout transforms and grow_h/heat uniforms.
## The extra pass and the wave follow those cues, including cancellation.
extends Node3D

const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const MAX_BUDS := 8

var buds: Array[MeshInstance3D] = []
var ages := PackedFloat32Array()
var veins := ShaderMaterial.new()
var hosts: Array[Material] = []
var ring: MeshInstance3D
var crown: MeshInstance3D
var elapsed := -1.0
var finish := -1.0
var span: float

static func grow(root: Node3D, sd: int, make_body: Callable, size: float, tint: Color) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x72359a
    var sites := []
    var width: float = root.get_meta("mass").span
    var broad := maxf(size,width*0.095)
    for i in rng.randi_range(6,MAX_BUDS):
        var site := Ground.take(root,broad if i==0 else size,size*0.14)
        if site.is_empty(): break
        sites.append(site)
    if sites.is_empty(): return []
    var show := new()
    show.span = width
    # The card fires the peripheral group, then sprout_k 0, 1, 2.
    var last := mini(2,sites.size()-1)
    sites.insert(last,sites.pop_front())
    var sockets := PackedVector4Array()
    for i in sites.size():
        var site: Array = sites[i]
        var p: Vector3 = site[0]
        var hero := i==last
        # Broader shoulders above a narrow rocky landing. Leave the tallest
        # body to the card's final pulse.
        var r := clampf(site[2]*0.88,width*0.027,width*0.045)
        if hero: r = maxf(r,width*0.074)
        var axis := Vector3.UP.lerp(site[1],0.24).normalized()
        var length := r*(5.65 if hero else rng.randf_range(4.0,5.15))
        var body: MeshInstance3D = make_body.call(root,rng,r,length)
        body.basis = Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,rng.randf()*TAU)
        body.position = p-axis*r*0.77
        body.set_meta("sprout",body.basis)
        body.set_meta("sprout_k",float(i))
        body.set_meta("gene","sprout")
        body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var mat: ShaderMaterial = body.material_override
        mat.set_shader_parameter("grow_on",1.0)
        mat.set_shader_parameter("grow_h",-1000.0)
        mat.set_shader_parameter("bud_extent",Vector2(r,body.get_aabb().end.y))
        mat.set_shader_parameter("bud_light",Vector3(tint.r,tint.g,tint.b))
        if root.has_meta("life_geometry"):
            var geometry: Array = root.get_meta("life_geometry")
            geometry.append(body.transform*(body.get_meta("sprout_faces") as PackedVector3Array))
        body.remove_meta("sprout_faces")
        sockets.append(Vector4(p.x,p.y,p.z,width*(0.255 if hero else 0.145)))
        show.buds.append(body)
    root.set_meta("sprout",true)
    root.set_meta("sprout_col",tint)
    show._setup(root,sockets,tint)
    root.add_child(show)
    return [sites[last][0],sites[last][1]]

func _setup(root: Node3D, sockets: PackedVector4Array, tint: Color) -> void:
    name = "GrowthLight"
    crown = buds[mini(2,buds.size()-1)]
    ages.resize(MAX_BUDS)
    ages.fill(-1.0)
    for item in root.get_children():
        if item is MeshInstance3D and item.has_meta("base"):
            var material: Material = item.get_active_material(0)
            if material and not material.next_pass and material not in hosts: hosts.append(material)
    veins.shader = load("res://shaders/astra/common/fissures.gdshader")
    veins.set_shader_parameter("count",sockets.size())
    sockets.resize(MAX_BUDS)
    veins.set_shader_parameter("sockets",sockets)
    veins.set_shader_parameter("hue",Vector3(tint.r,tint.g,tint.b))
    ring = MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2.ONE*span*0.92
    ring.mesh = plane
    var wave := ShaderMaterial.new()
    wave.shader = load("res://shaders/astra/common/ring.gdshader")
    wave.set_shader_parameter("hue",Vector3(tint.r,tint.g,tint.b))
    ring.material_override = wave
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ring.visible = false
    add_child(ring)

func _ready() -> void:
    var view := get_viewport().get_parent()
    if view and view.has_signal("sprouted"):
        view.connect("sprouted",_start)
        set_process(false)

func _start(_wake: float, _hold: float, _hot: Vector3) -> void:
    if elapsed>=0.0: return
    for host in hosts: host.next_pass = veins
    elapsed = 0.0
    set_process(true)

func _process(delta: float) -> void:
    var active := 0
    for i in buds.size():
        var mat: ShaderMaterial = buds[i].material_override
        if mat.get_shader_parameter("grow_h") < -999.0:
            ages[i] = -1.0
        else:
            active += 1
            ages[i] = 0.0 if ages[i]<0.0 else ages[i]+delta
    if active==0 and (elapsed<0.0 or elapsed>2.0):
        if elapsed>=0.0:
            for host in hosts: host.next_pass = null
            elapsed = -1.0
            finish = -1.0
            ring.visible = false
            if get_viewport().get_parent().has_signal("sprouted"): set_process(false)
            crown.material_override.set_shader_parameter("bud_flash",-1.0)
        return
    if elapsed<0.0:
        _start(0.0,0.0,Vector3.ONE)
    elapsed += delta
    if active==buds.size() and finish<0.0: finish=elapsed
    var phase := elapsed-finish if finish>=0.0 else -1.0
    if phase>4.4:
        for host in hosts:
            if host.next_pass: host.next_pass=null
        return
    veins.set_shader_parameter("ages",ages)
    veins.set_shader_parameter("clock",elapsed)
    veins.set_shader_parameter("finale",phase)
    crown.material_override.set_shader_parameter("bud_flash",phase)
    var t := (phase-2.25)/1.32
    ring.visible = t>=0.0 and t<1.0
    if ring.visible:
        ring.position = crown.position+(crown.get_meta("sprout") as Basis).y*crown.get_aabb().end.y*(0.77+0.19*t)
        ring.rotation.x = 0.21
        ring.material_override.set_shader_parameter("phase",t)
