# Fire spreads through the whole card. Only the backing layers burn.
# All input, labels and buttons belong to their original Controls.
extends "res://scripts/astra/legend_display.gd"

const PERIOD := 10.6
const REWIND := 2.35
const REST := 3.94
var _bird: MeshInstance3D
var _next := 8.0
var _metal: Dictionary = {}
var _halo: Dictionary = {}
var _vp: SubViewport
var _mask := -1
var _clear := false
var _environment: Environment
var _sky := -1


class Plumage extends Materials:
	var plumage := ShaderMaterial.new()
	var coat := ShaderMaterial.new()
	var paper := ShaderMaterial.new()
	var bird: ArrayMesh

	func read() -> void:
		super.read()
		plumage.shader = load("res://shaders/astra_phoenix_plumes.gdshader")
		plumage.render_priority = -86
		coat.shader = load("res://shaders/astra_phoenix_coat.gdshader")
		paper.shader = coat.shader
		paper.set_shader_parameter("paper",true)
		bird = load("res://scripts/astra/legend_firebird.gd").new().build()

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key,value)
		plumage.set_shader_parameter(key,value)
		coat.set_shader_parameter(key,value)
		paper.set_shader_parameter(key,value)


static func attach(ctx: Dictionary) -> void:
	if not OS.get_cmdline_user_args().has("phx=old"):
		var genes: Dictionary = ctx.stone.get_meta("skull_genes",{})
		if genes.get("beast","") in ["raven","spoonbill","hornbill"]:
			var bone := ctx.stone.find_child("cranium",true,false) as MeshInstance3D
			if bone and bone.get_active_material(0) is ShaderMaterial:
				Keep.res("res://scripts/astra/card_phoenix_fire.gd").new().start(ctx,bone,genes)
				return
	var fx: Node2D = load("res://scripts/astra/card_phoenix.gd").new()
	fx.layers = Plumage.new()
	fx.start(ctx,"phoenix",["flight","kindle","return"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step == 2:
		_bird = MeshInstance3D.new()
		_bird.mesh = (layers as Plumage).bird
		_bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bird.material_override = (layers as Plumage).plumage
		_bird.custom_aabb = AABB(Vector3(-263,-285,-132),Vector3(526,570,264))
		_bird.visible = false
		cam.add_child(_bird)
	if step == 3:
		_next = 7.7+1.6*tune


func _drape() -> void:
	# Leave the find, the sky's reflections and the cards behind untouched.
	# One studio renders the shell, bird and our dissolving background.
	# Keep transparency for the whole lifetime to avoid reallocating on tap.
	_vp = cam.get_viewport() as SubViewport
	_clear = _vp.transparent_bg
	_mask = cam.cull_mask
	_environment = cam.environment
	_sky = _environment.background_mode
	_vp.transparent_bg = true
	backdrop.layers = 1
	cam.cull_mask = _mask & ~SpecStudio.BACKDROP
	_environment.background_mode = Environment.BG_CLEAR_COLOR
	var materials := layers as Plumage
	for item: CanvasItem in [card,card.get_node_or_null("InfoRim"),info.get_child(0)]:
		if not item: continue
		_metal[item] = item.material
		item.material = materials.paper if item == info.get_child(0) else materials.coat
	for item in card.get_parent().get_children():
		if item is CanvasItem and item.has_meta("halo"): _halo[item] = item.modulate
	for item in view.get_children():
		if item is TextureRect and item.texture is GradientTexture2D: _halo[item] = item.modulate


func advance(dt: float) -> void:
	if _mask < 0: _drape()
	if seconds >= _next:
		contact = project(source).clamp(Vector2(24,62),Vector2(width-24,rim-28))
		cue_at = seconds
		_ignite()
	var t := seconds-cue_at
	var hot := pulse(t,0.0,0.18,0.42,1.67)+pulse(t,2.52,3.54,3.71,4.27)
	update_display(PERIOD,hot)
	_bird.visible = is_visible_in_tree()
	var viewport := cam.get_viewport().get_visible_rect().size
	var corner := cam.project_position(Vector2.ZERO,10.0)
	var midpoint := cam.project_position(viewport*0.5,10.0)
	_bird.position = cam.to_local(midpoint)
	_bird.scale = Vector3.ONE*corner.distance_to(midpoint)*2.0/viewport.length()*viewport.y/422.0
	layers.set_all("summit",project(source))
	# Card, ribbon and tiled slate have different draw transforms.
	var local := card.get_global_transform().affine_inverse()
	for m in [(layers as Plumage).coat,(layers as Plumage).paper]:
		m.set_shader_parameter("map_x",Vector3(local.x.x,local.y.x,local.origin.x))
		m.set_shader_parameter("map_y",Vector3(local.x.y,local.y.y,local.origin.y))
	var dim := 1.0-pulse(t,0.06,1.02,2.71,3.85)
	for item: CanvasItem in _halo:
		if is_instance_valid(item):
			var tint: Color = _halo[item]
			tint.a *= dim
			item.modulate = tint
	if t >= REWIND and t-dt < REWIND: sound(2,-11.2,0.96+tune*0.08)
	if pace >= 0.34 and pace-dt < 0.34 and t > REST+0.6:
		sound(0,-14.5,0.94+tune*0.1)


func _ignite() -> void:
	_next = seconds+26.0+tune*9.0
	sound(1,-10.0,0.93+0.14*contact.x/width)


func touch() -> void:
	if press(REST): _ignite()


func paint() -> void:
	bezel()
	var t := seconds-cue_at
	if t > REST: return
	var life := t if t < REWIND else (REST-t)*1.02
	var burn := clampf(life,0.0,1.64)
	var drift_ash := pulse(t,0.49,1.14,2.77,3.54)
	if drift_ash > 0.0:
		for k in 29:
			var age := fposmod(k*0.38196+life*0.69,1.0)
			var dir := Vector2.from_angle(2.4*k)
			var p := contact+dir*(22.0+122.0*age)-Vector2(0,91.0*age*age)
			if p.x<10 or p.x>width-10 or p.y<65 or p.y>rim-7: continue
			var flash := sin(age*PI)*drift_ash
			tile(p,Vector2(2.6,4.7),2.0,Color(1.0,0.62,0.11,flash),0.35*dir.y)
	# Mirrored trajectories return real sparks to the same spots on the edge.
	for i in 68:
		var noise := fposmod(float(i)*0.618034+tune,1.0)
		var drift := fposmod(float(i)*0.414214,1.0)
		var age := burn-drift*1.07
		if age < 0.0 or age > 0.69: continue
		var axis := Vector2.from_angle(2.4*i+tune)
		var from := contact+axis*drift*420.0
		if from.x < 0 or from.x > width or from.y < 0 or from.y > card.size.y: continue
		var p := from+axis*age*(86.0+43.0*noise)+Vector2(0,-146.0*age*age)
		if p.y<58 or p.y>rim-7: continue
		var intensity := pulse(age,0.0,0.04,0.13,0.67)
		tile(p,Vector2(3.5,7.0+5.0*noise),2.0,Color(1.0,0.78,0.18,intensity),axis.angle()-PI*0.5)


func _exit_tree() -> void:
	for item: CanvasItem in _metal:
		if is_instance_valid(item): item.material = _metal[item]
	for item: CanvasItem in _halo:
		if is_instance_valid(item): item.modulate = _halo[item]
	if is_instance_valid(_vp): _vp.transparent_bg = _clear
	if is_instance_valid(cam) and _mask >= 0: cam.cull_mask = _mask
	if is_instance_valid(_environment) and _sky >= 0: _environment.background_mode = _sky
	for player in voices:
		if is_instance_valid(player) and player.playing: player.stop()
	if is_instance_valid(_bird) and not _bird.is_queued_for_deletion(): _bird.queue_free()
	super._exit_tree()
