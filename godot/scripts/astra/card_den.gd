extends "res://scripts/astra/legend_display.gd"

var _head: Node3D
var _jaw: Node3D
var _wake := 0.0
var _attack := 0.0
var _growl := 0.0
var _eye := Vector2.ZERO


# Join the sculpt into two buffers, leaving only the jaw articulated.
class Totem extends Materials:
	var skull: ArrayMesh
	var chin: ArrayMesh
	var fur := ShaderMaterial.new()

	func read() -> void:
		super.read()
		fur.shader = load("res://shaders/astra_den_fur.gdshader")
		fur.render_priority = -72
		var skull_parts := SurfaceTool.new()
		var jaw_parts := SurfaceTool.new()
		for st in [skull_parts,jaw_parts]: st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var umber := Color("47291e")
		var soot := Color("1f1217")
		var black := Color("0d0911")
		var ochre := Color("a96c3e")
		var ivory := Color("edcd87")
		oval(skull_parts,Vector3(0,0,-0.46),Vector3(1.11,1.04,1.21),umber)
		oval(skull_parts,Vector3(0,-0.54,-1.23),Vector3(1.48,1.23,1.27),soot)
		oval(skull_parts,Vector3(0,0.06,0.64),Vector3(0.39,0.41,0.68),ochre,-0.21)
		oval(skull_parts,Vector3(0,-0.052,1.32),Vector3(0.34,0.226,0.184),black)
		oval(skull_parts,Vector3(0,-0.374,0.79),Vector3(0.45,0.19,0.56),black)
		oval(jaw_parts,Vector3(0,-0.12,0.52),Vector3(0.438,0.208,0.69),umber)
		oval(jaw_parts,Vector3(0,0.01,0.59),Vector3(0.34,0.115,0.6),Color("881f25"))
		for side in [-1.0,1.0]:
			var s := float(side)
			oval(skull_parts,Vector3(s*0.82,0.71,-0.54),Vector3(0.35,0.35,0.24),umber)
			oval(skull_parts,Vector3(s*0.84,0.75,-0.409),Vector3(0.217,0.226,0.154),soot)
			oval(skull_parts,Vector3(s*0.61,-0.28,0.11),Vector3(0.39,0.534,0.48),umber)
			oval(skull_parts,Vector3(s*0.45,0.224,0.452),Vector3(0.279,0.197,0.161),black)
			oval(skull_parts,Vector3(s*0.435,0.207,0.582),Vector3(0.11,0.074,0.062),Color("ffb735"))
			oval(skull_parts,Vector3(s*0.427,0.21,0.639),Vector3(0.033,0.05,0.021),black)
			oval(skull_parts,Vector3(s*0.465,0.416,0.386),Vector3(0.406,0.176,0.3),umber,0.0,0.29*s)
			oval(skull_parts,Vector3(s*0.21,-0.205,1.068),Vector3(0.303,0.234,0.283),ochre)
			oval(skull_parts,Vector3(s*0.155,-0.07,1.472),Vector3(0.08,0.06,0.041),Color.BLACK)
			oval(skull_parts,Vector3(s*0.325,-0.533,1.057),Vector3(0.085,0.198,0.09),ivory,-0.2,0.0,true)
			oval(jaw_parts,Vector3(s*0.24,0.116,1.039),Vector3(0.064,0.14,0.074),ivory,PI,0.0,true)
		skull = skull_parts.commit()
		chin = jaw_parts.commit()

	func oval(st: SurfaceTool, pos: Vector3, size: Vector3, color: Color, tilt := 0.0, turn := 0.0, tooth := false) -> void:
		var rot := Basis(Vector3.BACK,turn)*Basis(Vector3.RIGHT,tilt)
		for j in 9:
			for i in 16:
				for corner in [0,1,2,2,1,3]:
					var a := TAU*float(i+int(corner)%2)/16.0
					var t := float(j+int(corner>=2))/9.0
					var b := PI*(t-0.5)
					var r := t if tooth else cos(b)
					var n := Vector3(cos(a)*r,sin(b),sin(a)*r)
					st.set_normal(rot*(n/size).normalized())
					st.set_color(color)
					st.add_vertex(pos+rot*(n*size))

static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_den.gd").new()
	fx.layers = Totem.new()
	fx.start(ctx,"den",["breath","rake"])


func prepare(step: int) -> void:
	super.prepare(step)
	if step != 3: return
	var model := layers as Totem
	_head = MeshInstance3D.new()
	_jaw = MeshInstance3D.new()
	_head.visible = false
	cam.add_child(_head)
	_head.add_child(_jaw)
	for piece: MeshInstance3D in [_head,_jaw]:
		piece.mesh = model.skull if piece == _head else model.chin
		piece.material_override = model.fur
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jaw.position = Vector3(0,-0.43,0.12)


func advance(dt: float) -> void:
	var age := seconds-cue_at
	_attack = pulse(age,0.0,0.22,0.64,1.97)
	update_display(8.0,_attack)
	if pace >= 0.39 and pace-dt<0.39: sound(0,-9.0,0.89+tune*0.13)
	_wake = maxf(_attack,pulse(pace,0.18,1.28,3.8,5.98))
	_growl = maxf(pulse(pace,1.34,1.89,2.38,3.38),pulse(age,0.0,0.22,0.71,1.46))
	layers.set_all("wake",_wake)
	_head.visible = _wake > 0.002 and is_visible_in_tree()
	if not _head.visible: return
	var vp := cam.get_viewport().get_visible_rect().size
	var depth := clampf(-cam.to_local(stone.global_position).z+reach*0.75,2.0,30.0)
	var unit := cam.project_position(Vector2.ZERO,depth).distance_to(cam.project_position(Vector2(0,vp.y),depth))
	var center := Vector2(0.27+0.026*sin(seconds*1.6)+0.039*_attack,0.326+0.027*sin(seconds*2.7))
	_head.global_position = cam.project_position(center*vp,depth)
	_head.scale = Vector3.ONE*unit*(0.132+0.018*_attack)*(0.65+0.35*_wake)
	_head.rotation = Vector3(-0.15+0.21*_growl,0.53+0.16*sin(seconds*1.76)-0.25*_attack,0.11*cos(seconds*2.0))
	_jaw.rotation.x = 0.019+_growl*(0.529+0.039*sin(45.0*seconds))
	(layers as Totem).fur.set_shader_parameter("strength",_wake)
	_eye = point(view,center)


func touch() -> void:
	if press(1.05): sound(1,-8.0,0.87+0.16*contact.x/width)


func paint() -> void:
	bezel()
	if _attack > 0.0:
		tile(Vector2(width*0.5,rim*0.5),Vector2(width*0.5,rim*0.5),2.0)
	for i in 23:
		var t := fposmod(seconds*0.24+i*0.618,1.0)
		tile(Vector2(width*(0.51+0.403*sin(8.3*i+t)),rim*(0.96-0.77*t)),Vector2(2,5),4.0,Color(1,1,1,sin(t*PI)*_wake),0.38*cos(t+i))


func _exit_tree() -> void:
	if is_instance_valid(_head): _head.queue_free()
	super._exit_tree()
