class_name AwardEye
extends Node
## (11.12, the user: a living badge for He Blinked First) on the achievements screen the drawn eye looks about —
## restless darts, a roll now and then — follows a finger (the mouse), and blinks every few seconds, now and then twice
## (shaders/award_eye.gdshader on its TextureRect)

var pic: TextureRect
var _look := Vector2.ZERO
var _to := Vector2.ZERO
var _next := 0.5
var _blink := 3.0
var _shut_t := -1.0
var _t := 0.0
var _finger := Vector2(-1, -1)
var _finger_t := -10.0

static func dress(t: TextureRect) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/award_eye.gdshader")
	m.set_shader_parameter("alt", Kit.tex_at("res://assets/awards/stared_down_alt.png"))
	t.material = m
	var ae := AwardEye.new()
	ae.pic = t
	t.add_child(ae)

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion or ev is InputEventScreenDrag or ev is InputEventScreenTouch:
		_finger = (ev as InputEvent).get("position")
		_finger_t = _t

func _process(dt: float) -> void:
	if not is_instance_valid(pic) or not pic.is_visible_in_tree(): return
	_t += dt
	if _t - _finger_t < 1.5:
		# toward the finger
		var at := pic.get_global_transform_with_canvas() * (pic.size * Vector2(0.533, 0.472))
		var d := _finger - at
		_to = (d / (d.length() + 120.0) * 1.5).limit_length(1.0)
	elif _t >= _next:
		_next = _t + (randf_range(0.08, 0.16) if randf() < 0.3 else randf_range(0.4, 1.8))
		_to = Vector2(randf_range(-1, 1), randf_range(-0.7, 0.7)).limit_length(1.0)
	_look = _look.lerp(_to, 1.0 - exp(-dt * 22.0))
	# a blink: the closed eye for a moment
	if _t >= _blink:
		_shut_t = _t
		_blink = _t + (0.3 if randf() < 0.2 else randf_range(2.5, 6.0))
	var shut := 1.0 if _shut_t >= 0.0 and _t - _shut_t < 0.14 else 0.0
	var m := pic.material as ShaderMaterial
	m.set_shader_parameter("look", _look)
	m.set_shader_parameter("shut", shut)
