# A fracture runs once on opening, then only on a fresh touch of the find.
# Geometry and route construction run on a worker. No screen readback.
extends "res://scripts/astra/legend_stage.gd"

const PlaneView := preload("res://scripts/astra/legend_kintsugi_plane.gd")
const Shape := preload("res://scripts/astra/legend_porcelain.gd")
const POUR := 3.92
const SOUND := ["frost_snap","crack","crust","pop","swap","br_pour","price_up","open"]
var _plane: PlaneView
var _mounting := false
var _data: Dictionary
var _seed: int
var _form: Shape
var _building: Setup
var _surface := ShaderMaterial.new()
var _face := ShaderMaterial.new()
var _parts: Array[MeshInstance3D] = []
var _targets: Array[AABB] = []
var _triangles := 0
var _voices: Dictionary = {}
var _row: Control
var _stats: Array[Label] = []
var _marquee: Tween
var _foot := 0.0
var _origin: Vector2
var _count := 0
var _event := 0.0
var _portrait: SubViewport
var _sky := -1
var _mask := -1
var _clear := false
var _clips := Clips.new()
var _next_hit := 0
var _buzz_end := 0


class Clips:
	var streams := {}
	var reverse: Texture2D

	func prepare(paths: Dictionary, back: String) -> void:
		# Use the game's sample catalogue, but keep playback local to the card.
		for key: String in paths:
			var sounds := []
			for file: String in paths[key]:
				ResourceLoader.load_threaded_request(file)
				sounds.append(ResourceLoader.load_threaded_get(file))
			streams[key] = sounds
		ResourceLoader.load_threaded_request(back)
		reverse = ResourceLoader.load_threaded_get(back)


static func attach(ctx: Dictionary) -> void:
	var fx := new()
	fx._data = ctx.data
	fx._seed = int(ctx.data.get("astra_seed",ctx.data.get("seed",0)))
	fx.install(ctx,"kintsugi")


func setup_job() -> Callable:
	var which: String = ["malachite","lapis","agate"][posmod(_seed,3)]
	if CardKintsugi.test_back in ["malachite","lapis","agate"]: which = CardKintsugi.test_back
	var paths := {}
	for key: String in SOUND:
		var files := []
		for file: String in Sfx.SAMPLES[key].f:
			files.append(Sfx._sample_path(file))
		paths[key] = files
	return _clips.prepare.bind(paths,"res://assets/ui/card_back/back_%s.png"%which)


func prepare(step: int) -> void:
	match step:
		1:
			_surface.shader = preload("res://shaders/astra_kintsugi_surface.gdshader")
			_surface.render_priority = 80
			_face.shader = preload("res://shaders/astra_kintsugi_tiles.gdshader")
			for mat: ShaderMaterial in [_surface,_face]:
				mat.set_shader_parameter("aurotex",preload("res://assets/textures/gold/gold_diff.png"))
				mat.set_shader_parameter("hammered",preload("res://assets/textures/gold/gold_nrm.png"))
				mat.set_shader_parameter("pour",POUR)
			_face.set_shader_parameter("reverse",_clips.reverse)
			_face.set_shader_parameter("slate",preload("res://assets/ui/kit/stone_big.png"))
			_surface.set_shader_parameter("centre",bounds.get_center())
			_surface.set_shader_parameter("span",maxf(0.001,reach))
			_surface.set_shader_parameter("clock",Vector4(0,0,0,posmod(_seed,101)/101.0))
			var local := stone.global_transform.affine_inverse()
			_surface.set_shader_parameter("from_world",local)
			for part: MeshInstance3D in stone.find_children("*","MeshInstance3D",true,false):
				if not part.is_visible_in_tree() or not part.mesh is ArrayMesh: continue
				if part.has_meta("gene") or (local*part.global_transform*part.get_aabb()).size.length()<reach*0.075: continue
				_parts.append(part)
				_targets.append((local*part.global_transform*part.get_aabb()).grow(reach*0.018))
			_parts.sort_custom(func(a: MeshInstance3D,b: MeshInstance3D) -> bool:
				if a.has_meta("base") != b.has_meta("base"): return b.has_meta("base")
				return a.get_aabb().size.length_squared()>b.get_aabb().size.length_squared())
			_coat(0,2)
		2:
			_coat(2,6)
			for i in range(box.get_child_count()-1,-1,-1):
				var child := box.get_child(i) as Control
				if child and (child is Button or not child.find_children("*","Button",true,false).is_empty()):
					_row = child
					break
		3:
			_coat(6,14)
			_parts.clear()
			for key: String in _clips.streams:
				var players := []
				for clip: AudioStream in _clips.streams[key]:
					var player := AudioStreamPlayer.new()
					player.stream = clip
					player.max_polyphony = 3
					players.append(player)
					add_child(player)
				_voices[key] = players


func _coat(first: int,last: int) -> void:
	var local := stone.global_transform.affine_inverse()
	for i in range(first,mini(last,_parts.size())):
		var part := _parts[i]
		var geometry := part.mesh as ArrayMesh
		var cost := 0
		for j in geometry.get_surface_count():
			cost += ceili(maxi(geometry.surface_get_array_len(j),geometry.surface_get_array_index_len(j))/3.0)
		if _triangles+cost>105000: continue
		_triangles += cost
		var shell := MeshInstance3D.new()
		shell.mesh = geometry
		shell.material_override = _surface
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.transform = local*part.global_transform
		inner.add_child(shell)
		shell.set_instance_shader_parameter("host",1.0 if part.has_meta("base") else 0.0)


func _plan(p: Vector2) -> void:
	_origin = p.clamp(Vector2(15,58),Vector2(width-15,rim-23))
	_form = Shape.new()
	_building = Setup.new()
	_start_setup(get_tree(),_building,_form.build.bind(_seed+_count*5309,card.size,rim,_foot,_origin))


func _mount() -> void:
	var corner := point(view,Vector2.ZERO)
	var window := Vector4(corner.x,corner.y,view.size.x,view.size.y)
	_face.set_shader_parameter("window",window)
	_surface.set_shader_parameter("window",window)
	_face.set_shader_parameter("frame",Vector4(width,card.size.y,rim,Reveal.CARD_R))
	# Slate and polished stone can alternate within a single word.
	# Give the numbers the same fine outline the gene labels already have.
	for label: Label in price.get_parent().get_parent().find_children("*","Label",true,false):
		if label.has_theme_constant_override("outline_size") or label.has_theme_color_override("font_outline_color"): continue
		_stats.append(label)
		label.add_theme_constant_override("outline_size",2)
		label.add_theme_color_override("font_outline_color",UI.EDGE_COL)
	_plane = PlaneView.new()
	_mounting = true
	_plane.mount(card,view,info,box,_row,_data,_face,_form)
	_mounting = false
	_plane.haptic.connect(_buzz)
	_plane.crossed.connect(_play.bind("open",-5.0,1.02))
	_portrait = cam.get_viewport()
	_clear = _portrait.transparent_bg
	_mask = cam.cull_mask
	_sky = cam.environment.background_mode
	_portrait.transparent_bg = true
	cam.cull_mask = _mask & ~SpecStudio.BACKDROP
	cam.environment.background_mode = Environment.BG_CLEAR_COLOR
	_portrait.render_target_update_mode = SubViewport.UPDATE_ONCE


func _break() -> void:
	if not _plane:
		_mount()
	else:
		_plane.remember()
		_plane.set_shape(_form)
	_building = null
	_count += 1
	_next_hit = 0
	_event = seconds
	# The letters cannot slide from one flying fragment to another.
	if title_label is TitleStrip:
		var demo := (title_label as TitleStrip)._demo
		if demo and demo.is_valid() and demo.is_running():
			_marquee = demo
			_marquee.pause()
	var uv := (_origin-point(view,Vector2.ZERO))/view.size
	var pixels := uv*Vector2(_portrait.size)
	var depth := -cam.to_local(stone.to_global(bounds.get_center())).z
	var hit := stone.to_local(cam.project_position(pixels,depth))
	_surface.set_shader_parameter("strike",(hit-bounds.get_center())/maxf(reach,0.001))
	_play("frost_snap",-9,1.48,_count)
	_buzz(28)


func advance(dt: float) -> void:
	_surface.set_shader_parameter("from_world",stone.global_transform.affine_inverse())
	if _count == 0 and not _building:
		# Badges fade for .3 s, and a rare gene can change the metal for .7 s.
		if seconds<0.82 or not info.is_visible_in_tree(): return
		_foot = point(_row,Vector2.ZERO).y if _row else card.size.y-68.0
		_plan(project(bounds.get_center().lerp(source,0.29)))
	if _building and _building.ready: _break()
	if not _plane: return
	var t := seconds-_event
	if t>=POUR and _marquee: _resume_name()
	_plane.update_scene(t,dt,seconds)
	if t<=8.2:
		var state := Vector4(_origin.x,_origin.y,t,_count)
		_face.set_shader_parameter("fracture",state)
		_surface.set_shader_parameter("fracture",state)
		_soundtrack(t,dt)


func touch() -> void:
	if not _plane or _building or not _plane.repaired or _plane.reversed or _plane.turning: return
	var p := (view as SpecView)._press
	if p == Vector2.ZERO: p = view.size*0.5
	if p.y<Reveal.TITLE_H or p.y>rim-12: return
	var pixel := p/view.size*Vector2(_portrait.size)
	var local := stone.global_transform.affine_inverse()
	var eye := local*cam.project_ray_origin(pixel)
	var ray := local.basis*cam.project_ray_normal(pixel)
	# A small touch margin on each crystal or matrix, leaving the gaps
	# beside a narrow point clear. No mesh readback or physics bodies.
	for target in _targets:
		if target.intersects_ray(eye,ray) != null:
			_plan(point(view,p/view.size))
			return


func _play(key: String,db: float,pitch: float,index := 0) -> void:
	if not is_visible_in_tree() or Save.d.get("mute",false): return
	var takes: Array = _voices[key]
	var player: AudioStreamPlayer = takes[index%takes.size()]
	player.pitch_scale = pitch
	player.volume_db = db
	player.play()


func _buzz(ms: int) -> void:
	if not Save.d.get("no_buzz",false):
		Sfx.buzz(ms)
		_buzz_end = Time.get_ticks_msec()+ms


func _soundtrack(t: float,dt: float) -> void:
	if t>=0.21 and t-dt<0.21: _play("crack",-10,1.23)
	if t>=0.86 and t-dt<0.86:
		_play("crust",-6,0.83)
		_play("crack",-5,0.72,1)
		_buzz(65)
	if t>=1.12 and t-dt<1.12: _play("crust",-11,1.17,1)
	while _next_hit<11 and t>=2.28+1.41*_next_hit/10.0:
		var i := _next_hit
		_next_hit += 1
		_play("swap" if i%2 else "pop",-13.0 if i<10 else -6.0,0.81+0.12*(i%4),i)
		if i%4==2: _buzz(15 if i<10 else 38)
	if t>=POUR and t-dt<POUR:
		_play("br_pour",-14,0.93)
		_play("br_pour",-10,0.77,1)
		_buzz(32)
	if t>POUR:
		var burn: AudioStreamPlayer = _voices.br_pour[0]
		burn.volume_db = -14.0-50.0*smoothstep(6.76,7.77,t)
		if t>=7.77 and burn.playing: burn.stop()
	if t>=5.96 and t-dt<5.96: _play("br_pour",-15,0.73,1)
	if t>=7.43 and t-dt<7.43:
		_play("price_up",-11,1.23)
		_buzz(18)


func _resume_name() -> void:
	if _marquee and _marquee.is_valid(): _marquee.play()
	_marquee = null


func paint() -> void:
	pass


func _exit_tree() -> void:
	if _mounting: return
	_resume_name()
	for label in _stats:
		if is_instance_valid(label):
			label.remove_theme_constant_override("outline_size")
			label.remove_theme_color_override("font_outline_color")
	for takes: Array in _voices.values():
		for player: AudioStreamPlayer in takes:
			if is_instance_valid(player): player.stop()
	if Time.get_ticks_msec()<_buzz_end: Input.vibrate_handheld(0)
	if is_instance_valid(_portrait): _portrait.transparent_bg = _clear
	if is_instance_valid(cam) and _mask>=0:
		cam.cull_mask = _mask
		cam.environment.background_mode = _sky
	super._exit_tree()
