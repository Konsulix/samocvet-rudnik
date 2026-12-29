# Curtains behind the find. A short tap excites the field locally.
extends "res://scripts/astra/legend_display.gd"


static func attach(ctx: Dictionary) -> void:
	var fx: Node2D = load("res://scripts/astra/card_aurora.gd").new()
	fx.start(ctx, "aurora", ["wind", "spark"])


func advance(dt: float) -> void:
	var force := pulse(seconds-cue_at, 0.0, 0.22, 0.6, 2.15)
	update_display(14.4,force)
	if pace >= 0.38 and pace-dt < 0.38:
		sound(0,-11.5,0.96+tune*0.085)
	elif pace >= 7.5 and pace-dt < 7.5:
		sound(0,-14.5,1.05-tune*0.14,0.35)


func touch() -> void:
	if press(1.05):
		sound(1,-10.0,0.92+0.16*contact.x/width)


func paint() -> void:
	bezel()
	if seconds-cue_at > 2.5: return
	var t := seconds-cue_at
	for i in 12:
		var age := t - float(i%5)*0.065
		if age < 0.0 or age > 1.94: continue
		var point := contact + Vector2.from_angle(i*2.4+tune)*(5.0+34.0*age)
		point.y -= 30.0*age*age
		var fade := pulse(age,0.02,0.26,0.52,1.9)
		if point.x < 9 or point.x > width-9 or point.y < 60 or point.y > rim-6: continue
		tile(point,Vector2(7.5,11.0),2.0,Color(1.0,1.0,1.0,fade*0.86))
