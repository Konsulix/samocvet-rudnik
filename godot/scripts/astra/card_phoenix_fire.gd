# Phoenix. The clock moves across the same torn front in both directions.
# There is one find in the studio throughout, including in the void.
extends "res://scripts/astra/legend_stage.gd"

const Skull := preload("res://scripts/astra/legend_phoenix_skull.gd")
const Case := preload("res://scripts/astra/legend_phoenix_card.gd")
const Sound := preload("res://scripts/astra/legend_phoenix_sound.gd")
const Wings := preload("res://scripts/astra/legend_phoenix_wings.gd")
const RISE := 3.40
const BEAT := RISE+1.79
const END := 8.86


class Pyre:
	var skull := Skull.new()
	var frame := Case.new()
	var wings := Wings.new()
	var seed_v: int
	var field: Texture3D

	func build() -> void:
		skull.build(field)
		wings.build(field)
		frame.build(seed_v,skull.palette)


var _pyre := Pyre.new()
var _sound := Sound.new()
var _next := 8.0
var _cue := -100.
var _age := -20.
var _anchor := Vector2.ZERO
var _rand := RandomNumberGenerator.new()
var _variation := 0.
var _held := -2
var _finger := Vector2.ZERO
var _drag := Vector2.ZERO
var _turned := false


# The main loader retains the script on the splash. The original builders
# use nested shader paths, outside the sweep of top-level card shaders.
static func _static_init() -> void:
	if Engine.is_editor_hint() or not OS.get_cmdline_user_args().has("phx=new"):
		return
	for path in ["skull_feathers","fluorite","amethyst2","skull","skull_rock"]:
		var m := ShaderMaterial.new()
		m.shader = Keep.res("res://shaders/astra/"+path+".gdshader")
		m.get_rid()


func start(ctx: Dictionary, bone: MeshInstance3D, genes: Dictionary) -> void:
	_pyre.seed_v = int(ctx.data.get("astra_seed",ctx.data.get("id",1)))
	_rand.randomize()
	_variation = posmod(_pyre.seed_v*181+73,1009)/1009.
	_pyre.skull.read(bone,genes)
	_pyre.wings.read()
	_pyre.field = Keep.res(Skull.FOLDER+"coals.res")
	install(ctx,"phoenix_fire")
	_pyre.frame.open(self)


func setup_job() -> Callable:
	return _pyre.build


func prepare(step: int) -> void:
	match step:
		1:
			_pyre.skull.dress(self)
			_pyre.wings.studio(self)
		2:
			_pyre.frame.setup(self)
			_pyre.wings.rig(self)
		3:
			_sound.prepare(self,_pyre.seed_v)
			_pyre.skull.advance(self,Vector4(0.,-20.,.5,0.),Vector4.ZERO)


func _front() -> bool:
	return is_visible_in_tree() and is_instance_valid(view) and view.is_visible_in_tree() and not card.is_queued_for_deletion()


func _ignite() -> void:
	_cue = seconds
	_anchor = _pyre.skull.centre
	_next = seconds+_rand.randf_range(31.,39.)


func touch() -> void:
	if not _front() or _age>=0. or _turned:
		return
	var down := (view as SpecView)._press
	if down!=Vector2.ZERO and (down.y<51. or not _pyre.skull.on_skull(self,point(view,down/view.size))):
		return
	_ignite()


func _feathered(p: Vector2) -> bool:
	if not Rect2(Vector2.ZERO,card.size).grow(3.).has_point(p):
		return false
	if p.y<rim-11. and p.x>12. and p.x<width-12. and p.y>12.:
		return false
	for button in buttons:
		if is_instance_valid(button) and button.is_visible_in_tree():
			var local := button.get_global_transform_with_canvas().affine_inverse()*get_global_transform_with_canvas()
			if Rect2(Vector2.ZERO,button.size).has_point(local*p):
				return false
	return true


func _trace(p: Vector2, down: bool) -> void:
	var dist := _finger.distance_to(p)
	if not down and dist<8.:
		return
	if not down:
		var n := mini(6,floori(dist/14.))
		for i in range(1,n):
			var q := _finger.lerp(p,i/float(n))
			if _feathered(q):
				_pyre.frame.kindle(q,seconds)
	_finger = p
	_sound.finger(seconds)
	_pyre.frame.kindle(p,seconds)


func _input(e: InputEvent) -> void:
	# Observe only. The view owns turning, inertia, pinching and its tap
	# signal. A drag which comes back to the starting point isn't a tap.
	if seconds<=0. or not _front():
		return
	var who := -1
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		who = e.index
	elif not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)):
		return
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if who!=_held:
			return
		if _drag.distance_to(p)>10.:
			_turned = true
		if _age<.0 and _feathered(_drag) and _feathered(p):
			_trace(p,false)
		return
	if not e.pressed:
		if who==_held:
			_held = -2
		return
	if _held!=-2:
		if who>=0 and who!=_held:
			_turned = true
		return
	_turned = false
	_held = who
	_drag = p
	if _age<.0 and _feathered(p):
		_trace(p,true)


func advance(_dt: float) -> void:
	if not _front():
		_sound.stop()
		_pyre.wings.hide()
		_held = -2
		return
	if seconds>=_next:
		_ignite()
	var t := seconds-_cue
	if t>=END:
		t = -20.
	_age = t
	var gust := t-BEAT
	var breath := .50+.37*sin(1.59*seconds+_variation*TAU)+.11*sin(3.13*seconds+.82)
	var charred := smoothstep(.0,1.42,t)*(1.-smoothstep(6.39,7.99,t))
	var flash := pulse(t,.0,.19,.28,.96)+.56*pulse(t,6.17,6.77,6.95,7.84)
	var light := pulse(t,RISE,RISE+1.16,BEAT,BEAT+.76)
	var pressure := pulse(gust,-.23,-.025,.14,.53)
	var rhythm := Vector4(seconds,t,breath,light)
	var heat := Vector4(charred,flash,smoothstep(6.84,8.73,t),pressure)
	_sound.listen(rhythm,BEAT)
	_pyre.skull.advance(self,rhythm,heat)
	_pyre.wings.advance(self,_pyre.skull,t-RISE,rhythm,heat)
	var origin := _pyre.skull.centre
	var radius := -200.
	if t>=0.:
		# Keep the circle fixed while a rim can be seen. Re-centre it in
		# the void in case the player has turned or zoomed the specimen.
		if t<.24 or (t>2.65 and t<BEAT):
			_anchor = origin
		origin = _anchor
		var horizon := origin.max(card.size-origin).length()+64.
		var part := minf(clampf((t-.10)/2.46,0.,1.),1.-smoothstep(BEAT,6.98,t))
		radius = lerpf(-61.,horizon,part)
	var front := Vector4(origin.x,origin.y,radius,_variation)
	_pyre.frame.advance(self,_pyre.skull.centre,front,rhythm,heat,gust)


func paint() -> void:
	pass


func _exit_tree() -> void:
	_sound.stop()
	_pyre.wings.restore()
	_pyre.frame.restore()
	_pyre.skull.restore()
	super._exit_tree()
