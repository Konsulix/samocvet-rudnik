extends "res://scripts/astra/legend_display.gd"

var _panel: Node2D
var _slate: ColorRect
var _history := PackedFloat32Array()
var _tick := 0.0
var _flow := 0.0
var _rush := 0.0
var _focus := Vector2.ZERO
var _beat := 0.0
var _since := 1.21


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_heart.gd").new()
	fx.start(ctx,"heart",["pulse","nova"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step != 3: return
	_history.resize(48)
	_panel = Node2D.new()
	info.add_child(_panel)
	info.move_child(_panel,mini(1,info.get_child_count()-1))
	_slate = ColorRect.new()
	_slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veins := ShaderMaterial.new()
	veins.shader = preload("res://shaders/card_heart.gdshader")
	veins.set_shader_parameter("part",1)
	veins.set_shader_parameter("col",Color("ff3855"))
	veins.set_shader_parameter("speed",465.0)
	_slate.material = veins
	_panel.add_child(_slate)


func advance(dt: float) -> void:
	var age := seconds-cue_at
	_rush = move_toward(_rush,0.0,dt/8.5)
	if absf((view as SpecView).spin_v)>4.0 or (view as SpecView)._shake>0.22:
		_rush = 1.0
	var rush := maxf(_rush,pulse(age,0.0,0.19,0.56,2.52))
	update_display(14.4,rush)
	_since += dt
	var period := lerpf(1.59,0.83,rush)
	if _since >= period:
		_since -= period
		sound(0,-12.0,1.0+rush*0.46)
		if _audible(): Sfx.buzz(13 if rush>0.25 else 6)
	if _since >= 0.28 and _since-dt < 0.28 and _audible(): Sfx.buzz(5)
	_beat = pulse(_since,0.0,0.12,0.18,0.43)+0.72*pulse(_since,0.29,0.43,0.46,0.93)
	_focus = project(heart.lerp(source,0.65))
	layers.set_all("star",Vector4(_focus.x,_focus.y,_beat,_since))
	# Record both strokes. A faster beat must not teleport the previous
	# wave across the lower panel. Reuse the game's vessel shader.
	_tick += dt
	_flow += _beat*dt*1.52
	while _tick >= 0.025:
		_tick -= 0.025
		for i in range(47,0,-1): _history[i] = _history[i-1]
		_history[0] = _beat
	_slate.size = card.size
	_slate.position = -point(info,Vector2.ZERO)
	var mat := _slate.material as ShaderMaterial
	mat.set_shader_parameter("card",card.size)
	mat.set_shader_parameter("rim_top",rim-Reveal.CARD_PAD)
	mat.set_shader_parameter("rim_bot",rim)
	mat.set_shader_parameter("rim_r",width-30.)
	mat.set_shader_parameter("src",_focus)
	mat.set_shader_parameter("hist",_history)
	mat.set_shader_parameter("hoff",_tick)
	mat.set_shader_parameter("t",seconds)
	mat.set_shader_parameter("flow",_flow)
	mat.set_shader_parameter("k",0.86)
	var delay := clampi(roundi(_focus.distance_to(point(price))/11.625),0,47)
	pose(price,Vector2.ZERO,Vector2.ONE*(1.0+0.048*_history[delay]))


func touch() -> void:
	if press(1.05):
		sound(1,-10.,0.9+contact.x/width*0.2)
		_since = 0.0


func paint() -> void:
	bezel()
	if _focus.y < 55.0 or _focus.y > rim or absf(_focus.x-width*0.5)>width*0.5: return
	var r := 55.0+_beat*56.0
	tile(_focus,Vector2.ONE*r,2.0,Color.WHITE,seconds*0.29)
	var age := seconds-cue_at
	if age < 2.45:
		for i in 36:
			var a := i*2.39996+age*0.39
			var d := age*(213.-44.*age)*(0.43+0.07*(i%9))
			var p := _focus+Vector2.from_angle(a)*d
			if p.y<63.0 or p.y>rim-12 or p.x<12.0 or p.x>width-12: continue
			tile(p,Vector2(12.,2.8),4.0,Color(1,1,1,pulse(age,0.,0.07,0.55,2.41)),a)


func _exit_tree() -> void:
	if is_instance_valid(_panel): _panel.queue_free()
	super._exit_tree()
