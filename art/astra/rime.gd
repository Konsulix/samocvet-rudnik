# Offline data for the Frost Bloom shaders. Run from the repository root
# with Godot --headless --path godot --script ../art/astra/rime.gd
# RGB = ridge coverage, path length * coverage, facet response * coverage.
# Premultiplied attributes survive mipmapping even on the finest barbs.
extends SceneTree

const SIDE := 1024
var map: Image
var random := RandomNumberGenerator.new()
var tile := false
var region := Rect2i()
var scale_time := 0.0


func _initialize() -> void:
	random.seed = 31829
	map = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for i in 4:
		var offset := Vector2((i % 2) * 512, (i >> 1) * 512)
		region = Rect2i(Vector2i(offset) + Vector2i(5, 5), Vector2i(502, 502))
		var p := offset + Vector2(256, 503)
		scale_time = 1.0 / 520.0
		match i:
			0:
				_fern(p, -2.13, 485, 6.4, 1.1)
				_fern(p, -0.91, 214, 3.8, -0.64)
			1:
				_fern(p, -1.31, 476, 6.8, -0.84)
				_fern(p, -2.37, 267, 3.7, 0.74)
			2:
				_fern(p, -2.23, 338, 5.1, 0.58)
				_fern(p, -1.33, 435, 6.3, 0.11)
			3:
				_fern(p, -1.05, 495, 6.6, -1.12)
				_fern(p, -2.14, 201, 4.1, 0.41)
	# One shelf of broad, faceted fern ice, one of the fine hair ice.
	for i in 2:
		var offset := Vector2i(i * 512,0)
		region = Rect2i(offset + Vector2i(5,5),Vector2i(502,502))
		map.fill_rect(region,Color.BLACK)
		random.seed = 925 + i
		var root := Vector2(offset) + Vector2(253,503)
		if i == 0:
			_frond(root, -1.02, 504.0, -1.35, 7.8)
			_frond(root, -2.52, 201.0, 0.79, 3.2)
		else:
			_frond(root, -2.23, 457.0, 1.94, 8.8)
			_frond(root, -1.13, 291.0, 0.59, 5.3)
	_save("rime_plumes")
	map.fill(Color.BLACK)
	tile = true
	# Different nucleation sites on a torus. The needles inherit a
	# hexagonal lattice, but compete for space and grow at different speeds.
	random.seed = 72135
	for k in 16:
		var root := Vector2(k % 4 + random.randf(), floorf(k / 4.0) + random.randf()) * (SIDE / 4.0)
		var heading := random.randf() * TAU
		var size := random.randf_range(115, 204)
		scale_time = 0.84 / size
		var bend := random.randf_range(-0.15, 0.15)
		for i in 6:
			var extent := size * random.randf_range(0.54, 1.24)
			if k % 3 != 0 and i > 2: extent *= 0.29
			_branch(root, heading + i * PI / 3.0, extent, 1.7 + extent * 0.008, 0.0, 3, bend)
	for k in 9:
		var root := Vector2(random.randf(), random.randf()) * SIDE
		var heading := random.randf() * TAU
		var extent := random.randf_range(245, 418)
		scale_time = 0.85 / extent
		_fern(root, heading, extent, 4.6, random.randf_range(-0.90, 0.90))
	_save("rime_crystals")
	_corona()
	quit()


func _save(name_: String) -> void:
	var result := map.save_png("res://assets/astra/" + name_ + ".png")
	assert(result == OK, error_string(result))
	print("Baked ", name_)


# Curvature changes gradually along a trunk. The leaves at its root
# form early. Ice on their tips keeps growing after the trunk has passed.
func _fern(p: Vector2, angle: float, length: float, radius: float, bend: float) -> void:
	var side := 1.0
	var n := roundi(length * 0.057)
	for k in n:
		var t := float(k) / n
		var l := length / n
		angle += (bend + sin(t * TAU * 1.7) * 0.55) / n
		var v := Vector2.from_angle(angle)
		_stroke(p, v, l + 1.0, radius * (1.0 - t * 0.87), length * t, 0.84, 0.03)
		for j in 2:
			side = -side
			var envelope := 0.71 + 0.29 * sin(1.7 + t * 6.4 + side * 0.66)
			var reach := 0.45 + 0.55 * smoothstep(0.0, 0.28, t)
			var branch := (1.0 - t) * length * envelope * reach * random.randf_range(0.31, 0.64)
			if k % 5 == j: branch *= 1.32
			if branch < 3.0: continue
			var a := angle + side * (0.86 - 0.24 * t + random.randf_range(-0.09, 0.05))
			var inset := l * random.randf()
			_branch(p + v * inset, a, branch, 0.77 + branch * 0.017, length * t + inset, 3, -side * 0.42)
		p += l * v


func _branch(p: Vector2, a: float, extent: float, radius: float, start: float, order: int, bend: float) -> void:
	var n := 1 if extent < 9.0 else ceili(extent / (8.9 if order > 2 else 6.1))
	var step := extent / n
	var light := random.randf_range(0.44, 1.0)
	for i in n:
		var t := float(i) / n
		var d := Vector2.from_angle(a + bend * t)
		var r := radius * (1.0 - t * 0.72)
		_stroke(p, d, step + 0.47, r, start + t * extent, light, 0.7 / n)
		if order > 0 and extent > 10:
			for side in [-1, 1]:
				var s := float(side)
				if random.randf() < (0.28 if order > 1 else 0.57): continue
				var size := extent * (1.04 - t) * random.randf_range(0.15, 0.44)
				if size < 2.4: continue
				var off := step * random.randf()
				var dir := a + bend * t + s * (PI / 3.0 - 0.19 * t + random.randf_range(-0.09, 0.06))
				_branch(p + d * off, dir, size, maxf(0.54, r * 0.55), start + t * extent + off, order-1, -s * 0.2)
		p += step * d


func _stroke(p: Vector2, v: Vector2, extent: float, radius: float, start: float, energy: float, taper: float) -> void:
	var q := p + v * extent
	var pad := Vector2.ONE * (radius + 1.05)
	var lo := Vector2i((p.min(q) - pad).floor())
	var hi := Vector2i((p.max(q) + pad).ceil())
	for py in range(lo.y, hi.y):
		for px in range(lo.x, hi.x):
			if not tile and not region.has_point(Vector2i(px, py)): continue
			var r := Vector2(px + 0.5, py + 0.5) - p
			var x := r.dot(v)
			var y := r.cross(v)
			var u := clampf(x, 0, extent)
			var rad := radius * (1.0 - taper * u / extent)
			var dist := Vector2(x-u, y).length()
			if dist > rad + 0.6: continue
			var cover := clampf(rad + 0.56 - dist, 0.0, 1.0)
			cover *= 0.81 + 0.19 * clampf(1.0 - dist / rad, 0.0, 1.0)
			var pos := Vector2i(px & 1023, py & 1023)
			var old := map.get_pixelv(pos)
			if old.r > cover: continue
			var light := energy * (0.41 if y < 0 else 0.89) + random.randf() * 0.19
			if absf(y) < 0.44: light += 0.18
			map.set_pixelv(pos, Color(cover, minf(1.0, (start + u) * scale_time) * cover, light * cover))


# A lath in a frost flower. The two sides of the raised rib see different
# parts of the sky. Include the translucent skirts, fine stripes inside a
# facet and the paired bright bevels. A point grows out only after its root.
func _lath(p: Vector2, d: Vector2, length: float, w: float, start: float, tone: float) -> void:
	var q := p + d * length
	var pad := Vector2.ONE * (w * 1.38 + 1.0)
	var lo := Vector2i((p.min(q) - pad).floor()).max(region.position)
	var hi := Vector2i((p.max(q) + pad).ceil()).min(region.end)
	var bias := random.randf_range(-0.15,0.12)
	var sign_y := -1.0 if d.x + 0.43*d.y < 0 else 1.0
	for py in range(lo.y,hi.y):
		for px in range(lo.x,hi.x):
			var r := Vector2(px+0.5, py+0.5) - p
			var x := r.dot(d)
			if x < -1.0 or x > length+0.8: continue
			var u := clampf(x/length,0.0,1.0)
			var y := r.cross(d)
			var rad := w * (0.50 + minf(0.50,x/(w*1.7))) * (1.0-0.30*u)
			rad = maxf(0.12,minf((length-x)*0.82,rad))
			if absf(y) > rad*1.35+0.66: continue
			var side := (y / rad + bias) * sign_y
			var t := absf(side)
			var grain := random.randf()
			var rib := 1.0 - smoothstep(0.035,0.32,t)
			var bevel := smoothstep(0.64,0.89,t)*(1.0-smoothstep(0.89,1.07,t))
			var stripe := 0.08*sin(x*0.39+y*1.82) + 0.06*cos(x*0.07-y*5.4)
			var coverage := (0.90 + 0.10 * grain) * maxf(clampf(rad+0.6-absf(y),0.0,1.0),0.24*(1.0-smoothstep(0.73,1.35,t)))
			coverage *= clampf(0.68 + stripe + 0.32 * rib + 0.37 * bevel + 0.18 * tone,0.0,1.0)
			var pos := Vector2i(px,py)
			if map.get_pixelv(pos).r > coverage: continue
			var flash := 0.19 if side < 0.0 else 0.59
			var facet := clampf(flash*tone + 0.22*grain + 0.43*rib + 0.46*bevel + stripe,0.0,1.0)
			map.set_pixelv(pos, Color(coverage,clampf((start+x)*scale_time,0.0,1.0)*coverage,facet*coverage))


func _blade(p: Vector2, angle: float, size: float, w: float, start: float, level: int, turn: float) -> void:
	var d := Vector2.from_angle(angle)
	_lath(p,d,size,w,start,random.randf_range(0.48,1.14))
	if size < 9.0 or level == 0: return
	var n := ceili(size / (9.5 if level > 1 else 6.7))
	for s in [-1,1]:
		var sign_y := float(s)
		for j in n:
			if random.randf() < (0.18 if level > 1 else 0.41): continue
			var t := (float(j)+random.randf_range(0.23,0.93))/n
			var growth := (1.00-t) * (0.68+0.32*sin(t*9.3+0.42*sign_y))
			var span := size * growth * random.randf_range(0.25,0.61)
			if j % 4 == 2: span *= 1.32
			if span < 2.6: continue
			var axis := angle + sign_y * (0.97-0.28*t + random.randf_range(-0.11,0.06)) + turn*t*0.36
			_blade(p+d*size*t,axis,span,maxf(0.65,w*random.randf_range(0.22,0.56)),start+t*size,level-1,sign_y*0.25)


func _frond(p: Vector2, angle: float, size: float, curl: float, w: float) -> void:
	scale_time = 0.97/size
	var n := roundi(size/19.4)
	var step := size/n
	for j in n:
		var t := float(j)/n
		var d := Vector2.from_angle(angle)
		var r := (1.0-t*0.82) * w
		_lath(p-step*d*0.19,d,step*1.48,r,t*size,0.91)
		for s in [-1,1]:
			var sign_y := float(s)
			var fan := 0.68 + 0.23*sin(12.4*t+sign_y*1.16) + 0.13*cos(19.2*t)
			var span := size * (1.0-t) * fan * random.randf_range(0.29,0.61) * (0.32 + 0.68*smoothstep(0.0,0.31,t))
			if j % 6 == 1: span *= 1.24
			if span < 4.0: continue
			var offset := step*random.randf()
			var axis := angle + sign_y * (0.68 + 0.17*sin(4.2*t+1.6)+random.randf_range(-0.08,0.09))
			var root := p+d*offset
			_blade(root,axis,span,0.69+span*0.026,t*size+offset,2,-sign_y*0.18)
			_branch(root,axis-sign_y*0.14,span*1.18,1.29,t*size+offset,2,-sign_y*0.44)
		p += step*d
		angle += (curl + 0.28*sin(t*6.28))/n


# A hexagonal ice dendrite, grown on a tilted plane. Its six sectors have
# the same crystallographic axes, but compete for vapour independently.
# The same field can seed a real facet, the glass or a refreezing droplet.
func _corona() -> void:
	random.seed = 80145
	tile = false
	map = Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	region = Rect2i(5,5,SIDE-10,SIDE-10)
	scale_time = 1.0/514.0
	var root := Vector2(512,512)
	for s in 6:
		var angle := 0.18 + s*PI/3.0
		var d := Vector2.from_angle(angle)
		var reach := random.randf_range(396,495)
		_lath(root,d,reach,9.3,0,0.91)
		for sign_y in [-1.0,1.0]:
			var sign_f := float(sign_y)
			var a := angle + sign_f * PI / 3.0
			for i in 7:
				var u := [0.09,0.22,0.38,0.52,0.61,0.77,0.88][i] as float
				var share := [0.132,0.25,0.36,0.15,0.285,0.172,0.070][i] as float
				var dist := reach*(u+random.randf_range(-0.012,0.012))
				var extent := share*reach*random.randf_range(0.77,1.19)
				var p := root + d*dist
				_blade(p,a,extent,2.8+extent*0.017,dist,2,-sign_f*0.23)
				_lath(p-d*9.7,Vector2.from_angle(a),extent*0.79,1.9,dist,0.73)
				if i in [1,2,4]: _branch(p-d*14.3,a,extent*0.81,1.08,dist,2,sign_f*0.13)
		for dist in [19.0,34.0,65.0]:
			var p := root + d*float(dist)
			_lath(p,Vector2.from_angle(angle + 2.0*PI/3.0),float(dist)+1.2,2.4,float(dist),0.9)
	# Wet/icy domains, in A, independent of the ridges in RGB. Use a
	# mirrored repeat on glass so the irregular melt lines have no seams.
	var noise := FastNoiseLite.new()
	noise.seed = 1548
	noise.frequency = 0.0105
	noise.fractal_octaves = 6
	noise.fractal_gain = 0.59
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 35.0
	noise.domain_warp_frequency = 0.0071
	var field := noise.get_image(SIDE,SIDE,false,false,true)
	for j in SIDE:
		for i in SIDE:
			var c := map.get_pixel(i,j)
			c.a = 0.03 + 0.94 * field.get_pixel(i,j).r
			map.set_pixel(i,j,c)
	_save("rime_corona")
