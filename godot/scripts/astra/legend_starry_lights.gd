# Constellations are in lining coordinates. The player's stars fade
# together, the stones that fell from the sky stay between drawings.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Sound := preload("res://scripts/astra/legend_starry_sound.gd")
const MAX_LINKS := 12
const MAX_FALLEN := 18
const END := 12.
const TRAVEL := 1.36
var _material := ShaderMaterial.new()
var _figure: Node2D
var _streak: Node2D
var _time := .0
var _rng := RandomNumberGenerator.new()
var _fallen := PackedVector2Array()
var _links := PackedVector4Array()
var _next_meteor := 1.39
var _meteor := -20.
var _from: Vector2
var _to: Vector2
var _duration := .6
var _hue := .0
var _size := Vector2.ZERO
var _runner := -20.
var _next_rim := 15.1
var _direction := 1.
var _start := .0
var _rim: Node2D
var _tail: Node2D
var _perimeter := .0
var _top := .0
var _flash := false
var runner := Vector3.ZERO
var blocked := false
var intensity := 1.


func build() -> void:
	_material.shader = preload("res://shaders/astra_night_pin.gdshader")


func brush() -> ShaderMaterial:
	return _material


func _layer(parent: Node, at: int, draw_it: Callable, mat: Material) -> Node2D:
	var node := Node2D.new()
	node.visible = false
	node.material = mat
	node.draw.connect(draw_it)
	parent.add_child(node)
	if at>=0:
		parent.move_child(node,at)
	return node


func setup(stage: Stage, number: int) -> void:
	_rng.seed = number^0x519b
	_figure = _layer(stage.info,2,_paint,_material)
	_streak = _layer(stage.view,1,_meteor_paint,_material)
	_tail = _layer(stage,-1,_tail_paint,FxLayer.add_material())
	_rim = _layer(stage,-1,_edge,_material)


static func flare(n: Node2D, p: Vector2, extent: Vector2, hue: float, power: float,
		mode := .0, age := .0, tilt := .0) -> void:
	if power<.005 or extent.x<.01 or extent.y<.01:
		return
	n.draw_set_transform(p,tilt)
	n.draw_rect(Rect2(-extent,extent*2.), Color(mode,hue,age,minf(1.,power)))
	n.draw_set_transform(Vector2.ZERO)


func all_fallen() -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in _fallen:
		points.append(p+Vector2(0.,_top))
	return points


func land(at: Vector2) -> void:
	_fallen.append(at-Vector2(0.,_top))
	if _fallen.size()>MAX_FALLEN:
		_fallen.remove_at(0)


func light(stage: Stage, at: Vector2, sound: Sound) -> void:
	var p := at-Vector2(0.,stage.rim)
	if not Rect2(11.,7.,stage.width-22.,stage.info.size.y-14.).has_point(p):
		return
	for button in stage.buttons:
		if not is_instance_valid(button) or not button.is_visible_in_tree():
			continue
		var b := Rect2(stage.point(button,Vector2.ZERO),button.size)
		if b.grow(4.).has_point(at):
			return
	var snapped := false
	for star in _fallen:
		if star.distance_to(p)<18.:
			p = star
			snapped = true
			break
	for previous in _links:
		var old := Vector2(previous.x,previous.y)
		if old.distance_to(p)<8.:
			p = old
			break
	var radius := 10.1+_rng.randf_range(.0,7.6)
	var point := Vector4(p.x,p.y,_time,-radius if snapped else radius)
	if not _links.is_empty():
		var last := _links[-1]
		if _time-last.z>END-2.:
			_links.clear()
		elif p.distance_to(Vector2(last.x,last.y))<1.:
			return
	_links.append(point)
	if _links.size()>MAX_LINKS:
		_links.remove_at(0)
	_next_rim = maxf(_next_rim,_time+3.1)
	_next_meteor = maxf(_next_meteor,_time+3.35)
	sound.pin(p,snapped)


func _paint() -> void:
	for p in _fallen:
		var glow := .78+.15*sin(1.71*_time+p.x)
		flare(_figure,p,Vector2(25.,21.),.13,glow,.0,.0,.183)
		flare(_figure,p,Vector2(20.,4.),.48,.41,.6)
	if _links.is_empty():
		return
	var fade := intensity*(1.-smoothstep(END-2.,END,_time-_links[-1].z))
	for i in _links.size():
		var star := _links[i]
		var at := Vector2(star.x,star.y)
		var age := _time-star.z
		var twinkle := .86+.12*cos(_time*1.52+star.y)
		var rise := 1.-smoothstep(.0,.56,age)
		var power := (.43+.022*absf(star.w)+rise*.58)*twinkle*fade
		var colour := .13 if star.w<0. else .71+.21*sin(at.x)
		if i>0:
			var before := _links[i-1]
			var a := Vector2(before.x,before.y)
			var dir := at-a
			var u := clampf(age/(.133+dir.length()*.0012),.0,1.)
			var tip := a+dir*(1.-(1.-u)*(1.-u))
			var span := .5*tip.distance_to(a)
			var pulse := .5-.5*cos(age*3.1)
			flare(_figure,(tip+a)*.5,Vector2(span,4.4),colour,.95*fade,.2,pulse,dir.angle())
			if u<1.:
				flare(_figure,tip,Vector2.ONE*8.,colour,fade,.0)
		var r := absf(star.w)*(1.+rise*.74)
		flare(_figure,at,Vector2(r,r*1.24),colour,power,.0,.0,.24)
		if rise>.0:
			flare(_figure,at,Vector2.ONE*(7.+14.*(1.-rise)),colour,rise*.52,.8)


func _meteor_paint() -> void:
	var u := (_time-_meteor)/_duration
	var dir := _to-_from
	var at := _from.lerp(_to,u)
	var extent := 0.29*dir.length()*smoothstep(.0,.42,u)
	var power := Stage.pulse(u,.0,.23,.55,1.)*.88
	flare(_streak,at-dir.normalized()*extent,Vector2(extent,6.7),_hue,power,.4,.0,dir.angle())


# Length in points along the actual rounded brass, clockwise from the
# end of the upper left corner. Straight lines and arcs share a tangent.
func _edge_at(s: float) -> Vector2:
	var h := Reveal.CARD_PAD*.5
	var r := Reveal.CARD_R-h
	var a := Vector2(h,h)
	var b := _size-a
	var corner := r*PI*.5
	var w := b.x-a.x-2.*r
	var tall := b.y-a.y-2.*r
	var d := fposmod(s,_perimeter)
	if d<w: return Vector2(a.x+r+d,a.y)
	d -= w
	if d<corner: return Vector2(b.x-r,a.y+r)+r*Vector2.from_angle(d/r-PI*.5)
	d -= corner
	if d<tall: return Vector2(b.x,a.y+r+d)
	d -= tall
	if d<corner: return Vector2(b.x-r,b.y-r)+r*Vector2.from_angle(d/r)
	d -= corner
	if d<w: return Vector2(b.x-r-d,b.y)
	d -= w
	if d<corner: return Vector2(a.x+r,b.y-r)+r*Vector2.from_angle(d/r+PI*.5)
	d -= corner
	if d<tall: return Vector2(a.x,b.y-r-d)
	return Vector2(a.x+r,a.y+r)+r*Vector2.from_angle((d-tall)/r+PI)


func _place() -> float:
	var u := clampf((_time-_runner)/TRAVEL,.0,1.)
	return _start+_direction*662.*(1.-(1.-u)*(1.-u))


func _tail_paint() -> void:
	var u := (_time-_runner)/TRAVEL
	var span := Stage.pulse(u,.0,.21,.56,1.)*197.
	if span<3.:
		return
	var head := _place()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 49:
		var f := i/48.
		pts.append(_edge_at(head-_direction*span*f))
		cols.append(Color(.7,.873,1.,(1.-f)*(1.-f)))
	_tail.draw_polyline_colors(pts,cols,1.58,true)
	for j in cols.size():
		cols[j] = Color(.21,.42,1.,cols[j].a*.19)
	_tail.draw_polyline_colors(pts,cols,5.3,true)


func _edge() -> void:
	var t := _time-_runner-TRAVEL
	var at := _edge_at(_place())
	var flash := Stage.pulse(t,-.21,.021,.063,.79)
	var amount := Stage.pulse(t,-TRAVEL,-1.23,.063,.55)
	flare(_rim,at,Vector2.ONE*(23.+flash*24.),.13,amount)
	flare(_rim,at,Vector2(82.,11.),.47,flash,.6)
	if t>.0:
		flare(_rim,at,Vector2.ONE*(10.+26.*t),.23,flash*.47,.8)
		for i in 6:
			var q := Vector2.from_angle(i*2.39+_start)*(14.+i*4.4)
			var p := at+q*(1.-exp(-3.31*t))+Vector2(0,39.*t*t)
			flare(_rim,p,Vector2.ONE*6.,.41,flash*.76)


func interrupt() -> void:
	_runner = -20.
	_meteor = -20.
	runner = Vector3.ZERO


func advance(stage: Stage, sound: Sound) -> void:
	_time = stage.seconds
	_material.set_shader_parameter("phase",_time)
	if _size!=stage.card.size or _top!=stage.rim:
		_size = stage.card.size
		_top = stage.rim
		_perimeter = 2.*(_size.x+_size.y-4.*Reveal.CARD_R)+TAU*(Reveal.CARD_R-Reveal.CARD_PAD*.5)
		_figure.transform = stage.info.get_global_transform().affine_inverse()*stage.get_global_transform()
		_figure.position.y += _top
		_streak.transform = stage.view.get_global_transform().affine_inverse()*stage.get_global_transform()
	if not _links.is_empty() and _time-_links[-1].z>=END:
		_links.clear()
	_figure.visible = not _links.is_empty() or not _fallen.is_empty()
	if _figure.visible:
		_figure.queue_redraw()
	if not blocked:
		if _time>=_next_rim and _time-_meteor>1.92:
			_runner = _time
			_next_rim = _time+_rng.randf_range(19.2,28.6)
			_direction = 1. if _rng.randf()>.5 else -1.
			_start = _rng.randf()*_perimeter
			_flash = false
			_next_meteor = maxf(_next_meteor,_runner+4.4)
		elif _time>=_next_meteor and _time-_runner>3.1:
			_meteor = _time
			_duration = _rng.randf_range(.34,.72)
			_next_meteor = _time+_rng.randf_range(6.7,10.9)
			_hue = _rng.randf_range(.0,.64)
			var side := 1. if _rng.randf()>.5 else -1.
			_from = Vector2(_size.x*.5+side*_rng.randf_range(-32.,131.),_rng.randf_range(25.,117.))
			_to = _from+Vector2(-side*_rng.randf_range(64.,234.),_rng.randf_range(79.,161.))
			sound.streak(1.11/_duration,lerpf(_from.x,_to.x,.43))
	_streak.visible = _time-_meteor<_duration
	if _streak.visible:
		_streak.queue_redraw()
	var t := _time-_runner
	_tail.visible = t<TRAVEL
	_rim.visible = t<TRAVEL+.83
	if _tail.visible: _tail.queue_redraw()
	if _rim.visible:
		var p := _edge_at(_place())
		if t<.0001:
			sound.runner(false,p.x)
		if t>=TRAVEL and not _flash:
			sound.runner(true,p.x)
			_flash = true
		runner = Vector3(p.x,p.y,Stage.pulse(t,.0,.16,TRAVEL,TRAVEL+.62))
		_rim.queue_redraw()
	else:
		runner = Vector3.ZERO


func restore() -> void:
	for layer in [_figure,_streak]:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
