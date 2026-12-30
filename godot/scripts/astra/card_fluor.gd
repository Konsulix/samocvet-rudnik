extends "res://scripts/astra/legend_display.gd"

var _back: CardFluor
var _entry: Dictionary
var _beam := 0.0
var _uv := 0.0


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_fluor.gd").new()
	fx._entry = ctx.data
	fx.start(ctx,"fluor",["lamp","flash"])


# A single light clock for crystal, fingerprints and the hidden route.
# Reuse the game's edge drag, async capture and inventory swipe guard.
func prepare(step: int) -> void:
	super.prepare(step)
	if step != 3 or card.has_meta("fluor_back"): return
	card.set_meta("fluor_back",true)
	_back = CardFluor.new()
	_back.card = card
	_back.view = view
	_back.info = info
	_back.s = _entry
	_back.glow = Color("72ffdc")
	_back.local_uv = 0.0
	card.add_child(_back)


func advance(dt: float) -> void:
	var age := seconds-cue_at
	var flash := pulse(age,0.0,0.14,0.59,2.4)
	update_display(6.6,flash)
	if pace >= 0.39 and pace-dt < 0.39: sound(0,-12.0,0.94+tune*0.1)
	_beam = smoothstep(0.35,3.98,pace)*1.46-0.18
	_uv = maxf(flash,pulse(pace,0.42,1.43,4.35,6.51))
	if is_instance_valid(_back): _back.local_uv = _uv
	layers.set_all("lamp",Vector2(_beam,_uv))


func touch() -> void:
	if is_instance_valid(_back) and (_back._turning or _back._side != 0): return
	if press(1.05): sound(1,-11.0,0.94+0.12*contact.x/width)


func paint() -> void:
	bezel()
	if _beam < 1.21:
		tile(Vector2(0.5*width,_beam*rim),Vector2(width*0.56,27),2.0,Color.WHITE,0.184)
	for i in 28:
		var t := fposmod(seconds*0.25+i*0.618,1.0)
		var x := width*(0.5+0.43*sin(i*1.72+0.36*t))
		tile(Vector2(x,rim*(0.92-0.73*t)),Vector2.ONE*(4+2*(i%3)),4.0,Color(1,1,1,sin(t*PI)*_uv))


func _exit_tree() -> void:
	if is_instance_valid(_back):
		if is_instance_valid(card):
			card.remove_meta("fluor_back")
			if _back._side != 0 or _back._turning:
				card.modulate.a = 1.0
				for h in _back._halo:
					if is_instance_valid(h): h.visible = true
		_back.queue_free()
	super._exit_tree()
