extends "res://scripts/astra/legend_stage.gd"

const PlaneView := preload("res://scripts/astra/legend_fluor_plane.gd")
const Exposure := preload("res://scripts/astra/legend_fluor_exposure.gd")
const COLORS := {
	"amethyst":"ad7cff", "quartz":"63ffbc", "smoky":"ffe486", "morion":"ffb65c",
	"fluorite":"7364ff", "calcite":"ff5226", "aragonite":"ff9754", "chalcedony":"62edcf",
	"agate":"91ff83", "opal":"77ff68", "hematite":"ff603b", "gold":"ffbc42",
	"pyrite":"ffc455", "garnet":"ff4451", "ruby":"ff3556", "emerald":"ff5055",
	"azurite":"529dff", "malachite":"67ff9b", "celestine":"87baff", "chrysocolla":"50fbd7", "nativecu":"ff8c43", "cuprite":"ff6645",
	"aquamarine":"6fe5ff", "ammonite":"ffb750", "trilobite":"75baff", "petrified_wood":"ff9a54",
	"gypsum":"92cffd", "amber":"51baff", "sulphur":"ffda43", "obsidian":"8ca3ff",
	"fulgurite":"78d5ff", "olivine":"b6f95c", "realgar":"ff5636", "hauyne":"ff983a",
	"siderite":"ffad49", "barite":"7ca3ff", "galena":"6bbdff", "sphalerite":"ff9638",
	"fern":"83fac4", "rhodochrosite":"ff6680", "alexandrite":"ff478b"
}
const DARK := 5.55
const READ := 8.6
const OUT := 0.39
const IN := 0.47

class Stock:
	var sounds := {}
	var paper: Texture2D

	func prepare(paths: Dictionary) -> void:
		for key in paths:
			ResourceLoader.load_threaded_request(paths[key])
			sounds[key] = ResourceLoader.load_threaded_get(paths[key])
		const PAPER := "res://assets/ui/card_back.png"
		ResourceLoader.load_threaded_request(PAPER)
		paper = ResourceLoader.load_threaded_get(PAPER)


var _stock := Stock.new()
var _entry: Dictionary
var _plane: PlaneView
var _night: Exposure
var _mounting := false
var _color: Color
var _tint: Vector3
var _finish := ShaderMaterial.new()
var _type := ShaderMaterial.new()
var _materials := {}
var _prints: Array[ShaderMaterial] = []
var _pads: Array[Node] = []
var _voices := {}
var _buzz_end := 0
var _flip_at := 0.0
var _off := 1.53
var _on := -10.0
var _dark := 0.0
var _touch := -10.0
var _reading := false


static func attach(ctx: Dictionary) -> void:
	var fx := new()
	fx._entry = ctx.data
	fx.install(ctx,"fluor")


func setup_job() -> Callable:
	var paths := {}
	for key in ["price_down","card_arc","open","geo_ring"]:
		paths[key] = Sfx._sample_path(Sfx.SAMPLES[key].f[0])
	return _stock.prepare.bind(paths)


func prepare(step: int) -> void:
	match step:
		1:
			var sid := String(_entry.get("sid","quartz"))
			var hue: Color = stone.get_meta("glow",Color("66e5ff"))
			_color = Color(COLORS[sid]) if COLORS.has(sid) else Color.from_hsv(hue.h,0.68,1.0)
			_tint = Vector3(_color.r,_color.g,_color.b)
			_night = Exposure.new()
			add_child(_night)
			_night.build(view,stone,reach,sid,_tint)
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("fluor_flip="): _flip_at = float(arg.get_slice("=",1))
		2:
			_night.expose(0,4)
			for key in _stock.sounds:
				var p := AudioStreamPlayer.new()
				p.stream = _stock.sounds[key]
				add_child(p)
				_voices[key] = p
		3:
			_night.expose(4,64)
			for mat: ShaderMaterial in [_finish,_type]:
				mat.shader = preload("res://shaders/astra_fluor_card.gdshader")
				mat.set_shader_parameter("tint",_tint)
			_type.set_shader_parameter("lettering",true)


func _coat(item: CanvasItem, mat: ShaderMaterial) -> void:
	if item.material and item.material!=BoardSprites.plain_material(): return
	_materials[item] = item.material
	item.material = mat


func _mount() -> void:
	_plane = PlaneView.new()
	_mounting = true
	_plane.mount(card,view,box,_entry,_color,_stock.paper)
	_mounting = false
	_plane.haptic.connect(_buzz)
	_plane.crossed.connect(_play.bind("open",-9.0,1.0))
	_plane.landed.connect(_landed)
	_coat(card,_finish)
	_coat(info.get_child(0),_finish)
	_coat(card.get_node("InfoRim"),_finish)
	for label in box.find_children("*","Label",true,false): _coat(label,_type)
	_fingerprints()


# The same thumb impressions cross from the brass onto the slate. Two
# clipped portions share a material, both below the live labels and buttons.
func _fingerprints() -> void:
	var border := Control.new()
	border.clip_contents = true
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.size = card.size
	var lower := Node2D.new()
	card.add_child(lower)
	card.move_child(lower,0)
	lower.add_child(border)
	var slate := Node2D.new()
	info.add_child(slate)
	info.move_child(slate,1)
	slate.position = -point(info,Vector2.ZERO)
	_pads = [lower,slate]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_entry.get("id",1))*31+5
	for q: Array in [[width-24,rng.randf_range(0.5,0.6),50.0,-rng.randf_range(0.8,1.0)],
			[22.0,rng.randf_range(0.36,0.46),46.0,rng.randf_range(0.8,1.0)]]:
		var w := float(q[2])
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/fingerprint.gdshader")
		mat.set_shader_parameter("col",_tint)
		mat.set_shader_parameter("seed",w*0.37-signf(q[3]))
		mat.set_shader_parameter("ridges",w*0.3)
		mat.set_shader_parameter("k",0.0)
		_prints.append(mat)
		for parent in [border,slate]:
			var r := ColorRect.new()
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.material = mat
			r.size = Vector2(w,w*1.32)
			r.pivot_offset = r.size*0.5
			r.position = Vector2(q[0],rim+info.size.y*q[1])-r.pivot_offset
			r.rotation = q[3]
			parent.add_child(r)


func _landed(back: bool) -> void:
	if back and not _reading:
		if seconds<_on: _on = maxf(_on,seconds+READ)
		else: _off = seconds+1.48
	elif not back and _reading and seconds<_on:
		_on = minf(_on,maxf(_off+OUT+DARK,seconds+0.65))
	_reading = back


func _switch(on: bool) -> void:
	_buzz(13 if on else 18)
	_play("price_down",-11.0,1.09 if on else 0.79)
	_play("card_arc",-18.0,1.32 if on else 1.04)


func advance(dt: float) -> void:
	# Leave the badges and metal alone until their reveal has finished.
	if not _plane:
		if seconds<0.82 or not info.is_visible_in_tree(): return
		_mount()
	if _flip_at>0.0 and seconds>=_flip_at:
		_plane.flip()
		_flip_at = 0.0
	_plane.update_scene(dt)
	if _plane.turning and not _reading and _on<_off and seconds<_off:
		_off = maxf(_off,seconds+0.08)
	if seconds>=_off and _on<_off:
		_on = _off+OUT+(READ+0.65 if _reading else DARK)
		_switch(false)
	# If the player grabs the card just as the lights are due back, wait
	# for the landing before deciding how much reading time to give them.
	if _plane.turning and not _reading and seconds<_on:
		_on = maxf(_on,seconds+0.1)
	if seconds>=_on and _on>_off:
		_switch(true)
		_off = seconds+5.52
	var t := seconds-_off
	var u := seconds-_on
	# The light goes in two beats. The last light to leave the crystal
	# is retained in its core, independently of the next blackout.
	_dark = 0.76*smoothstep(0.0,0.09,t)-0.16*smoothstep(0.09,0.14,t)+0.4*smoothstep(0.14,OUT,t)
	var skin := smoothstep(0.08,0.57,t)
	var core := 0.0
	var ink := smoothstep(0.13,1.13,t)
	if u>=0.0 and u<2.42:
		_dark = 1.0-0.64*smoothstep(0.0,0.12,u)+0.12*smoothstep(0.12,0.17,u)-0.48*smoothstep(0.17,IN,u)
		skin = 1.0-smoothstep(0.0,0.64,u)
		core = smoothstep(0.0,0.53,u)*(1.0-smoothstep(0.49,2.42,u))
		ink = 1.0-smoothstep(0.0,0.39,u)
	var tap := pulse(seconds-_touch,0.0,0.095,0.14,0.58)
	_night.show_light(Vector4(_dark,skin,core,tap),_reading and not _plane.turning)
	if _plane.turning or _reading: _plane.back.illuminate(_dark,ink)
	pose(title_label,Vector2.ZERO,Vector2.ONE,0.0,Color.WHITE.lerp(_color,0.16*_dark))
	for button in buttons:
		pose(button,Vector2.ZERO,Vector2.ONE,0.0,Color.WHITE.lerp(Color(0.75,0.76,0.78),_dark))
	var origin := project(bounds.get_center().lerp(source,0.18))
	for mat: ShaderMaterial in [_finish,_type]:
		mat.set_shader_parameter("source",origin)
		mat.set_shader_parameter("dark",_dark)
	for mat in _prints: mat.set_shader_parameter("k",0.71*_dark)
	# An electrical tail drops in pitch and dies before the still interval.
	var arc: AudioStreamPlayer = _voices.card_arc
	if arc.playing:
		var age := u if u>=0.0 else t
		arc.pitch_scale = 1.07+0.47*smoothstep(0.0,0.27,age) if u>=0 else 1.16-0.53*smoothstep(0.0,0.31,age)
		arc.volume_db = -18.0-34.0*smoothstep(0.04,0.38,age)
		if age>=0.38: arc.stop()


func touch() -> void:
	if not _plane or _plane.reversed or _plane.turning: return
	var pos := (view as SpecView)._press/view.size*Vector2(cam.get_viewport().size)
	var local := stone.global_transform.affine_inverse()
	var eye := local*cam.project_ray_origin(pos)
	var ray := local.basis*cam.project_ray_normal(pos)
	for target in _night.targets:
		if target.intersects_ray(eye,ray)!=null:
			_touch = seconds
			_play("geo_ring",-19.0,1.11)
			return


func _play(key: String, db: float, pitch: float) -> void:
	if not is_visible_in_tree() or Save.d.get("mute",false): return
	var p: AudioStreamPlayer = _voices[key]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func _buzz(ms: int) -> void:
	if Save.d.get("no_buzz",false): return
	Sfx.buzz(ms)
	_buzz_end = Time.get_ticks_msec()+ms


func paint() -> void:
	pass


func _exit_tree() -> void:
	if _mounting: return
	for voice in _voices.values():
		if is_instance_valid(voice): voice.stop()
	if Time.get_ticks_msec()<_buzz_end: Input.vibrate_handheld(0)
	if is_instance_valid(_night): _night.restore()
	for item in _materials:
		if is_instance_valid(item): item.material = _materials[item]
	for pad in _pads:
		if is_instance_valid(pad): pad.queue_free()
	super._exit_tree()
