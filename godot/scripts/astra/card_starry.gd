# One moving light from the heart of a find to the enamel under the words.
extends "res://scripts/astra/legend_stage.gd"

const Glass := preload("res://scripts/astra/legend_starry_glass.gd")
const Chart := preload("res://scripts/astra/legend_starry_sky.gd")

class Night:
	var glass := Glass.new()
	var sky := Chart.new()

	func build() -> void:
		glass.build()
		sky.build()


var _night := Night.new()
var _seed: int
var _mineral: String
var _split := false
var _sun := Vector4.ZERO
var _wave := Vector3(.0,.0,-3.)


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
	_mineral = String(ctx.data.get("astra",""))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("sky="):
			_split = arg=="sky=two"
	install(ctx,"starry")


func setup_job() -> Callable:
	_night.glass.read(self,_mineral,_seed)
	_night.sky.open(self,_split,_seed,_night.glass.hue)
	return _night.build


func prepare(step: int) -> void:
	match step:
		1: _night.glass.setup(self)
		2: _night.sky.setup(self)


func touch() -> void:
	pass


func advance(dt: float) -> void:
	_night.sky.advance(self,dt,.0,_sun,_wave)
	_night.glass.advance(self,_sun,.17+.053*sin(1.37*seconds))


func paint() -> void:
	pass


func _exit_tree() -> void:
	_night.glass.restore()
	_night.sky.restore()
	super._exit_tree()
