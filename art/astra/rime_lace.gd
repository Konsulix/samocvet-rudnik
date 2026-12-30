# Offline companion to rime.gd. RGB holds coverage, path and facet.
# Godot --headless --path godot --script ../art/astra/rime_lace.gd
extends "rime.gd"


func _initialize() -> void:
	random.seed = 7346
	map = Image.create_empty(1024,512,false,Image.FORMAT_RGB8)
	for i in 4:
		_link(i)
		_lens(i)
	_comb()
	_pane()
	_save("rime_lace")
	quit()


# Both ends are fixed so an arm can join two arrested beads. The elbow
# and lateral growth vary independently. Reflect across the axis in play.
func _link(i: int) -> void:
	var offset := Vector2(256*(i%2),128*(i>>1))
	region = Rect2i(Vector2i(offset)+Vector2i(1,1),Vector2i(254,126))
	scale_time = 1.0/253.0
	var p := offset+Vector2(3,64)
	for j in 10:
		var t := (j+1)*0.1
		var sway := sin(PI*t)*(14.0*sin(6.7*t+i)+random.randf_range(-6,6))
		var q := offset+Vector2(3+250*t,64+sway)
		var d := p.direction_to(q)
		var axis := d.angle()
		var start := 25.0*j
		_lath(p-d,d,p.distance_to(q)+3.0,2.4-1.6*t,start,0.93)
		for s: float in [-1.0,1.0]:
			if random.randf() < 0.18: continue
			var off := random.randf_range(1,17)
			var extent := (1.0-0.58*t)*random.randf_range(26,79)
			var a := axis+s*random.randf_range(0.65,1.13)
			_branch(p+off*d,a,extent,1.49,start+off,2,-s*0.49)
			_branch(p+(off+5)*d,a,extent*0.59,0.82,start+off+5,1,-s*0.22)
		p = q


# Partial needles radiate from a trapped pocket, with fine stress cracks
# from the outside. Leave a clear volume between the two systems.
func _lens(i: int) -> void:
	var offset := Vector2(128*(i%2),256+128*(i>>1))
	region = Rect2i(Vector2i(offset),Vector2i(128,128))
	scale_time = 0.01
	var p := offset+Vector2(random.randf_range(47,76),random.randf_range(49,83))
	for j in 6:
		if i == j or j == 4: continue
		var a := j*PI/3.0+random.randf_range(-0.15,0.15)
		_branch(p,a,random.randf_range(21,67),1.04,0,1,random.randf_range(-0.17,0.28))
	for k in 9:
		var d := Vector2.from_angle(k*0.698+random.randf_range(-0.22,0.22))
		var q := offset+Vector2(64,64)+d*65.0
		_branch(q,(-d).angle()+random.randf_range(-0.77,0.77),random.randf_range(21,69),0.94,0,1,0.25)


func _comb() -> void:
	region = Rect2i(256,256,256,256)
	for j in 68:
		var root := Vector2(256+j*3.79,384+random.randf_range(-3,3))
		for s: float in [-1.0,1.0]:
			var a := s*PI*0.5+0.29*sin(0.19*j)+random.randf_range(-0.31,0.31)
			var extent := 23.0+random.randf()*random.randf()*91.0
			_branch(root,a,extent,random.randf_range(0.89,1.97),0,1,0.13)


# Wrap a broken lattice around a torus. A crack splinters into finer
# threads as it steps between plates. The growing front reveals a strip
# of this network, never a solid rim.
func _pane() -> void:
	region = Rect2i(512,0,512,512)
	var nodes := PackedVector2Array()
	const N := 14
	for j in N*N:
		var p := Vector2(j%N,floorf(float(j)/N))*512.0/N
		nodes.append(p+Vector2(random.randf_range(-16,16),random.randf_range(-16,16)))
	for j in N*N:
		for stride: int in [1,N]:
			if random.randf() < 0.23: continue
			var a := nodes[j]
			var b := nodes[(j+stride)%nodes.size()]
			if stride == 1 and j%N == N-1: b = nodes[j-N+1]+Vector2(512,0)
			if stride == N and j >= N*(N-1): b.y += 512
			var mid := a.lerp(b,0.52)+Vector2(random.randf_range(-9,9),random.randf_range(-9,9))
			var angle := a.angle_to_point(mid)+random.randf_range(-1.6,1.6)
			var size := random.randf_range(22,70)
			var state := random.state
			for dx in [-512,0,512]:
				for dy in [-512,0,512]:
					var shift := Vector2(512+dx,dy)
					if not region.grow(104).has_point(Vector2i(mid+shift)): continue
					random.state = state
					_crack(a+shift,mid+shift)
					_crack(mid+shift,b+shift)
					_branch(mid+shift,angle,size,1.04,0,2,0.22)
					_branch(mid+shift,angle-1.08,size*0.68,0.78,0,2,-0.23)


func _crack(a: Vector2, b: Vector2) -> void:
	var p := a
	for i in 3:
		var q := a.lerp(b,(i+1)/3.0)
		if i < 2: q += Vector2(random.randf_range(-2.2,2.2),random.randf_range(-2.2,2.2))
		var d := p.direction_to(q)
		_stroke(p,d,maxf(0.1,p.distance_to(q)),0.74,0,0.74,0.27)
		if i == 1: _branch(p,d.angle()+1.03,random.randf_range(7,19),0.73,0,1,-0.11)
		p = q
