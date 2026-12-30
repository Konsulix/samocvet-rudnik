# Cave bear. All motion is on the card's clock, including shying game,
# the next footfall and the delayed reply to a hand on the rock.
extends "res://scripts/astra/legend_stage.gd"

const Bone := preload("res://scripts/astra/legend_den_bone.gd")
const Animal := preload("res://scripts/astra/legend_den_animal.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const Sound := preload("res://scripts/astra/legend_den_sound.gd")
const Debris := preload("res://scripts/astra/legend_den_debris.gd")
const Strike := preload("res://scripts/astra/legend_den_strike.gd")
const Wall := preload("res://scripts/astra/legend_den_wall.gd")

var _number: int
var _sound := Sound.new()
var _visit := Visit.new()
var _held := -2

# No tree objects in the job. The loading screen has read the materials,
# textures, mesh and sounds before the stone can be opened.
class Cave:
	var visitor := Animal.new()
	var bone := Bone.new()
	var seed_v: int
	var wall := Wall.new()
	var strike := Strike.new()
	var debris := Debris.new()
	var number: int

	func build() -> void:
		visitor.build()
		bone.build(seed_v)
		wall.build()
		strike.build()
		debris.build(number)


var _cave := Cave.new()


# Keep loads this script on the splash screen. The first strike needs
# the real card frame and long title. Let their owners cache the slate
# and text shader here too, before the opening transition.
static func _static_init() -> void:
	if Engine.is_editor_hint() or "den=new" not in OS.get_cmdline_user_args():
		return
	Bone.prewarm()
	Kit.box("window")
	var strip := TitleStrip.wrap(Label.new())
	strip.free()
	# Prime the sell button's cached coin through its normal constructor.
	# Otherwise its first GPU readback stalls the card before attach.
	if is_instance_valid(UI) and UI.display:
		Reveal.find_button(UI.COIN,"gold",16).free()


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = (Keep.res("res://scripts/astra/card_den_cave.gd") as GDScript).new()
	fx.start(ctx)


func start(ctx: Dictionary) -> void:
	_cave.seed_v = int(ctx.data.get("astra_seed",ctx.data.get("id",1)))
	_number = randi() ^ _cave.seed_v
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("den_seed="):
			_number = int(arg.get_slice("=",1))
	_visit.setup(_number)
	_cave.number = _number
	_cave.wall.fit(ctx.info)
	install(ctx,"den_cave")


func setup_job() -> Callable:
	return _cave.build


func prepare(step: int) -> void:
	_cave.visitor.prepare(self,step)
	match step:
		2:
			_cave.bone.setup(self)
			_cave.wall.setup(_number)
		3:
			_sound.prepare(self,_number)
			_cave.strike.setup(self)
			_cave.debris.setup(self,_cave.strike.root,_cave.visitor.backdrop)


func _front() -> bool:
	return is_visible_in_tree() and is_instance_valid(view) and view.is_visible_in_tree() and not card.is_queued_for_deletion()


func touch() -> void:
	if not _front():
		return
	if view is SpecView and view._press!=Vector2.ZERO and view._press.y<53.0:
		return
	_visit.call_bear(seconds,_sound)


func _watch_hand(p: Vector2) -> void:
	var uv := (info.get_global_transform_with_canvas().affine_inverse()*p)/info.size
	_visit.approach.finger = Vector2((uv.x-.5)*.81,-.13-.26*uv.y).limit_length(.52)


func _input(event: InputEvent) -> void:
	# Leave every event to the view or the control which originally owned
	# it. Keep a single contact; the mouse can be emulated from a touch.
	if seconds<=0.0 or not is_instance_valid(info):
		return
	if (event is InputEventScreenDrag and event.index==_held) or (event is InputEventMouseMotion and _held==-1):
		_watch_hand(event.position)
		return
	var finger := -1
	if event is InputEventScreenTouch:
		finger = event.index
	elif not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		return
	if not event.pressed:
		if _held==finger:
			_held = -2
			_visit.hand(false)
		return
	if _held!=-2 or not _front():
		return
	var p: Vector2 = event.position
	var local := info.get_global_transform_with_canvas().affine_inverse()*p
	if not Rect2(Vector2(4,4),info.size-Vector2(8,51)).has_point(local):
		return
	for button in buttons:
		if is_instance_valid(button) and button.is_visible_in_tree():
			if Rect2(Vector2.ZERO,button.size).has_point(button.get_global_transform_with_canvas().affine_inverse()*p):
				return
	_held = finger
	_watch_hand(p)
	_visit.hand(true)
	_cave.wall.paint_hand(local,seconds,_sound)


func advance(dt: float) -> void:
	if not _front():
		_cave.strike.root.visible = false
		_sound.stop()
		_visit.hand(false)
		_held = -2
		return
	_sound.listen(true,_cave.wall.lamps.x,_visit.hush,seconds)
	_visit.advance(seconds,dt,_sound)
	_cave.wall.advance(seconds,dt,_visit,_sound)
	var turn := _cave.bone.advance(self,_visit,_cave.wall.lamps)
	_cave.visitor.advance(self,_visit,_cave.wall.lamps,turn)
	_cave.strike.advance(self,_visit,_cave.wall.lamps)
	_cave.debris.advance(self,_visit,_sound)
	_cave.wall.rock.set_shader_parameter("drop",_cave.debris.wet)


func paint() -> void:
	if _front():
		_cave.debris.calm(self,_cave.strike,_visit,_cave.wall.lamps)


func _exit_tree() -> void:
	_sound.stop()
	_cave.strike.restore()
	_cave.wall.restore()
	_cave.visitor.restore(stone)
	_cave.bone.restore()
	super._exit_tree()
