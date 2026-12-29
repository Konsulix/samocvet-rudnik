extends "res://scripts/astra/legend_display.gd"

var _beam := 0.0
var _uv := 0.0


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_fluor.gd").new()
	fx.start(ctx,"fluor",["lamp","flash"])


func advance(dt: float) -> void:
	var age := seconds-cue_at
	var flash := pulse(age,0.0,0.14,0.59,2.4)
	update_display(6.6,flash)
	if pace >= 0.39 and pace-dt < 0.39: sound(0,-12.0,0.94+tune*0.1)
	_beam = smoothstep(0.35,3.98,pace)*1.46-0.18
	_uv = maxf(flash,pulse(pace,0.42,1.43,4.35,6.51))
	layers.set_all("lamp",Vector2(_beam,_uv))


func touch() -> void:
	if press(1.05): sound(1,-11.0,0.94+0.12*contact.x/width)


func paint() -> void:
	bezel()
	if _beam < 1.21:
		tile(Vector2(0.5*width,_beam*rim),Vector2(width*0.56,27),2.0,Color.WHITE,0.184)
	for i in 28:
		var t := fposmod(seconds*0.25+i*0.618,1.0)
		var x := width*(0.5+0.43*sin(i*1.72+0.36*t))
		tile(Vector2(x,rim*(0.92-0.73*t)),Vector2.ONE*(4+2*(i%3)),4.0,Color(1,1,1,sin(t*PI)*_uv))
