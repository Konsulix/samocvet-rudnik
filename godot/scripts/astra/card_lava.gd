# A basalt sill grows across the card in the same thermal field as the stone.
extends "res://scripts/astra/legend_stage.gd"

const PERIOD := 10.8
const MAX_TRIANGLES := 62000
var _rock: ShaderMaterial
var _stream: ShaderMaterial
var _field := Field.new()
var _parts: Array[MeshInstance3D] = []
var _labels: Array[Label] = []
var _anchors := PackedVector2Array()
var _vent := Vector2.ZERO
var _clock := 0.0
var _flow := 0.0
var _force := 0.0
var _pool := 0.0
var _extent := 0.0
var _pinch := 0.0
var _cool := 0.0
var _fade := 0.0
var _bank_l := 0.0
var _bank_r := 0.0
var _stoke := 0.0
var _again := false
var _triangles := 0


class Field:
	var furnace := ShaderMaterial.new()
	var spill := ShaderMaterial.new()

	# Only private resources here. The scene and its specimen stay on
	# the main thread. Both materials are ready before the first draw.
	func read() -> void:
		var map: Texture2D = load("res://assets/astra/legend_basalt.png")
		furnace.shader = load("res://shaders/astra/legend_furnace.gdshader")
		furnace.set_shader_parameter("basalt", map)
		furnace.render_priority = 79
		spill.shader = load("res://shaders/astra/legend_spill.gdshader")
		spill.set_shader_parameter("basalt", map)


static func attach(ctx: Dictionary) -> void:
	var effect = load("res://scripts/astra/card_lava.gd").new()
	effect.install(ctx, "lava")


func setup_job() -> Callable:
	return _field.read


func prepare(step: int) -> void:
	match step:
		1:
			_rock = _field.furnace
			_rock.set_shader_parameter("centre", bounds.get_center())
			_rock.set_shader_parameter("span", bounds.size.max(Vector3.ONE * 0.001))
			_rock.set_shader_parameter("from_world", stone.global_transform.affine_inverse())
			_choose_surfaces()
			_bind_surfaces(0, 1)
		2:
			_stream = _field.spill
			material = _stream
			_bind_surfaces(1, 4)
			for item in info.find_children("*", "Label", true, false):
				var tag := item as Label
				if tag.is_visible_in_tree() and tag.size.x > 0.0:
					_labels.append(tag)
					_anchors.append(point(tag) - point(info, Vector2.ZERO))
		3:
			_bind_surfaces(4, 9)
			if _meter:
				print("[astra.legend] lava shells=", inner.get_child_count(), " triangles<=", _triangles)


func _choose_surfaces() -> void:
	# Share the largest existing geometries. No conversion, copying of
	# vertices, GPU readback, or changes to the specimen's materials.
	for node in stone.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.visible and part.mesh and part.get_aabb().size.length() > 0.19 * reach:
			_parts.append(part)
	_parts.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		return a.get_aabb().get_volume() > b.get_aabb().get_volume())


func _bind_surfaces(first: int, last: int) -> void:
	var local := stone.global_transform.affine_inverse()
	for i in range(first, mini(_parts.size(), last)):
		var src := _parts[i]
		var count := 0
		if src.mesh is ArrayMesh:
			var shape := src.mesh as ArrayMesh
			for surface in shape.get_surface_count():
				count += ceili(maxi(shape.surface_get_array_index_len(surface), shape.surface_get_array_len(surface)) / 3.0)
		if _triangles + count > MAX_TRIANGLES:
			continue
		_triangles += count
		var copy := MeshInstance3D.new()
		copy.mesh = src.mesh
		copy.material_override = _rock
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = local * src.global_transform
		inner.add_child(copy)


func touch() -> void:
	_stoke = 1.0
	if _clock < 0.82 or _clock > 9.18:
		_clock = 0.82
	elif _clock > 5.85:
		_again = true


func advance(dt: float) -> void:
	_clock = fposmod(_clock + dt, PERIOD)
	if _again and _clock >= 9.18:
		_clock = 0.82
		_again = false
		_flow = 0.0
	var t := _clock
	_stoke = maxf(0.0, _stoke - 0.89 * dt)
	_extent = smoothstep(1.13, 2.45, t)
	_pool = smoothstep(2.27, 3.94, t)
	_bank_l = smoothstep(3.43, 5.86, t)
	_bank_r = smoothstep(3.79, 6.43, t)
	_pinch = smoothstep(4.21, 5.27, t)
	_cool = smoothstep(4.65, 8.87, t) * (1.0 - 0.68 * _stoke)
	_force = minf(1.0, 0.095 + 0.87 * pulse(t, 0.19, 1.84, 3.75, 6.55) + 0.52 * _stoke)
	_fade = pulse(t, 1.08, 1.33, 7.98, 9.18)
	_flow += dt * (0.08 + 0.92 * _force) * (1.0 - _cool)
	if t < 0.2:
		_flow = 0.0
	_react(t)
	rim = point(info, Vector2.ZERO).y
	_vent = project(bounds.get_center() - Vector3.UP * 0.285 * bounds.size.y)
	_vent.y = minf(_vent.y, rim - 19.0)
	_rock.set_shader_parameter("from_world", stone.global_transform.affine_inverse())
	_rock.set_shader_parameter("flow_s", _flow)
	_rock.set_shader_parameter("spread", pulse(t, 0.04, 1.91, 4.89, 8.04))
	_rock.set_shader_parameter("pressure", _force)
	_stream.set_shader_parameter("pressure", _force)
	_stream.set_shader_parameter("flow_s", _flow)
	_stream.set_shader_parameter("phase", t)
	_stream.set_shader_parameter("vent", _vent)
	_stream.set_shader_parameter("ledge", rim)
	_stream.set_shader_parameter("frame", card.size)
	_stream.set_shader_parameter("extent", _extent)
	_stream.set_shader_parameter("pinch", _pinch)
	_stream.set_shader_parameter("flood", _pool)
	_stream.set_shader_parameter("cooling", _cool)
	_stream.set_shader_parameter("fade", _fade)
	_stream.set_shader_parameter("left_run", _bank_l)
	_stream.set_shader_parameter("right_run", _bank_r)


func _react(t: float) -> void:
	var impact := pulse(t, 2.27, 2.47, 2.53, 3.47)
	var weight := pulse(t, 2.21, 2.82, 6.84, 8.6)
	var sun := pulse(t, 0.31, 1.77, 3.9, 6.3)
	if sun > 0.0:
		pose(title_label, Vector2(0, -2.0 * sun), Vector2(1.0 + 0.025 * sun, 1.0), 0.0, Color.WHITE.lerp(Color(1.48, 0.66, 0.32), sun))
	else:
		release(title_label)
	if weight > 0.0:
		var shove := cos(14.0 * (t - 2.47)) * impact
		pose(info, Vector2(0, weight * 3.8 + shove * 3.2), Vector2(1.0, 1.0 - 0.026 * weight), 0.004 * shove)
	else:
		release(info)
	for i in _labels.size():
		var p := _anchors[i]
		var item := _labels[i]
		var dx := p.x / info.size.x - 0.5
		var delay := absf(dx) * 1.95 + 0.006 * p.y
		var temp := pulse(t - delay, 2.11, 2.54, 4.47, 6.95)
		if temp < 0.001:
			release(item)
			continue
		var glow := Color.WHITE.lerp(Color(1.67, 0.83, 0.51), temp)
		var dip := temp * (4.4 + 2.8 * sin((t - delay) * 5.16)) * (-0.43 if p.y > 61.0 else 1.0)
		pose(item, Vector2(-dx * 11.0 * temp, dip), Vector2(1.0 - 0.041 * temp, 1.0), -0.11 * dx * temp, glow)
	for i in mini(2, buttons.size()):
		var wave := pulse(t - 0.41 * i, 4.18, 5.27, 6.38, 7.93)
		if wave > 0.0:
			var side := 1.0 if i == 0 else -1.0
			var lift := 5.2 + 1.8 * cos(5.5 * (t - 0.39*i))
			pose(buttons[i], Vector2(3.1 * side, -lift) * wave, Vector2(1.0 - 0.048*wave, 1.0), side * wave * 0.055, Color.WHITE.lerp(Color(1.5, 0.84, 0.59), wave))
		else:
			release(buttons[i])


func _light(p: Vector2, axis: Vector2, cross_axis: Vector2, intensity: float, spark := false) -> void:
	if intensity < 0.01:
		return
	var a := axis
	var b := cross_axis
	draw_primitive(PackedVector2Array([p-a-b, p+a-b, p+a+b, p-a+b]),
		PackedColorArray([Color(1 if spark else 0, 0, 0, intensity)]),
		PackedVector2Array([Vector2(2, 0), Vector2(3, 0), Vector2(3, 1), Vector2(2, 1)]))


func _embers(at: Vector2, power: float, spread: float, amount: int, id: float) -> void:
	if power < 0.015:
		return
	for i in amount:
		var j := float(i) + id
		var u := fposmod(seconds * (0.65 + 0.18 * cos(j * 9.4)) + j * 0.617, 1.0)
		var drift := 9.0 * sin(2.45 * j + u * 5.1) + u * (1.0 - u) * 114.0 * cos(j * 2.4)
		var height := 47.0 + 92.0 * (0.5 + 0.5 * sin(j * 2.38))
		var pos := at + Vector2(cos(j * 1.73) * spread + drift, -height * u * u)
		var bright := power * sin(PI*u)
		var r := 1.89 + 1.05 * cos(j * 8.53)
		_light(pos, Vector2(r,0), Vector2(-u, r * (0.93 + 1.1*u)), bright, true)


func _bead(p: Vector2, axis: Vector2, radius: float, warmth: float, alpha: float, id: int) -> void:
	if alpha < 0.01:
		return
	var a := axis
	var b := axis.orthogonal().normalized() * radius
	draw_primitive(PackedVector2Array([p-a-b, p+a-b, p+a+b, p-a+b]),
		PackedColorArray([Color(fposmod(id * 0.311, 1.0), warmth, fposmod(id * 0.699, 1.0), alpha)]),
		PackedVector2Array([Vector2(4, 0), Vector2(5, 0), Vector2(5, 1), Vector2(4, 1)]))


func _drops(t: float) -> void:
	# Thin strands beside the main fall separate under their own weight.
	var dist := maxf(24, rim - _vent.y)
	for i in 6:
		var u := (t - 1.71 - i*0.53) * 1.43
		if u < 0.0 or u > 1.0:
			continue
		var side := 1.0 if i%2 else -1.0
		var pos := _vent + Vector2((21.0 + 8.0 * sin(i*1.72) + 4.0*u) * side, dist * (0.25 + 0.73 * u*u))
		var rad := 4.7 + 1.4 * cos(i * 3.8)
		_light(pos, Vector2(15,0), Vector2(0,20), sin(u*PI)*0.63)
		_bead(pos, Vector2(0.55 * side, rad * (1.2 + u)), rad, 0.89, pulse(u,0,0.35,0.89,1), i)
	# Slugs drop clear of the lower corners. The last, cooler chips break away.
	for i in 16:
		var side := 0.0 if i%2 == 0 else width
		var start := (5.82 if side == 0.0 else 6.31) + i * 0.115
		var u := (t-start) * 1.31
		if u < 0 or u > 1:
			continue
		var rad := 4.8 + 1.92 * sin(i * 3.74)
		var out_x := 1.0 if side == 0.0 else -1.0
		var pos := Vector2(side + out_x * (6.0 + 5.2 * u * cos(i*2.3)), card.size.y + (12.0 if side == 0.0 else 4.0) + u*u*89.0)
		var warm := 0.91 - 0.68 * _cool
		_light(pos, Vector2(18,0), Vector2(0,23), warm*0.71*sin(PI*u))
		_bead(pos, Vector2(0.1, rad * (1.7 + u)), rad, warm, pulse(u,0,0.1,0.64,1), i+6)
	var blast := pulse(t, 2.27, 2.51, 2.61, 3.19)
	if _stoke > 0.0 or blast > 0.0:
		var origin := _vent if _stoke > 0 else Vector2(_vent.x, rim)
		var a := 1.0 - _stoke if _stoke > 0 else (t - 2.27) / 0.92
		for i in 14:
			var vx := sin(2.4 * i) * (112.0 + 25.0*cos(i*3.1))
			var vy := -96.0 - sin(4.2*i) * 68.0
			var u := a * (0.98 + 0.28 * cos(3.2*i))
			if u < 0.0 or u > 1.0:
				continue
			var pos := origin + Vector2(vx*u, vy * u * (1.0-u))
			var axis := Vector2(vx, vy*(1.0 - 2.0*u)).normalized()
			_bead(pos, axis * (4.0 + 1.9*sin(i * 1.82)), 2.3, 0.97-0.42*u, pulse(u,0.0,0.13,0.6,1.0), i)


func _zone(r: Rect2) -> void:
	var a := r.position
	var b := r.end
	draw_primitive(PackedVector2Array([a, Vector2(b.x,a.y), b, Vector2(a.x,b.y)]),
		PackedColorArray([Color.WHITE]),
		PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))


func paint() -> void:
	var core := project(heart)
	_light(core, Vector2(124,0), Vector2(0,123), 0.41 * _force)
	_light(_vent, Vector2(87,0), Vector2(0,57), 0.53 * _force)
	if _fade > 0.001:
		# Four non-overlapping rectangles follow the active area. The labels
		# and the rest of the window pay no procedural shading cost.
		var top := _vent.y - 54.0
		var bottom := rim - 50.0
		if _pinch < 1.0 and top < bottom:
			_zone(Rect2(_vent.x - 64, top, 128, bottom - top))
		_zone(Rect2(-42, bottom, width + 84, 150))
		if _bank_l > 0.0:
			_zone(Rect2(-42, rim + 100, 84, card.size.y-rim-35))
		if _bank_r > 0.0:
			_zone(Rect2(width-42, rim + 100, 84, card.size.y-rim-35))
	var shine := _pool * (1.0 - _cool)
	_drops(_clock)
	_light(Vector2(width/2, rim-8), Vector2(width * 0.72,0), Vector2(0,75), shine * 0.39)
	_embers(_vent, 0.92 * _force, 65.0, 32, 0.0)
	_embers(Vector2(width * 0.5,rim), 0.89 * shine, 0.44 * width, 28, 43.0)
	_embers(Vector2(5, lerpf(rim,card.size.y+16,_bank_l)), _bank_l * shine, 11, 12, 72.0)
	_embers(Vector2(width-5,lerpf(rim,card.size.y+7,_bank_r)), _bank_r * shine, 11, 11, 86.0)
