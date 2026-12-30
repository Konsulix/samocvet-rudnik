# A single breach, from the last intake of breath to the release of the mould.
# A negative clock counts down to contact, so every response is timed from it.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Ash := preload("res://scripts/astra/legend_lava_ash.gd")
const Sound := preload("res://scripts/astra/legend_lava_sound.gd")
const PanelHeat := preload("res://scripts/astra/legend_lava_panel.gd")
const START := -1.54
const OPEN := -0.54
const FINISH := 4.31

var surge := Vector4(-20.0,3.0,1.0,1.0)
var course := Vector4.ONE*175.0
var vent: Vector3
var nozzle := Vector4.ZERO
var split := 0.0
var rupture := 0.0
var active := false
var beads := PackedVector4Array()
var hinges := PackedVector2Array()

var _rng := RandomNumberGenerator.new()
var _axis := 0.0
var _head := 0.0
var _shed := 0.0
var _lips := PackedFloat32Array()
var _pins := PackedFloat32Array()
var _begin := PackedFloat32Array()
var _formed := PackedVector2Array()
var _done := PackedByteArray()


func setup(number: int) -> void:
	_rng.seed = number ^ 61247
	beads.resize(4)
	hinges.resize(4)
	_formed.resize(4)
	_done.resize(4)
	_axis = -1.0 if _rng.randf()<0.5 else 1.0


func start(width: float) -> float:
	# Favour the opposite bank, change the mass and the path, and vary which
	# of the two channels beneath the lettering breaks through first.
	_axis = -_axis
	var big := surge.w < 1.0 or (_head == 0.0 and _rng.randf() < 0.5)
	var mass := _rng.randf_range(1.05,1.19) if big else _rng.randf_range(0.84,0.96)
	var duration := _rng.randf_range(3.12,3.54) if big else _rng.randf_range(2.62,2.97)
	surge = Vector4(START,duration,_axis,mass)
	_head = _rng.randf_range(0.28,0.57)
	var side := 0.5+_axis*0.154
	course.z = width*side + _axis*_rng.randf_range(12.0,21.0)
	course.w = width*(1.0-side)-_axis*_rng.randf_range(14.0,23.0)
	_lips = PackedFloat32Array([side*width,(1.0-side)*width,
		width*0.5+_axis*(width*0.5-63.0),width*0.5-_axis*(width*0.5-43.0)])
	_pins = PackedFloat32Array([6.64*mass,4.61,7.17*mass,4.63])
	_begin = PackedFloat32Array([1.03,1.56,0.0,0.0])
	_done.fill(0)
	beads.fill(Vector4.ZERO)
	_shed = 0.0
	active = true
	return _axis*_head


func reset() -> void:
	active = false
	surge.x = -20.0
	rupture = 0.0
	nozzle = Vector4.ZERO
	beads.fill(Vector4.ZERO)


func _distance(x: float) -> float:
	var delta := x-course.x
	return absf(delta)/((154.0+29.0*surge.z*signf(delta))*surge.w)


# Match the ribbon and bottom profiles in legend_lava_cast.gdshaderinc at
# the four actual drip points only. Once detached a bead carries its own pin.
func _lip_y(stage: Stage, i: int, x: float) -> float:
	var t := surge.x
	var cool := t-surge.y
	if i<2:
		var middle := 1.0-smoothstep(0.0,120.48,absf(x-course.x))
		var second := 1.0-smoothstep(0.0,71.43,absf(x-course.z))
		var bow := (4.8+10.1*middle+3.6*second)*surge.w*smoothstep(0.12,1.48,t-0.62*_distance(x))
		return stage.rim+bow+1.3
	var side := signf(x-stage.width*0.5)
	var edge := minf(x,stage.width-x)
	var strong := side*surge.z
	var bank := t - _distance(0.0 if side<0 else stage.width) - 0.18 + 0.14*strong
	var k := smoothstep(0.0,1.17,bank-1.22-0.0039*edge)*(1.0-smoothstep(1.24,2.64,cool))
	return stage.card.size.y + k*(17.3 if strong>0 else 10.207)-2.5


func _brass(stage: Stage, panel: PanelHeat, ash: Ash, sound: Sound) -> void:
	for i in 4:
		if _done[i]:
			continue
		var t := surge.x-_begin[i]
		var r := _pins[i]
		var x := _lips[i]
		if t<=0.0:
			continue
		var set_time := 0.66+0.094*r
		var free := t-set_time
		var upper := i<2
		var u := minf(t/set_time,1.0)
		var pin := Vector2(x,_lip_y(stage,i,x))
		hinges[i] = pin
		var length := (4.38 if upper else 3.31)*r
		var end := pin+Vector2(surge.z*sin(t*4.4+i)*1.6,length*(0.29*u+0.71*u*u*u))
		if free <= 0.0 or beads[i].z==0.0:
			_formed[i] = end
		else:
			end = _formed[i]+Vector2(7.5*surge.z,2.42*length/set_time+407.0*free)*free
		var limit := panel.button_top(stage) if upper else stage.card.size.y+103.0
		if end.y + 1.22*r >= limit:
			if upper:
				ash.splash(Vector2(x,limit),0.38)
				panel.catch_button(x,stage.seconds)
				sound.strike("rock",-18.0,1.12+0.23*i)
				sound.strike("yaga_sizzle",-20.0,1.74)
			beads[i] = Vector4.ZERO
			_done[i] = 1
			continue
		if free >= 0.0 and beads[i].w < 0.0:
			sound.strike("cab_iron",-24.0,0.61+0.11*i)
		beads[i] = Vector4(end.x,end.y,r*smoothstep(0.0,0.61,u),free)


func step(stage: Stage, dt: float, mouth: Vector2, panel: PanelHeat, ash: Ash, sound: Sound) -> void:
	surge.x += dt
	var t := surge.x
	var cool := t-surge.y
	var mass := surge.w
	sound.eruption(t,dt,surge.y,mass)
	rupture = Stage.pulse(t,START,-0.47,surge.y-0.41,surge.y+0.71)
	var push := surge.z*(7.0+12.0*_head+8.41*sin(t*1.63+0.5))
	var target := clampf(mouth.x+push,57.0,stage.width-57.0)
	if t<0.0:
		course.x = target
		course.y = target
	elif cool < 0.51:
		course.y = lerpf(course.y,target,1.0-exp(-dt*7.7))
	var u := clampf(1.0-t/OPEN,0.0,1.0)
	var front := u*(0.26+0.74*u)
	var pinch := smoothstep(-0.15,0.53,cool)
	nozzle = Vector4(mouth.x,mouth.y,front,pinch)
	split = Stage.pulse(t,0.27,0.98,surge.y-0.51,surge.y+0.12)*(1.0 if mass>1.0 else 0.0)
	if t>=OPEN and t-dt<OPEN:
		ash.splash(mouth,0.89,true)
	if t<0.0:
		return
	if t-dt<0.0:
		# The two lower beads cannot form before their own wave reaches them.
		var end := stage.width if surge.z>0 else 0.0
		_begin[2] = _distance(end) + 1.76
		_begin[3] = _distance(stage.width-end) + 2.01
		ash.splash(Vector2(course.x,stage.rim),2.44*mass)
	if cool < 0.53:
		ash.spray(dt,Vector2(course.y,stage.rim),mass*(1.0-pinch))
	_brass(stage,panel,ash,sound)
	if cool > 1.61 and cool < 3.91:
		# The breaking line runs in from the two ends of the strip.
		_shed += dt*28.0
		while _shed>=1.0:
			_shed -= 1.0
			var start_x := 7.0 if _rng.randf()<0.5 else stage.width-7.0
			var fraction := clampf((cool-1.83)/1.63+_rng.randf_range(-0.093,0.093),0.0,1.0)
			var p := Vector2(lerpf(start_x,course.x,fraction),stage.rim+5.0+7.0*fraction)
			ash.shed(p,0.81+0.42*fraction)
