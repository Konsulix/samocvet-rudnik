# Independent crossings on the rock. A painter may put a whole mammoth
# behind the lettering, with a much smaller hunt going the other way.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const Sound := preload("res://scripts/astra/legend_den_sound.gd")
const STRIDE := [0.50,0.50,1.10,0.75,0.60,0.45,0.60]
const ASPECT := [1.54,1.43,1.34,1.23,1.86,1.35,1.12]
const SMALL := [2,3,6,4,6,3,1]
const LARGE := [0,5,1,0,2,5,4]
const SLOTS := 4
const MARKS := 4

class Walker:
	var heading: float
	var feet: float
	var slope: float
	var speed: float
	var stride: float
	var gait: float
	var startle: float
	var pace := 1.0
	var away := true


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
var _herds := RandomNumberGenerator.new()
var _animals: Array[Walker] = []
var _wait := Vector2.ZERO
var _stamp := 0
var _answer := INF
var _spot := Vector2.ZERO
var _hand_at := -5.0
var _last_size := Vector2.ZERO
var _band := 58.0


func fit(info: Control) -> void:
	# Keep the existing spacing of the type and the height of the window.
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
	_herds.seed = number^0x431d
	rock.set_shader_parameter("stone",Keep.res("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
	rock.set_shader_parameter("relief",Keep.res("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
	rock.set_shader_parameter("pigment",Keep.res("res://assets/astra/den/paintings.png"))
	rock.set_shader_parameter("bear",Keep.res("res://assets/astra/den/shadow.png"))
	_walk.resize(SLOTS)
	_figures.resize(SLOTS)
	for i in SLOTS:
		_animals.append(Walker.new())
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


func _start(i: int, n: int, x: float, heading: float, width: float, top: float, speed: float) -> void:
	var a := _animals[i]
	a.away = false
	a.gait = _herds.randf_range(0.0,8.0)
	a.stride = width*float(STRIDE[n])
	a.speed = speed
	a.pace = 1.0
	a.startle = _herds.randf_range(0.86,1.28)
	a.heading = heading
	a.slope = _herds.randf_range(-.044,.044)
	var height := width/float(ASPECT[n])
	# Don't let the feet of the distant hunters appear to ride the back
	# of the larger animal as their paths cross in the middle.
	if i<2:
		a.feet = clampf(top+height,height+4.,_band*.79)
	else:
		a.feet = clampf(top+height,height+_band*.87,_panel.size.y-66.)
	_walk[i] = Vector4(x,a.feet,width,height)
	# The bear's source sheet faces left. Never flip a walker on screen.
	_figures[i] = Vector4(n,floorf(a.gait),heading*(-1.0 if n==0 else 1.0),_herds.randf_range(.85,1.0))


func _crossing(i: int, initial := false) -> void:
	var w := _panel.size.x
	var large := i==2
	var choices := LARGE if large else SMALL
	var n: int = choices[_herds.randi_range(0,choices.size()-1)]
	var heading := 1.0 if _herds.randf()<.5 else -1.0
	if large and (initial or _herds.randf()<.67):
		heading = -_animals[0].heading
	var pair := _herds.randf() < (.24 if large else (.78 if initial else .47))
	var width := w*(_herds.randf_range(.302,.411) if large else _herds.randf_range(.142,.226))
	var tallest := _panel.size.y-66.-_band*.87 if large else _band*.79-4.
	width = minf(width,float(ASPECT[n])*tallest)
	var top := _band*(_herds.randf_range(.87,1.24) if large else _herds.randf_range(.09,.28))
	var speed := _herds.randf_range(13.6,20.8)
	if n==2 or n==3:
		speed *= 1.47
	var x := -width*.5-2.
	if initial:
		x = w*(_herds.randf_range(.19,.362) if large else _herds.randf_range(.268,.497))
	_start(i,n,x if heading>0. else w-x,heading,width,top,speed)
	if pair:
		var mate := n if _herds.randf()<.36 and n!=3 and n!=4 else (3 if n!=3 else 6)
		var small := minf(width*_herds.randf_range(.59,.87),tallest*float(ASPECT[mate]))
		x -= .5*(width+small)+_herds.randf_range(2.,16.)
		var other := top+_herds.randf_range(-8.,17.)+.33*(width-small)
		_start(i+1,mate,x if heading>0. else w-x,heading,small,maxf(5.,other),speed*_herds.randf_range(.81,1.01))
	else:
		_animals[i+1].away = true
		_walk[i+1] = Vector4.ZERO
	_wait[i>>1] = _herds.randf_range(.28,3.8)


func _herd(dt: float, visit: Visit) -> void:
	var w := _panel.size.x
	for k in 2:
		var first := 2*k
		if _last_size.x!=w:
			_crossing(first,true)
		elif _animals[first].away and _animals[first+1].away:
			_wait[k] -= dt
			if _wait[k]<=0. and visit.run<.15:
				_crossing(first)
	var stop := 1.0-visit.brace
	for i in SLOTS:
		var a := _animals[i]
		if a.away:
			continue
		var b := _walk[i]
		var f := _figures[i]
		var pace := maxf(stop*stop,visit.run*4.53*a.startle)
		a.pace = move_toward(a.pace,pace,dt*a.startle*(13.0 if visit.run>.4 else 6.7))
		var distance := a.speed*dt*a.pace
		if i%2==1 and not _animals[i-1].away:
			# A startled follower can catch up but not run through its
			# companion. Plant its feet according to the actual travel.
			var lead := _walk[i-1]
			var room := (lead.x-b.x)*a.heading-.5*(lead.z+b.z)
			distance = minf(distance,maxf(0.,room))
		b.x += a.heading*distance
		if (b.x-w*.5)*a.heading>(w+b.z)*.5+1.:
			a.away = true
			_walk[i] = Vector4.ZERO
			continue
		a.gait = fposmod(a.gait+8.*distance/a.stride,8.)
		b.y = maxf(b.w+1.,a.feet+(b.x-w*.5)*a.slope-.014*b.w*cos(a.gait*PI*.5))
		f.y = floorf(a.gait)
		_walk[i] = b
		_figures[i] = f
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
