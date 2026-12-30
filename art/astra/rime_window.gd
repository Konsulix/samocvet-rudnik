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
		for j in 13:
			var root := Vector2(region.position.x, 79 * j + random.randf_range(0,40))
			_branch(root, -0.75, random.randf_range(62,135), 2.1, 0, 2, -0.68)
			_branch(root, 1.19, random.randf_range(49,116), 1.8, 0, 2, -0.58)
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
	var n := roundi(size / 18.5)
	var step := size / n
	for j in n:
		var t := float(j) / n
		var d := Vector2.from_angle(angle)
		var r := 1.0 + (1.0-t)*size*0.0085
		_lath(p-step*d*0.23,d,step*1.52,r,t*size,0.84)
		for s: float in [-1.0,1.0]:
			var fan := 0.76 + 0.24*sin(13.0*t+s*1.16)
			var span := size*(1.0-t)*fan*random.randf_range(0.30,0.58)
			if j % 6 == 1: span *= 1.26
			if span < 4.0: continue
			var offset := step*random.randf()
			var axis := angle + s*(0.78-0.18*t+random.randf_range(-0.09,0.09))
			var root := p+d*offset
			var start := t*size+offset
			# Keep open lanes down to the stem. One side carries the broad
			# lamella, the opposite side the sparse, finer split needles.
			_lath(root,Vector2.from_angle(axis),span,0.82+span*0.011,start,0.91)
			var count := ceili(span/8.4)
			for k in count:
				var u := (k+random.randf_range(0.1,0.8))/count
				var length := minf(59.0,span*(1.0-u)*random.randf_range(0.16,0.46))
				if length < 2.0: continue
				var base := root+Vector2.from_angle(axis)*u*span
				var a := axis+s*(0.78+random.randf_range(-0.09,0.09))
				_branch(base,a,length,0.65+0.009*length,start+u*span,1,-s*0.18)
				if k%3 == 0:
					_lath(base,Vector2.from_angle(axis-s*0.81),length*0.67,0.86,start+u*span,0.79)
			if j%3 == 0: _branch(root,axis-s*0.12,span*1.19,1.02,start,2,-s*0.37)
			if j % 8 == 3 and span > 44.0:
				_branch(root,axis+s*0.08,span*1.39,1.74,start,2,-s*0.87)
		p += step*d
		angle += (curl + 0.39*sin(t*TAU))/n
