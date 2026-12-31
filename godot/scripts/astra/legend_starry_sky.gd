# One arc of the Milky Way in card coordinates, seen through two clips.
# The mesh carries the resolved stars. The dome supplies only diffuse light.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const FOLDER := "res://assets/astra/starry/"
var _dome := ShaderMaterial.new()
var _lining := ShaderMaterial.new()
var _stars := ShaderMaterial.new()
var _flecks := ShaderMaterial.new()
var _chart: ArrayMesh
var _window: Node2D
var _paper: Node2D
var _camera: Camera3D
var _studio: SubViewport
var _mask: int
var _background: int
var _clear: bool
var _frame := Vector4.ZERO
var _yaw := 0.
var _angle := .0
var _exposure := .0
var _motion := .0
var _map: Texture2D
var _gas: Texture2D
var _dust: Texture2D
var _seed: int
var _separate: bool
var _tint: Vector3
var spin := .0


func open(stage: Stage, separate: bool, number: int, tint: Vector3) -> void:
	_seed = number
	_separate = separate
	_tint = tint
	_map = Keep.res(FOLDER+"galactic.png")
	_gas = Keep.res(FOLDER+"lagoon.png")
	_dust = Keep.res(FOLDER+"lanterns.png")
	_camera = stage.cam
	_studio = _camera.get_viewport() as SubViewport
	_mask = _camera.cull_mask
	_background = _camera.environment.background_mode
	_clear = _studio.transparent_bg
	# Do this once, before the studio first renders the live find.
	_studio.transparent_bg = true
	_camera.cull_mask = _mask & ~SpecStudio.BACKDROP
	_camera.environment.background_mode = Environment.BG_CLEAR_COLOR


func build() -> void:
	# Follow the same curved arm when laying down small associations of
	# stars. Either end can be the bright one. The gas can drift between them.
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed ^ 0x7d152
	var lo := Vector2(rng.randf_range(42.,116.),rng.randf_range(313.,384.))
	var hi := Vector2(rng.randf_range(227.,314.),rng.randf_range(74.,152.))
	if rng.randf()<.5:
		lo.x = 350.-lo.x
		hi.x = 350.-hi.x
	if rng.randf()<.5:
		var swap := lo
		lo = hi
		hi = swap
	var bow := rng.randf_range(-85.,85.)+17.*(_tint.y-_tint.x)
	var arm := Vector4(lo.x,lo.y,hi.x,hi.y)
	var flow := Vector4(rng.randf(),rng.randf(),bow,rng.randf_range(.77,1.26))
	for m in [_dome,_lining]:
		m.shader = preload("res://shaders/astra_night_dome.gdshader")
		m.set_shader_parameter("galactic",_map)
		m.set_shader_parameter("lagoon",_gas)
		m.set_shader_parameter("grains",_dust)
		m.set_shader_parameter("arm",arm)
		m.set_shader_parameter("flow",flow)
		m.set_shader_parameter("haze",_tint)
	for m in [_stars,_flecks]:
		m.shader = preload("res://shaders/astra_night_stars.gdshader")
	for m in [_dome,_lining,_stars,_flecks]:
		m.set_shader_parameter("split",_separate)
		m.set_shader_parameter("paper",m == _lining or m == _flecks)
	_build_chart(rng,lo,hi,bow)


func _build_chart(rng: RandomNumberGenerator, lo: Vector2, hi: Vector2, bow: float) -> void:
	# Include the corners of the tallest lining throughout a full turn.
	var points := PackedVector2Array()
	var lights := PackedColorArray()
	for i in 1940:
		var mag := rng.randf()
		var flux := .104+.52*mag*mag*mag
		if i<79:
			flux = rng.randf_range(.64,.98)
		var p := Vector2(175,281)+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*466.
		points.append(p)
		lights.append(Color(flux,rng.randf(),rng.randf(),rng.randf()))
	# Small knots along the rift, loose associations and close pairs.
	# Keep them on the same indexed draw as the rest of the sky.
	var axis := (hi-lo).normalized()
	for j in 64:
		var t := rng.randf_range(-.45,1.52)
		var at := lo.lerp(hi,t) - axis.orthogonal()*(bow*sin(PI*minf(1.5,t))+rng.randfn(0.,38.))
		if j<10:
			at = Vector2(rng.randf_range(18.,332.),rng.randf_range(68.,390.))
		elif j<16:
			at = Vector2(rng.randf_range(18.,332.),rng.randf_range(414.,522.))
		elif j>=38:
			# Keep some small stars on the outer veil at any angle of turn.
			at = Vector2(174.,229.)+Vector2.from_angle((j+rng.randf())*TAU/26.)*rng.randf_range(201.,337.)
		var radius := rng.randf_range(5.,21.)
		var count := rng.randi_range(6,14) if j>=38 else rng.randi_range(10,27)
		for i in count:
			var p := at + Vector2(rng.randfn(),rng.randfn())*radius
			var flux := rng.randf_range(.067,.37)
			if i==0:
				flux = rng.randf_range(.56,.96)
				p = at
			elif i==1:
				flux = rng.randf_range(.33,.56)
				p = at + Vector2.from_angle(TAU*rng.randf())*rng.randf_range(2.2,7.)
			points.append(p)
			lights.append(Color(flux,rng.randf(),rng.randf(),rng.randf()))
	_chart = _mesh(points,lights)


static func _mesh(points: PackedVector2Array, lights: PackedColorArray) -> ArrayMesh:
	var xy := PackedVector2Array()
	var tex := PackedVector2Array()
	var ink := PackedColorArray()
	var faces := PackedInt32Array()
	var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	for i in points.size():
		var first := xy.size()
		for q: Vector2 in corners:
			xy.append(points[i]+q)
			tex.append(q)
			ink.append(lights[i])
		faces.append_array([first,first+1,first+2,first,first+2,first+3])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = xy
	data[Mesh.ARRAY_TEX_UV] = tex
	data[Mesh.ARRAY_COLOR] = ink
	data[Mesh.ARRAY_INDEX] = faces
	var chart := ArrayMesh.new()
	chart.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return chart


func shade_words(labels: PackedVector4Array, count: int) -> void:
	for m in [_lining,_flecks]:
		m.set_shader_parameter("words",count)
		m.set_shader_parameter("ink",labels)


func _layer(parent: Node, index: int, ground: Material, lights: Material, painter: Callable) -> Node2D:
	var plate := Node2D.new()
	plate.material = ground
	plate.draw.connect(painter)
	parent.add_child(plate)
	parent.move_child(plate,index)
	var chart := MeshInstance2D.new()
	chart.mesh = _chart
	chart.material = lights
	plate.add_child(chart)
	return plate


func setup(stage: Stage) -> void:
	_yaw = stage.stone.rotation.y
	_window = _layer(stage.view,0,_dome,_stars,_overhead)
	_paper = _layer(stage.info,1,_lining,_flecks,_underfoot)


func _overhead() -> void:
	_window.draw_rect(Rect2(0,0,_frame.x,_frame.z+Reveal.INFO_R),Color.WHITE)


func _underfoot() -> void:
	_paper.draw_rect(Rect2(.0,_frame.z,_frame.x,_frame.y-_frame.z),Color.WHITE)


func advance(stage: Stage, dt: float, dim: float, sun: Vector4, wave: Vector3) -> void:
	var shape := Vector4(stage.width,stage.card.size.y,stage.rim,Reveal.CARD_R)
	if _frame != shape:
		_frame = shape
		_window.transform = stage.view.get_global_transform().affine_inverse()*stage.get_global_transform()
		_paper.transform = stage.info.get_global_transform().affine_inverse()*stage.get_global_transform()
		for m in [_dome,_lining,_stars,_flecks]:
			m.set_shader_parameter("frame",shape)
		_window.queue_redraw()
		_paper.queue_redraw()
	# Integrate actual motion, not the mouse delta. Works on auto-rotating
	# crystals and on specimens with a preferred front that sway back round.
	var yaw := stage.stone.rotation.y
	var delta := angle_difference(_yaw,yaw)
	_yaw = yaw
	var speed := clampf(delta/maxf(.001,dt),-12.,12.)
	_motion = lerpf(_motion,speed,1.-exp(-dt*13.))
	spin = smoothstep(1.38,7.5,absf(_motion))
	var trace := .42*spin*signf(_motion)
	_exposure = lerpf(_exposure,trace,1.-exp(-dt*(6.8 if absf(trace)>absf(_exposure) else 3.25)))
	_angle += delta*(.025+.132*smoothstep(.57,3.8,absf(_motion)))
	var roll := Vector4(_angle,_exposure,stage.seconds,dim)
	for m in [_dome,_lining,_stars,_flecks]:
		m.set_shader_parameter("turn",roll)
	for m in [_dome,_lining]:
		m.set_shader_parameter("sun",sun)
	for m in [_lining,_flecks]:
		m.set_shader_parameter("wave",wave)


func restore() -> void:
	for layer in [_window,_paper]:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
	if is_instance_valid(_studio):
		_studio.transparent_bg = _clear
	if is_instance_valid(_camera):
		_camera.cull_mask = _mask
		if _camera.environment:
			_camera.environment.background_mode = _background
