# Offline companion to rime.gd. Three banks of intergrown ice.
# Godot --headless --path godot --script ../art/astra/rime_window.gd
extends "rime.gd"

func _initialize() -> void:
	map = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for i in 3:
		random.seed = 41374 + i * 75
		region = Rect2i(341 * i, 0, 340, SIDE)
		# Thin veins conduct the cold along the frame. Crowns grow up
		# out of these, with a second tier curling across the first.
		scale_time = 1.0 / 590.0
		for j in 17:
			var root := Vector2(region.position.x, 62 * j + random.randf_range(0,40))
			_branch(root, -0.75, random.randf_range(62,161), 2.8, 0, 3, -0.68)
			_branch(root, 1.19, random.randf_range(49,116), 2.0, 0, 3, -0.58)
		match i:
			0:
				_spray(1038, -1.45, 445, 1.19)
				_spray(812, -0.32, 291, -1.68)
				_spray(711, -1.32, 261, 1.93)
				_spray(553, -0.53, 417, -1.19)
				_spray(412, -1.33, 325, 0.46)
				_spray(22, 1.57, 314, -1.7)
			1:
				_spray(1014, -0.38, 365, -1.76)
				_spray(955, -1.37, 235, 0.59)
				_spray(737, -1.55, 442, 1.14)
				_spray(593, -0.28, 268, -1.08)
				_spray(375, -1.55, 295, 1.43)
				_spray(25, 0.58, 398, 1.03)
			2:
				_spray(1009, -1.42, 320, 1.58)
				_spray(834, -0.42, 394, -1.52)
				_spray(682, -1.43, 342, 0.61)
				_spray(481, -1.44, 384, 1.08)
				_spray(85, 0.61, 321, 1.71)
				_spray(-25, 1.51, 319, -1.95)
	_save("rime_window")
	quit()


func _spray(y: float, angle: float, size: float, curl: float) -> void:
	var p := Vector2(region.position.x - 3, y)
	var n := roundi(size / 14.5)
	var step := size / n
	for j in n:
		var t := float(j) / n
		var d := Vector2.from_angle(angle)
		var r := 1.0 + (1.0-t)*size*0.012
		_lath(p-step*d*0.23,d,step*1.52,r,t*size,0.84)
		for s: float in [-1.0,1.0]:
			var fan := 0.76 + 0.24*sin(13.0*t+s*1.16)
			var span := size*(1.0-t)*fan*random.randf_range(0.31,0.61)
			if j % 6 == 1: span *= 1.26
			if span < 4.0: continue
			var offset := step*random.randf()
			var axis := angle + s*(0.78-0.18*t+random.randf_range(-0.09,0.09))
			var root := p+d*offset
			var start := t*size+offset
			_blade(root,axis,span,0.66+span*0.021,start,2,-s*0.19)
			_branch(root,axis-s*0.12,span*1.18,1.14,start,2,-s*0.37)
			if j % 8 == 3 and span > 44.0:
				_branch(root,axis+s*0.08,span*1.53,2.4,start,3,-s*0.87)
		p += step*d
		angle += (curl + 0.39*sin(t*TAU))/n
