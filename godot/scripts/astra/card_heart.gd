extends "res://scripts/astra/legend_display.gd"

var _focus := Vector2.ZERO
var _beat := 0.0
var _since := 1.21


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_heart.gd").new()
	fx.start(ctx,"heart",["pulse","nova"])


func advance(dt: float) -> void:
	var age := seconds-cue_at
	var rush := pulse(age,0.0,0.19,0.56,2.52)
	update_display(14.4,rush)
	_since += dt
	var period := lerpf(1.59,0.83,rush)
	if _since >= period:
		_since -= period
		sound(0,-10.0,1.0+rush*0.23)
	_beat = pulse(_since,0.0,0.12,0.18,0.43)+0.72*pulse(_since,0.29,0.43,0.46,0.93)
	_focus = project(heart.lerp(source,0.52))
	layers.set_all("star",Vector4(_focus.x,_focus.y,_beat,_since))


func touch() -> void:
	if press(1.05):
		sound(1,-10.,0.9+contact.x/width*0.2)
		_since = 0.0


func paint() -> void:
	bezel()
	if _focus.y < 55.0 or _focus.y > rim or absf(_focus.x-width*0.5)>width*0.5: return
	var r := 46.0+_beat*33.0
	tile(_focus,Vector2.ONE*r,2.0,Color.WHITE,seconds*0.29)
	var age := seconds-cue_at
	if age < 2.45:
		for i in 36:
			var a := i*2.39996+age*0.39
			var d := age*(213.-44.*age)*(0.43+0.07*(i%9))
			var p := _focus+Vector2.from_angle(a)*d
			if p.y<63.0 or p.y>rim-12 or p.x<12.0 or p.x>width-12: continue
			tile(p,Vector2(12.,2.8),4.0,Color(1,1,1,pulse(age,0.,0.07,0.55,2.41)),a)
