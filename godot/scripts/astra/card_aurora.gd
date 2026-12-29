# Northern lights. The rear curtain meets its reflection on the fjord.
# The nearer one winds around the rotating find, open towards the viewer.
extends "res://scripts/astra/legend_display.gd"

var _veil: MeshInstance3D
var _panel: Node2D
var _night: ColorRect
var _lean := Vector2.ZERO


class Solar extends Materials:
	var veil := ShaderMaterial.new()
	var night := ShaderMaterial.new()

	func read() -> void:
		super.read()
		veil.shader = load("res://shaders/astra_aurora_veil.gdshader")
		veil.render_priority = 84
		night.shader = load("res://shaders/astra_aurora_night.gdshader")

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key,value)
		veil.set_shader_parameter(key,value)
		night.set_shader_parameter(key,value)


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_aurora.gd").new()
	fx.layers = Solar.new()
	fx.start(ctx, "aurora", ["wind", "spark"])


func prepare(step: int) -> void:
	super.prepare(step)
	match step:
		1:
			var silk := PlaneMesh.new()
			silk.orientation = PlaneMesh.FACE_Z
			silk.subdivide_width = 222
			silk.subdivide_depth = 8
			_veil = MeshInstance3D.new()
			_veil.visible = false
			_veil.mesh = silk
			_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_veil.material_override = (layers as Solar).veil
			_veil.custom_aabb = AABB(-Vector3.ONE*1.6,Vector3.ONE*3.2)
			cam.add_child(_veil)
		3:
			# Below every word and hit area, after the slate.
			_panel = Node2D.new()
			info.add_child(_panel)
			info.move_child(_panel,mini(1,info.get_child_count()-1))
			_night = ColorRect.new()
			_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_night.material = (layers as Solar).night
			_panel.add_child(_night)


func advance(dt: float) -> void:
	var t := seconds-cue_at
	var force := pulse(t,0.0,0.31,0.58,2.38)
	update_display(14.4,force)
	var g := Input.get_gravity()
	var target := Vector2(sin(seconds*0.49),cos(seconds*0.67))*0.73
	if g.length_squared() > 0.25:
		var normal := g.normalized()
		target = Vector2(normal.x,normal.z)*1.3
	_lean = _lean.lerp(target,1.0-exp(-5.4*dt))
	layers.set_all("lean",_lean)
	layers.set_all("summit",project(source))
	_night.size = info.size
	_veil.position = cam.to_local(stone.to_global(bounds.get_center()))
	var diameter := reach*stone.global_basis.get_scale().length()/sqrt(3.0)
	var ratio := bounds.size.y/reach
	_veil.scale = Vector3(diameter,diameter*lerpf(0.61,1.0,ratio),diameter)
	_veil.visible = is_visible_in_tree()
	if pace >= 0.38 and pace-dt < 0.38:
		sound(0,-14.5,0.96+tune*0.085)
	elif pace >= 7.5 and pace-dt < 7.5:
		sound(0,-16.0,1.05-tune*0.14,0.35)


func touch() -> void:
	if press(1.05):
		sound(1,-12.5,0.92+0.16*contact.x/width)


func paint() -> void:
	bezel()
	var t := seconds-cue_at
	if t > 2.45: return
	var aim := project(source)
	var lift := smoothstep(0.0,0.76,t)
	var where := contact.lerp(aim,lift)
	where.y -= 32.0*t*t
	if where.y > 55.0 and where.x > 8.0 and where.x < width-8.0:
		tile(where,Vector2(49.0,71.0),2.0,Color(1.0,1.0,1.0,pulse(t,0.0,0.17,0.28,1.04)))
	for i in 18:
		var age := t - float(i%7)*0.064
		if age < 0.0 or age > 1.94: continue
		var point := contact.lerp(aim,smoothstep(0.03,1.4,age))
		point += Vector2.from_angle(i*2.4+tune+age*1.65)*(6.0+58.0*age)
		point.y -= 42.0*age*age
		var fade := pulse(age,0.02,0.26,0.52,1.9)
		if point.x < 9 or point.x > width-9 or point.y < 60 or point.y > rim-6: continue
		tile(point,Vector2(6.5,9.0),2.0,Color(1.0,1.0,1.0,fade*0.89))


func _exit_tree() -> void:
	if is_instance_valid(_veil) and not _veil.is_queued_for_deletion(): _veil.queue_free()
	if is_instance_valid(_panel) and not _panel.is_queued_for_deletion(): _panel.queue_free()
	super._exit_tree()
