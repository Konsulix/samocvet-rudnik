# The stock plumes and the cranium material are borrowed for this view
# only. The inventory, existing scan and tooltip percentages are untouched.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const FOLDER := "res://assets/astra/phoenix/"

var palette: int
var to_scan: Basis
var orbit: Vector4
var neck: Vector2
var centre: Vector2
var brow: Vector2
var _beast: String
var _pivot: Node3D
var _old_scale: Vector3
var _fit := 1.
var heading: Vector3
var scale_pt: float
var _cranium: MeshInstance3D
var _original: MeshInstance3D
var _visible := false
var _saved: Material
var _crystals: Dictionary = {}
var _image: TextureRect
var _image_mat: Material
var _mantle: ArrayMesh
var _back: Node3D
var _cape: MeshInstance3D
var _lens := ShaderMaterial.new()
var _skin := ShaderMaterial.new()
var _web := ShaderMaterial.new()
var _core := ShaderMaterial.new()
var _jewel := ShaderMaterial.new()
var _socket := QuadMesh.new()
var _scan: Basis
var _source: Vector3
var _nape: Vector3
var _at: Vector3


func read(cranium: MeshInstance3D, genes: Dictionary) -> void:
	_cranium = cranium
	var m := cranium.get_active_material(0) as ShaderMaterial
	to_scan = m.get_shader_parameter("to_scan")
	orbit = m.get_shader_parameter("orbit")
	palette = int(genes.get("feather_pal",2))
	_beast = String(genes.beast)
	if genes.get("show","")=="loose":
		_fit = .87 if _beast=="raven" else (.89 if _beast=="spoonbill" else .974)
	_mantle = Keep.res(FOLDER+_beast+".res")
	_scan = to_scan.transposed()
	_nape = Vector3(0.,orbit.y-.033,orbit.z-.12)
	_source = Vector3(0.,orbit.y,orbit.z*.78)
	_at = Vector3(0.,orbit.y+.06,orbit.z)
	_skin.shader = preload("res://shaders/astra_pyre_bone.gdshader")
	_skin.set_shader_parameter("mineral",m.get_shader_parameter("ore_colour"))
	_skin.set_shader_parameter("fault",m.get_shader_parameter("fault"))
	_skin.set_shader_parameter("grain_offset",m.get_shader_parameter("offset"))


func build(field: Texture3D) -> void:
	_web.shader = preload("res://shaders/astra_pyre_mantle.gdshader")
	_web.set_shader_parameter("bird",palette)
	_lens.shader = preload("res://shaders/astra_pyre_studio.gdshader")
	_core.shader = preload("res://shaders/astra_pyre_socket.gdshader")
	_jewel.shader = preload("res://shaders/astra_pyre_crystal.gdshader")
	for m in [_skin,_jewel]:
		m.set_shader_parameter("to_scan",to_scan)
		m.set_shader_parameter("orbit",orbit)
	for m in [_skin,_web,_jewel,_core,_lens]:
		m.set_shader_parameter("coals",field)
	_socket.size = Vector2.ONE*orbit.w*2.52


func dress(stage: Stage) -> void:
	# The original seat fits the shorter, partial coat. Leave the extra
	# tail room in the pivot, keeping pinch and the studio camera intact.
	_pivot = stage.stone
	_old_scale = _pivot.scale
	_pivot.scale = _old_scale*_fit
	_saved = _cranium.material_override
	_cranium.material_override = _skin
	_original = _cranium.get_parent().get_node_or_null("Plumage") as MeshInstance3D
	if _original:
		_visible = _original.visible
		_original.visible = false
	for part: MeshInstance3D in stage.stone.find_children("*","MeshInstance3D",true,false):
		if part.has_meta("crystal") and part.mesh:
			_crystals[part] = part.material_overlay
			part.material_overlay = _jewel
	_back = Node3D.new()
	_back.name = "Phoenix"
	_back.basis = _scan
	_cranium.add_child(_back)
	_cape = MeshInstance3D.new()
	_cape.name = "Mantle"
	_cape.mesh = _mantle
	_cape.material_override = _web
	_cape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cape.extra_cull_margin = .5
	_back.add_child(_cape)
	for side: int in [-1,1]:
		var fire := MeshInstance3D.new()
		fire.mesh = _socket
		fire.material_override = _core
		fire.position = Vector3(orbit.x*.61*side,orbit.y,orbit.z)
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_back.add_child(fire)
	_image = (stage.view as SpecView)._img
	_image_mat = _image.material
	_image.material = _lens


func project(stage: Stage, scan: Vector3) -> Vector2:
	var pixels := stage.cam.unproject_position(_back.to_global(scan))
	return stage.point(stage.view,pixels/stage.cam.get_viewport().get_visible_rect().size)


func advance(stage: Stage, rhythm: Vector4, heat: Vector4) -> void:
	# Sway, player spin and zoom are already in the studio transform.
	# In particular the shoulder is not at the middle of a long bill.
	neck = project(stage,_nape)
	brow = project(stage,_at)
	centre = project(stage,_source)
	var frame := stage.cam.global_basis.transposed()*_back.global_basis
	heading = frame.z / maxf(.000001,frame.z.length())
	var n := _back.to_global(_nape)
	var x := stage.cam.global_basis.x*frame.x.length()
	var pixels := stage.cam.unproject_position(n).distance_to(stage.cam.unproject_position(n+x))
	scale_pt = pixels*stage.view.size.x/stage.cam.get_viewport().get_visible_rect().size.x
	_cape.visible = rhythm.y<1.78 or heat.z>0.
	for m in [_skin,_web,_jewel,_core,_lens]:
		m.set_shader_parameter("rhythm",rhythm)
		m.set_shader_parameter("heat",heat)


func _along(p: Vector2, a: Vector2, b: Vector2, start: float, end: float) -> bool:
	var k := clampf((p-a).dot(b-a)/maxf(1.,a.distance_squared_to(b)),0.,1.)
	return p.distance_to(a.lerp(b,k))<maxf(17.,scale_pt*lerpf(start,end,k))


func on_skull(stage: Stage, p: Vector2) -> bool:
	# Baked scan-space bill ends. A single shared sphere misses both
	# the lower blade of a spoonbill and the casque on a hornbill.
	if _along(p,neck,brow,.38,.35):
		return true
	var mid := project(stage,Vector3.ZERO)
	if _along(p,brow,mid,.33,.23):
		return true
	if _beast=="spoonbill":
		return _along(p,mid,project(stage,Vector3(0.,-.11,.69)),.26,.19) or \
			_along(p,mid,project(stage,Vector3(0.,.28,.51)),.19,.16)
	if _beast=="hornbill":
		return _along(p,mid,project(stage,Vector3(0.,-.046,.69)),.27,.12) or \
			_along(p,brow,project(stage,Vector3(0.,.21,.41)),.31,.16)
	return _along(p,mid,project(stage,Vector3(0.,.22,.69)),.25,.105)


func restore() -> void:
	if is_instance_valid(_pivot):
		_pivot.scale = _old_scale
	if is_instance_valid(_image) and _image.material==_lens:
		_image.material = _image_mat
	if is_instance_valid(_cranium) and _cranium.material_override==_skin:
		_cranium.material_override = _saved
	for item: MeshInstance3D in _crystals:
		if is_instance_valid(item) and item.material_overlay==_jewel:
			item.material_overlay = _crystals[item]
	if is_instance_valid(_original):
		_original.visible = _visible
	if is_instance_valid(_back):
		_back.queue_free()
