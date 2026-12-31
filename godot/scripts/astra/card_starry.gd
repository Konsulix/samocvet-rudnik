# One moving light from the heart of a find to the enamel under the words.
extends "res://scripts/astra/legend_stage.gd"

const Glass := preload("res://scripts/astra/legend_starry_glass.gd")
const Chart := preload("res://scripts/astra/legend_starry_sky.gd")
const Lights := preload("res://scripts/astra/legend_starry_lights.gd")
const PanelLight := preload("res://scripts/astra/legend_starry_panel.gd")
const Sound := preload("res://scripts/astra/legend_starry_sound.gd")
const Flight := preload("res://scripts/astra/legend_starry_flight.gd")

const RISE := 1.10
const HIT := RISE+Flight.DIVE
const END := HIT+1.84
const TAP_DELAY := .208
const TAP_SLOP := 4.5

class Night:
	var glass := Glass.new()
	var sky := Chart.new()
	var lights := Lights.new()
	var panel := PanelLight.new()
	var flight := Flight.new()

	func build() -> void:
		glass.build()
		sky.build()
		lights.build()
		panel.build()
		flight.build()


var _night := Night.new()
var _sound := Sound.new()
var _rng := RandomNumberGenerator.new()
var _seed: int
var _mineral: String
var _split := false
var _next := 6.85
var _cue := -20.
var _age := -20.
var _side := -1.
var _launch := Vector2.ZERO
var _finish := Vector2.ZERO
var _held := -2
var _turned := false
var _finger := Vector2.ZERO
var _down := -1.
var _tap := -1.


static func attach(ctx: Dictionary) -> void:
	if ctx.stone.has_meta("skull_genes") or ctx.data.get("astra","")=="skull" or ctx.data.get("form","")=="skull":
		return
	# Reveal can attach the legacy panel first on glassy species. Retire
	# just that sibling and its own lining before the first input frame.
	for layer in ctx.card.get_children():
		if layer is CardStarry:
			layer.queue_free()
	Keep.res("res://scripts/astra/card_starry.gd").new().start(ctx)


func start(ctx: Dictionary) -> void:
	_seed = int(ctx.data.get("astra_seed",ctx.data.id))
	_rng.seed = _seed^0x364b2
	_mineral = String(ctx.data.get("astra",""))
	_night.panel.record = ctx.data
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("sky="):
			_split = arg=="sky=two"
	install(ctx,"starry")


func setup_job() -> Callable:
	_night.glass.read(self,_mineral,_seed)
	_night.sky.open(self,_split,_seed,_night.glass.hue)
	_night.flight.read(_seed)
	return _night.build


func prepare(step: int) -> void:
	match step:
		1: _night.glass.setup(self)
		2: _night.sky.setup(self)
		3:
			_sound.setup(self)
			_night.lights.setup(self,_seed)
			_night.panel.measured.connect(_night.sky.shade_words)
			_night.panel.setup(self,_night.lights.brush())
			_night.flight.setup(self)
			material = _night.lights.brush()


func _front() -> bool:
	return is_visible_in_tree() and is_instance_valid(view) and view.is_visible_in_tree() and not card.is_queued_for_deletion()


func touch() -> void:
	if _turned or _age>=.0 or not _front():
		return
	var down := (view as SpecView)._press
	if down.y>46. and _night.glass.select(self,point(view,down/view.size)):
		# Let a double tap or a second finger go to SpecView's zoom.
		_tap = seconds+TAP_DELAY


func _input(e: InputEvent) -> void:
	# Observe only. The view and the real buttons keep every event.
	if seconds<=.0 or not _front():
		return
	var who := -1
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		who = e.index
	elif not (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)):
		return
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		# A flick can end where it began. Latch the furthest excursion
		# while the finger is down, including a short turn and return.
		if who==_held and p.distance_to(_finger)>TAP_SLOP:
			_turned = true
			_tap = -1.
		return
	if not e.pressed:
		if who==_held:
			_held = -2
			if e.canceled or p.distance_to(_finger)>TAP_SLOP or seconds-_down>=.35:
				_turned = true
				_tap = -1.
			if not _turned and _finger.y>rim:
				_night.lights.light(self,p,_sound)
		return
	if _held!=-2:
		if who>=0 and _held>=0 and who!=_held:
			_turned = true
			_tap = -1.
		return
	_held = who
	_turned = (e is InputEventMouseButton and e.double_click) or (e is InputEventScreenTouch and e.double_tap)
	_down = seconds
	_finger = p
	if _turned:
		_tap = -1.


func _start(manual: bool) -> void:
	if not manual:
		_night.glass.select(self)
	_side = -_side
	_cue = _tap-TAP_DELAY if manual else seconds
	_tap = -1.
	_next = seconds+_rng.randf_range(25.,35.)
	_finish = _night.panel.landing(self,_side,_night.lights.all_fallen())
	_night.lights.interrupt()
	_sound.ignite(project(_night.glass.anchor).x,_side)


func advance(dt: float) -> void:
	var shown := _front()
	_sound.listen(shown)
	if not shown:
		# Do not replay a missed launch, strike and echo on the same
		# frame if another sheet temporarily occludes the card.
		seconds -= dt
		_held = -2
		_tap = -1.
		return
	if (_tap>=.0 and seconds>=_tap) or seconds>=_next:
		_start(_tap>=.0)
	var was := _age
	_age = seconds-_cue if seconds-_cue<END else -20.
	var t := _age-RISE
	var after := _age-HIT
	var sun := Vector4.ZERO
	var wave := Vector3(_finish.x,_finish.y,after)
	var birth := .17+.053*sin(1.37*seconds)
	var dim := .0
	if _tap>=.0:
		birth += (1.-birth)*smoothstep(.0,RISE-.061,seconds+TAP_DELAY-_tap)
	if _age>=.0:
		if was<RISE:
			_launch = project(_night.glass.anchor)
			if t>=.0:
				_sound.launch()
		if was<RISE+1.18 and t>=1.18:
			_sound.shear()
		if was<HIT and after>=.0:
			_night.lights.land(_finish)
			_sound.strike(_finish.x)
		if was<HIT+.43 and after>=.43:
			_sound.echo()
		dim = pulse(t,-RISE,-.24,-.016,.86)*.89
		birth += (1.-birth)*pulse(t,-RISE,-.061,.012,.39)
		sun = _night.flight.advance(_launch,_finish,_side,t)
	_night.sky.advance(self,dt,dim,sun,wave)
	_night.glass.advance(self,sun,birth)
	_night.lights.blocked = _age>=.0 or _next-seconds<2.38 or _night.sky.spin>.18
	_night.lights.intensity = 1.-.67*pulse(_age,.0,.64,HIT+.21,END-.29)
	_night.lights.advance(self,_sound)
	_sound.follow(sun,_night.lights.runner)
	_night.panel.advance(self,sun,wave,_night.lights.runner)
	if _age<.0:
		_sound.turn(_night.sky.spin,seconds)


func paint() -> void:
	if _age>=.0:
		_night.flight.paint(self)


func _exit_tree() -> void:
	_sound.stop()
	_night.lights.restore()
	_night.panel.restore()
	_night.glass.restore()
	_night.sky.restore()
	super._exit_tree()
