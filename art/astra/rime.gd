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
