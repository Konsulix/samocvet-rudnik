# A line of animals painted in ochre. As on CardDen, the distance walked
# advances the eight poses of the feet. No animal turns over mid-stride.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const Sound := preload("res://scripts/astra/legend_den_sound.gd")
const STRIDE := [0.50,0.50,1.10,0.75,0.60,0.45,0.60]
const ASPECT := [1.54,1.43,1.34,1.23,1.86,1.35,1.12]
const ENTRIES := [0,3,6,1,3,5,4,2,6,3]
const SLOTS := 5
const MARKS := 4

var rock := ShaderMaterial.new()
var layer: Node2D
var lamps := Vector2.ONE
var _panel: Control
var _old: StyleBox
var _slab: StyleBox
var _rng := RandomNumberGenerator.new()
var _walk := PackedVector4Array()
var _figures := PackedVector4Array()
var _printing := PackedVector4Array()
var _signs := PackedVector4Array()
var _progress := PackedFloat32Array()
var _index := 4
var _stamp := 0
var _answer := INF
var _spot := Vector2.ZERO
var _hand_at := -5.0
var _stride := 1.0
var _pace := 0.0
var _last_size := Vector2.ZERO
var _band := 58.0


func fit(info: Control) -> void:
	# Leave uninscribed stone for the procession. Keep the original bottom
	# margin and let Reveal's own height limit handle short windows.
	_panel = info
	_old = info.get_theme_stylebox("panel")
	_slab = _old.duplicate()
	_band = clampf(info.get_viewport_rect().size.y*0.085-9.0,45.0,64.0)
	_slab.content_margin_top = _band
	info.add_theme_stylebox_override("panel",_slab)


func build() -> void:
	rock.shader = preload("res://shaders/astra_cave_wall.gdshader")


func setup(number: int) -> void:
	_rng.seed = number^171412
	rock.set_shader_parameter("stone",Keep.res("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
	rock.set_shader_parameter("relief",Keep.res("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
	rock.set_shader_parameter("pigment",Keep.res("res://assets/astra/den/paintings.png"))
	rock.set_shader_parameter("bear",Keep.res("res://assets/astra/den/shadow.png"))
	_walk.resize(SLOTS)
	_figures.resize(SLOTS)
	_progress.resize(SLOTS)
	_printing.resize(MARKS)
	_signs.resize(MARKS)
	layer = Node2D.new()
	layer.name = "Ochre"
	layer.material = rock
	layer.draw.connect(_paint)
	_panel.add_child(layer)
	_panel.move_child(layer,1)


func _paint() -> void:
	layer.draw_rect(Rect2(Vector2.ZERO,_panel.size),Color.WHITE)


func _start(i: int, n: int, x: float) -> void:
	var height := (_band-9.0)*_rng.randf_range(0.82,1.0)
	if n==3 or n==4:
		height *= 0.83
	var width := minf(82.0,height*float(ASPECT[n]))
	_walk[i] = Vector4(x,_band-6.0+_rng.randf_range(-2.2,1.4),width,width/float(ASPECT[n]))
	_progress[i] = _rng.randf_range(0.0,7.99)
	_figures[i] = Vector4(n,int(_progress[i]),-1.0 if n==0 else 1.0,_rng.randf_range(0.91,1.0))


func _herd(dt: float, visit: Visit) -> void:
	var w := _panel.size.x
	if _last_size.x!=w:
		_start(0,0,w*0.625)
		_start(1,3,w*0.371)
		_start(2,6,w*0.124)
		_start(3,1,w*0.914)
		_start(4,2,-w*0.157)
	var stop := 1.0-visit.brace
	_stride = move_toward(_stride,maxf(stop*stop,visit.run*4.53),dt*(13.0 if visit.run>0.4 else 6.7))
	_pace += _stride*dt
	var distance := (15.83+0.97*sin(_pace*0.87))*dt*_stride
	var left := 0.0
	for i in SLOTS:
		var b := _walk[i]
		var f := _figures[i]
		var n := int(f.x)
		b.x += distance
		left = minf(left,b.x-0.5*b.z)
		_progress[i] = fposmod(_progress[i]+8.0*distance/(float(STRIDE[n])*b.z),8.0)
		f.y = floorf(_progress[i])
		_walk[i] = b
		_figures[i] = f
	for i in SLOTS:
		if _walk[i].x-0.5*_walk[i].z>w+1.0:
			_start(i,ENTRIES[_index],left-49.0-_rng.randf_range(4.0,15.0))
			_index = (_index+1)%ENTRIES.size()
	rock.set_shader_parameter("walk",_walk)
	rock.set_shader_parameter("figures",_figures)


func _imprint(p: Vector2, now: float, paw: bool) -> void:
	var turn := _rng.randf_range(-0.177,0.205)
	var size := (0.984 if not paw else 1.083)*minf(_band,64.0)
	var picture := _rng.randi_range(4,6) if paw else (0 if _stamp==0 else _rng.randi_range(0,3))
	_printing[_stamp] = Vector4(p.x,p.y,size,now)
	_signs[_stamp] = Vector4(cos(turn),sin(turn),picture,_rng.randf())
	_stamp = (_stamp+1)%MARKS
	rock.set_shader_parameter("prints",_printing)
	rock.set_shader_parameter("signs",_signs)


func paint_hand(p: Vector2, now: float, sound: Sound) -> void:
	if now-_hand_at<0.44:
		return
	_hand_at = now
	var w := _panel.size.x
	var at := p.clamp(Vector2(33.0,_band*0.51),Vector2(w-33.0,_panel.size.y-88.0))
	_imprint(at,now,false)
	_spot = at + Vector2(1.0 if at.x<w*0.5 else -1.0,0.0)*_band*1.04
	_spot.y = clampf(at.y+_rng.randf_range(-6.,6.),0.56*_band,_panel.size.y-89.)
	_answer = now+_rng.randf_range(0.81,1.28)
	sound.play("den_spray",-12.5,1.42)
	Sfx.buzz(12)


func advance(now: float, dt: float, visit: Visit, sound: Sound) -> void:
	if now>=_answer:
		_answer = INF
		_imprint(_spot,now,true)
		sound.play("den_paw",-15.8,0.517,0)
		sound.play("den_step",-16.6,0.596,0)
		sound.play("den_paw",-15.0,0.61,1)
		Sfx.buzz(24)
	var a := 0.844+0.077*sin(now*7.3)+0.05*sin(now*17.9)+0.023*sin(now*31.0)
	var b := 0.81+0.085*sin(now*6.86+2.1)+0.055*sin(now*15.1+0.7)+0.019*sin(now*28.0+1.3)
	lamps = Vector2(a,b)*(1.0-0.71*visit.duck)
	_herd(dt,visit)
	rock.set_shader_parameter("phase",Vector4(now,lamps.x,lamps.y,visit.brace))
	if _last_size!=_panel.size:
		_last_size = _panel.size
		rock.set_shader_parameter("size",_last_size)
		rock.set_shader_parameter("ledge",_band)
		layer.queue_redraw()
	rock.set_shader_parameter("cast",Vector4(visit.shadow,visit.side,visit.rear,visit.rumple))


func restore() -> void:
	if is_instance_valid(layer) and not layer.is_queued_for_deletion():
		layer.queue_free()
	if is_instance_valid(_panel) and _panel.get_theme_stylebox("panel")==_slab:
		_panel.add_theme_stylebox_override("panel",_old)
