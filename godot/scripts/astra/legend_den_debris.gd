# Falling water belongs to the recess behind the two 3D models. Only
# the splash on the lip joins the embers in the foreground batch.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Strike := preload("res://scripts/astra/legend_den_strike.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const Sound := preload("res://scripts/astra/legend_den_sound.gd")
enum { EMBER, FLASH, STONE, BRASS, DUST, WATER, RING, FLAME }

class Flake:
	var kind: int
	var hit: Vector2
	var delay: float
	var velocity: Vector2
	var life: float
	var gravity: float
	var radius: float
	var seed: float


class Paper:
	var xy := PackedVector2Array()
	var coords := PackedVector2Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	var n := 0

	func add(kind: int, xy0: Vector2, axis: Vector2, radius: Vector2, value: Color) -> void:
		var j := n*4
		var b := axis*radius.y
		var a := Vector2(axis.y,-axis.x)*radius.x
		if j>=xy.size():
			xy.resize(j+4)
			coords.resize(j+4)
			colors.resize(j+4)
			order.append(j)
			order.append(j+1)
			order.append(j+2)
			order.append(j)
			order.append(j+2)
			order.append(j+3)
		xy[j] = xy0-a-b
		xy[j+1] = xy0+a-b
		xy[j+2] = xy0+a+b
		xy[j+3] = xy0-a+b
		coords[j] = Vector2(kind,0)
		coords[j+1] = Vector2(kind+1,0)
		coords[j+2] = Vector2(kind+1,1)
		coords[j+3] = Vector2(kind,1)
		for i in 4:
			colors[j+i] = value
		n += 1

	func draw(node: Node2D) -> void:
		if n>0:
			xy.resize(n*4)
			coords.resize(n*4)
			colors.resize(n*4)
			order.resize(n*6)
			RenderingServer.canvas_item_add_triangle_array(node.get_canvas_item(),order,xy,colors,coords)
		n = 0


var _layer: Node2D
var _drift := Paper.new()
var _spray := Paper.new()
var _chips: Array[Flake] = []
var _dust := ShaderMaterial.new()
var _backdrop: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _hit := 2.67
var _formed := 0.0
var _x := 0.0
var _grow := 1.0
var _falling := false
var _first := true
var _number := 0.0
var _splash := false
var wet := Vector2(-1.0,12.0)


func build(number: int) -> void:
	_rng.seed = number^0xb19cb
	_number = _rng.randf()*13.7
	_dust.shader = preload("res://shaders/astra_cave_grit.gdshader")
	for i in 97:
		var f := Flake.new()
		f.seed = _rng.randf()
		var nail := _rng.randi_range(-2,2)
		var y := 0.0
		if i<14:
			f.kind = DUST
			y = _rng.randf_range(3.,112.)
			f.radius = _rng.randf_range(9.,27.)
			f.velocity = Vector2(_rng.randf_range(-74.,25.),_rng.randf_range(-41.,9.))
			f.life = _rng.randf_range(.47,1.43)
			f.gravity = 77.0
		elif i<42:
			f.kind = EMBER
			f.radius = _rng.randf_range(1.09,2.77)
			y = _rng.randf_range(-2.,4.) if i<36 else _rng.randf_range(44.,102.)
			f.velocity = Vector2(_rng.randf_range(-288.,155.),_rng.randf_range(-292.,181.))
			f.life = _rng.randf_range(0.19,.67)
			f.gravity = 505.0
		elif i<54:
			f.kind = BRASS
			f.radius = _rng.randf_range(1.2,4.24)
			f.velocity = Vector2(_rng.randf_range(-217.,122.),_rng.randf_range(-234.,104.))
			f.life = _rng.randf_range(.43,.88)
			f.gravity = 1045.0
		else:
			f.kind = STONE
			y = _rng.randf_range(0.,132.-absf(nail)*18.)
			f.radius = _rng.randf_range(1.31,5.46) if i<87 else _rng.randf_range(5.4,8.65)
			f.velocity = Vector2(_rng.randf_range(-199.,119.),_rng.randf_range(-183.,72.))
			f.life = _rng.randf_range(.43,.93)
			f.gravity = 1073.0
		f.delay = (y+4.9*nail*nail-1.48*nail)/Strike.SPEED+_rng.randf_range(.002,.038)
		f.hit = Vector2(nail,y)
		_chips.append(f)


func setup(stage: Stage, root: Node2D, backdrop: ShaderMaterial) -> void:
	_backdrop = backdrop
	stage.material = _dust
	_layer = Node2D.new()
	_layer.material = _dust
	_layer.visible = false
	_layer.draw.connect(_above)
	root.add_child(_layer)


func _above() -> void:
	_spray.draw(_layer)


func _next_drop(width: float, now: float) -> void:
	var right := _rng.randf()<.5
	var offset := _rng.randf()
	# Clear both rounded corners. Some of the later drops fall further
	# in, behind the skull or the bear's ruff.
	var margin := 29.0+offset*(44.0 if _first else width*.36)
	_x = width-margin if right else margin
	_grow = _rng.randf_range(1.03,1.58)
	_formed = now


func _fall(stage: Stage, t: float) -> void:
	if t>=0.0 or t< -_grow-1.0:
		if _falling:
			_backdrop.set_shader_parameter("bead",Vector4.ZERO)
			_falling = false
		return
	var top := stage.point(stage.view,Vector2.ZERO)
	var length := maxf(1.,stage.rim-Strike.EDGE+2.-top.y-7.5)
	var flight := sqrt(length/640.)
	var age := t+flight
	# A second drip can come only 1.34 seconds after the last trail
	# dried. Shorten its swelling so even that bead starts at zero.
	var grow := minf(_grow,_hit-_formed-flight)
	if age<= -grow:
		return
	_falling = true
	var mass := smoothstep(-grow,-.15,age)
	var stretch := smoothstep(-.30,0.,age)
	var y := 1.35*mass+6.15*stretch+640.*maxf(0.,age)*maxf(0.,age)
	var pull := stretch*(1.-smoothstep(.0,.109,age))
	var radius := mass*(2.49-.55*pull-.43*smoothstep(.15,.77,age))
	var height := mass*(2.65+1.86*pull+4.14*smoothstep(.20,.77,age))
	var neck := mass*(1.-smoothstep(-.196,.012,age))
	_backdrop.set_shader_parameter("pane",Vector3(stage.view.size.x,stage.view.size.y,neck))
	_backdrop.set_shader_parameter("bead",Vector4(_x-top.x,y,radius,height))


func advance(stage: Stage, visit: Visit, sound: Sound) -> void:
	var time := stage.seconds
	if _first:
		_next_drop(stage.width,time)
		_first = false
	if time>_hit+3.05:
		_hit = time+_rng.randf_range(1.34,3.98)
		_splash = false
		_next_drop(stage.width,time)
	if time>=_hit-.059 and not _splash:
		_splash = true
		if visit.hush<.9:
			sound.play("den_drip",-21.5-11.0*visit.hush,_rng.randf_range(.77,1.26),0)
	wet = Vector2(_x-Strike.EDGE,time-_hit)
	_fall(stage,time-_hit)
	_layer.visible = visit.mark<1.78
	if _layer.visible:
		_spray.n = 0
		_storm(stage.width,stage.card.size.y-stage.rim,visit.mark,visit.raking)
		_layer.queue_redraw()


func _storm(w: float, h: float, t: float, side: float) -> void:
	for i in [-2,0,2]:
		var start := t-.007*absf(i)
		var strength := Stage.pulse(start,-.04,.061,.077,.31)
		if strength<.001:
			continue
		var at := Vector2(Strike.rake_x(w,0.0,i,side),3.)
		_spray.add(FLASH,at,Vector2.DOWN,Vector2(45.,29.),Color(strength,0.,.9,.65*strength))
		_spray.add(FLASH,at,Vector2.DOWN,Vector2(55.,6.),Color(strength,0.,1.,.89*strength))
	for f in _chips:
		var age := t-f.delay
		if age<0.0 or age>=f.life:
			continue
		var u := age/f.life
		var origin := Vector2(Strike.rake_x(w,f.hit.y,f.hit.x,1.),f.hit.y)
		var vel := f.velocity+Vector2(0.,f.gravity*age)
		var p := origin+age*(vel+f.velocity)*.5
		if f.kind==STONE and f.seed>.63 and p.y>h-60.0:
			# Some of the heavier flakes glance off the button ledge.
			var dy := h-60.0-origin.y
			var speed := sqrt(maxf(0.0,f.velocity.y*f.velocity.y+2.*f.gravity*dy))
			var elapsed := maxf(0.0,age-(speed-f.velocity.y)/f.gravity)
			p.y = h-60.0+elapsed*(-speed*.36+.5*f.gravity*elapsed)
		if side<0.:
			p.x = w-p.x
			vel.x *= -1.
		if p.y>h+91. || p.x< -49. || p.x>w+49.:
			continue
		var r := f.radius
		var axis := Vector2.from_angle(13.*u+f.seed*9.1)
		var size := Vector2(r,r)
		var opacity := 1.0-smoothstep(.55,1.,u)
		var energy := .61+.39*f.seed
		if f.kind==EMBER:
			axis = vel/maxf(.0001,vel.length())
			size.y *= 1.34+.0089*vel.length()
			energy = .98
		elif f.kind==DUST:
			size *= .53+1.3*u
			opacity *= .49*(1.-u)*smoothstep(0.,.17,u)
		else:
			var flat := .34+.66*absf(sin(9.3*u+f.seed*PI))
			size *= Vector2(flat,1.33)
			if f.kind==BRASS:
				size *= Vector2(.64,1.41)
		_spray.add(f.kind,p,axis,size,Color(u,f.seed,energy,opacity))


func calm(stage: Stage, strike: Strike, visit: Visit, lamps: Vector2) -> void:
	var time := stage.seconds
	var width := stage.width
	var k := 1.-visit.hush*.94
	var lip := strike.lip
	if k>.08:
		for i in 2:
			var s := -1.0 if i==1 else 1.0
			var flame := lamps[i]
			var edge := 6.5 if i==0 else width-6.5
			var flick := sin(time*13.7+float(i)*3.1)
			var p := Vector2(edge+5.*s,lip-1.8)
			_drift.add(FLASH,p,Vector2.DOWN,Vector2(37.,41.),Color(.4,0.,.83,.41*flame*k))
			var size := Vector2(5.85+1.8*flame,6.6+7.82*flame+2.35*flick)
			var dir := Vector2.from_angle(.5*PI+s*(.22-.21*flick))
			_drift.add(FLAME,p-Vector2(0,5.),dir,size,Color(fposmod(time*.86,1.),.173+.53*i,flame,.69*k))
			for j in 6:
				var seed := fposmod(_number+.375*i+.431*j,.997)
				var u := fposmod(time*(.333+.543*seed)+seed*4.3+.64*j,1.)
				var drift := (3.17+12.*seed)*sin(u*6.8+seed*3.1)
				var spot := p+Vector2(s*(7.+drift+22.*seed*u),-10.-(47.+seed*92.)*u)
				var a := Stage.pulse(u,.01,.095,.24,.89)*k*(.37+.53*seed)
				if a<.025:
					continue
				_drift.add(EMBER,spot,dir,Vector2(1.36,2.26+seed),Color(u,seed,flame,a))
	_water(time-_hit,lip,k)
	_drift.draw(stage)


func _water(t: float, lip: float, light: float) -> void:
	if t<0.0 or t>1.17:
		return
	var edge := Vector2(_x,lip+2.)
	var drop_k := .47+.53*light
	var k := t/1.17
	var a := (1.-smoothstep(.06,.91,k))*drop_k
	_drift.add(RING,edge,Vector2.DOWN,Vector2(3.2+20.*k,1.9+3.6*k),Color(k,.5,.84,a))
	for i in 5:
		var v := Vector2(-56.+27.*i,-122.+39.*sin(i*13.54))
		var q := edge+t*v+Vector2(0.,406.*t*t)
		if q.y<edge.y:
			_drift.add(WATER,q,Vector2.DOWN,Vector2(.92,1.63),Color(k,i*.14,.83,a))
