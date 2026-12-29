# Small shared rig for Astra's animated cards. The card owns the sound
# players and the studio owns the background. No global shader parameters,
# timers or writes to the find, the studio lights or its original surfaces.
@abstract
extends "res://scripts/astra/legend_stage.gd"

const TRIANGLE_LIMIT := 68000
const LAYER_LIMIT := 12
var tune := 0.0
var cue_at := -100.0
var contact := Vector2.ZERO
var pace := 0.0
var layers := Materials.new()
var voices: Array[AudioStreamPlayer] = []
var triangles := 0
var backdrop: MeshInstance3D
var _targets: Array[MeshInstance3D] = []
var _layout := Vector4.ZERO


class Materials:
	var effect := ""
	var files: Array
	var textures: Dictionary
	var paint := ShaderMaterial.new()
	var surface := ShaderMaterial.new()
	var air := ShaderMaterial.new()
	var sounds: Array[AudioStream] = []

	func read() -> void:
		var path := "res://shaders/astra_" + effect
		paint.shader = load(path + "_card.gdshader")
		surface.shader = load(path + "_surface.gdshader")
		surface.render_priority = 80
		air.shader = load(path + "_air.gdshader")
		air.render_priority = -119
		for key: String in textures:
			var map: Texture2D = load("res://assets/astra/" + String(textures[key]) + ".png")
			set_all(key, map)
		for file: String in files:
			sounds.append(load("res://assets/audio/astra/" + effect + "_" + file + ".wav"))

	func set_all(key: StringName, value: Variant) -> void:
		paint.set_shader_parameter(key, value)
		surface.set_shader_parameter(key, value)
		air.set_shader_parameter(key, value)


func start(ctx: Dictionary, key: String, sounds: Array, textures := {}) -> void:
	var number := int(ctx.data.get("astra_seed",ctx.data.get("seed",0)))
	tune = float(posmod(181*number+73, 1009))/1009.0
	layers.effect = key
	layers.files = sounds
	layers.textures = textures
	install(ctx,key)


func setup_job() -> Callable:
	return layers.read


func prepare(step: int) -> void:
	match step:
		1:
			layers.surface.set_shader_parameter("centre",bounds.get_center())
			layers.surface.set_shader_parameter("crown",source)
			layers.surface.set_shader_parameter("span",maxf(0.001,reach))
			for part: MeshInstance3D in stone.find_children("*","MeshInstance3D",true,false):
				if not part.is_visible_in_tree() or not part.mesh is ArrayMesh: continue
				if part.has_meta("gene") or part.get_aabb().size.length() < reach*0.075: continue
				_targets.append(part)
			_targets.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
				if a.has_meta("base") != b.has_meta("base"): return b.has_meta("base")
				return a.get_aabb().size.length_squared() > b.get_aabb().size.length_squared())
			_skin(0,2)
		2:
			_skin(2,6)
			material = layers.paint
			backdrop = MeshInstance3D.new()
			backdrop.visible = false
			var screen := QuadMesh.new()
			screen.size = Vector2(70.0,70.0)
			backdrop.mesh = screen
			backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			backdrop.material_override = layers.air
			backdrop.position.z = -35.0
			backdrop.layers = SpecStudio.BACKDROP
			cam.add_child(backdrop)
		3:
			_skin(6,LAYER_LIMIT)
			_targets.clear()
			for clip in layers.sounds:
				var player := AudioStreamPlayer.new()
				player.stream = clip
				voices.append(player)
				add_child(player)


# Reuse GPU buffers. A local shell follows the specimen through spin,
# tilt and zoom while the display stays aligned with the window.
func _skin(first: int, last: int) -> void:
	var local := stone.global_transform.affine_inverse()
	for i in range(first,mini(last,_targets.size())):
		var part := _targets[i]
		var geometry := part.mesh as ArrayMesh
		var cost := 0
		for j in geometry.get_surface_count():
			cost += ceili(maxi(geometry.surface_get_array_len(j),geometry.surface_get_array_index_len(j))/3.0)
		if triangles+cost > TRIANGLE_LIMIT: continue
		triangles += cost
		var shell := MeshInstance3D.new()
		shell.mesh = geometry
		shell.material_override = layers.surface
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.transform = local*part.global_transform
		inner.add_child(shell)
		shell.set_instance_shader_parameter("host",1.0 if part.has_meta("base") else 0.0)


func _audible() -> bool:
	return is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion() and not Save.d.get("mute",false)


func sound(i: int, db: float, pitch := 1.0, offset := 0.0) -> void:
	if not _audible() or voices[i].playing: return
	voices[i].volume_db = db
	voices[i].pitch_scale = pitch
	voices[i].play(offset)


# SpecView emits tapped only for short touches. Keep drag, double tap
# and pinch in the viewer, with the original press in card coordinates.
func press(gap: float) -> bool:
	if not view is SpecView or seconds-cue_at < gap: return false
	var at := (view as SpecView)._press
	if at == Vector2.ZERO: at = view.size*0.5
	var p := point(view,at/view.size)
	if p.y < 48.0 or p.y > rim-6.0: return false
	cue_at = seconds
	contact = p
	return true


func update_display(cycle: float, force: float) -> void:
	pace = fposmod(seconds,cycle)
	var frame := Vector4(width,card.size.y,rim-Reveal.CARD_PAD,Reveal.CARD_R)
	if frame != _layout:
		_layout = frame
		var corner := point(view,Vector2.ZERO)
		layers.set_all("frame",frame)
		layers.set_all("window",Vector4(corner.x,corner.y,view.size.x,view.size.y))
	layers.set_all("clock",Vector4(seconds,pace,seconds-cue_at,tune))
	layers.set_all("contact",Vector3(contact.x,contact.y,force))
	layers.surface.set_shader_parameter("from_world",stone.global_transform.affine_inverse())
	backdrop.visible = is_visible_in_tree()
	if not _audible():
		for player in voices:
			if player.playing: player.stop()


# UV.x selects a shader pass. Drawing only narrow strips around the
# bevel avoids shading a whole phone screen to light a five-point rim.
func tile(p: Vector2, half: Vector2, mode: float, data := Color.WHITE, rotation_z := 0.0) -> void:
	var dx := Vector2.from_angle(rotation_z)*half.x
	var dy := Vector2(-dx.y,dx.x)*(half.y/maxf(0.001,half.x))
	draw_primitive(PackedVector2Array([p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy]),
		PackedColorArray([data]),
		PackedVector2Array([Vector2(mode,0),Vector2(mode+1,0),Vector2(mode+1,1),Vector2(mode,1)]))


func bezel(depth := 19.0) -> void:
	var half := card.size*0.5
	var mid := 0.5*(depth-6.0)
	var strip := 0.5*(depth+6.0)
	for y in [mid,card.size.y-mid]:
		tile(Vector2(half.x,y),Vector2(half.x+6.0,strip),0.0)
	for x in [mid,width-mid]:
		tile(Vector2(x,half.y),Vector2(strip,half.y-depth),0.0)
	tile(Vector2(half.x,rim),Vector2(half.x-depth,depth),0.0)


func _exit_tree() -> void:
	if is_instance_valid(backdrop) and not backdrop.is_queued_for_deletion():
		backdrop.queue_free()
	super._exit_tree()
