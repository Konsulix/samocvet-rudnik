class_name Marquee
extends Control
## a line of words too long for its place (24.12, the owner): it stands a while, runs once round to the left and stands
## again; its ends fade out. A line that fits just stands, in the middle or at the left. Marquee.wrap(label, width).

const STAND := 1.8     # seconds
const SPEED := 26.0    # points a second
const GAP := 26.0      # between its end and its beginning again
const FADE := 9.0

var _a: Label
var _b: Label          # the same words behind the first, so the line runs round
var _t := 0.0
var _long := 0.0       # 0: it fits

static func wrap(l: Label, w: float, centred := true) -> Marquee:
	var m := Marquee.new()
	m._a = l
	m.clip_contents = true
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2.ZERO
	l.clip_text = false
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	m.add_child(l)
	# (by the letters: a label's own size counts more than its words before it stands on the screen)
	var ms := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).ceil()
	l.size = ms
	m.custom_minimum_size = Vector2(w, ms.y)
	if ms.x <= w + 0.5:
		l.position.x = (w - ms.x) / 2.0 if centred else 0.0
		m.set_process(false)
		return m
	m._long = ms.x + GAP
	m._b = l.duplicate() as Label
	m.add_child(m._b)
	for one: Label in [m._a, m._b]:
		if TitleStrip._shader == null:
			TitleStrip._shader = Shader.new()
			TitleStrip._shader.code = TitleStrip.SHADER
		var mat := ShaderMaterial.new()
		mat.shader = TitleStrip._shader
		mat.set_shader_parameter("w", w)
		mat.set_shader_parameter("fade", FADE)
		mat.set_shader_parameter("fade_r", 1.0)
		one.material = mat
	m._put(0.0)
	return m

func _process(dt: float) -> void:
	if _b == null: return
	_t = fmod(_t + dt, STAND + _long / SPEED)
	_put(maxf(0.0, _t - STAND) * SPEED)

func _put(off: float) -> void:
	for k in 2:
		var one: Label = [_a, _b][k]
		var o := off - k * _long
		one.position.x = -o
		var m := one.material as ShaderMaterial
		m.set_shader_parameter("off", o)
		m.set_shader_parameter("fade_l", clampf(off / 4.0, 0.0, 1.0))
