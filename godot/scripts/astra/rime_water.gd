# A bead keeps its position and mass through the change of season.
# Only its own small bounding box is shaded, even during the main thaw.
extends Node2D

signal seized(at: Vector2, radius: float, contact: int)
signal released

class Drop:
	var p: Vector2
	var r := 0.0
	var mass: float
	var born: float
	var lock: float
	var slip: float
	var salt: float
	var speed := 0.0
	var distance := 0.0
	var pause := 0.0
	var landed := false
	var runoff := false
	var frozen := false
	var squash := 0.0
	var tail := 0.0
	var contact := -1
	var fade := 1.0

var _drops: Array[Drop] = []
var _water: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _now := 0.0
var _sill := 0.0
var _bottom := 0.0
var area := Rect2()


func setup(shader: ShaderMaterial, seed_value: int) -> void:
	_water = shader
	material = _water
	_rng.seed = seed_value
	visible = false


func _bead(p: Vector2, radius: float, birth: float, freeze: float, speed: float, runoff: bool, contact := -1) -> void:
	var b := Drop.new()
	b.p = p
	b.born = birth
	b.mass = radius * radius
	b.lock = freeze
	b.slip = speed
	b.salt = _rng.randf_range(0.0, TAU)
	b.runoff = runoff
	b.contact = contact
	_drops.append(b)


# Only connect to stationary beads still on the viewing pane.
func neighbour(p: Vector2, gap: float, limit: float) -> Vector2:
	var target := Vector2.ZERO
	for b in _drops:
		if not b.frozen or b.fade < 0.3 or b.p.y > _sill+2.0: continue
		var distance := p.distance_to(b.p)
		if distance > gap and distance < limit:
			target = b.p-p
			limit = distance
	return target


# Pick separated condensation points on this silhouette and its two
# banks. Give runoff its own lanes so the moving water crosses the slate.
func thaw(size: Vector2, peaks: PackedVector2Array, next_snap: float) -> void:
	var sites := PackedVector2Array()
	var order := range(12)
	for i in range(11,0,-1):
		var j := _rng.randi_range(0,i)
		var prev: int = order[i]
		order[i] = order[j]
		order[j] = prev
	var west := _rng.randf() < 0.5
	for i in 12:
		var runoff := i in [2,3,8]
		var p := Vector2.ZERO
		for attempt in 8:
			if runoff:
				var lane := 0.24 if i == 2 else (0.76 if i == 3 else 0.5)
				p = size*Vector2(lane+_rng.randf_range(-0.13,0.13),_rng.randf_range(0.65,0.93))
			elif i in [0,4,7,10]:
				var k := 0 if i == 0 else _rng.randi_range(1,peaks.size()-1)
				p = peaks[k]+Vector2.from_angle(_rng.randf()*TAU)*(0.0 if i == 0 else _rng.randf_range(15,77))
			else:
				var x := _rng.randf_range(0.06,0.32)
				p = size*Vector2(x if west else 1.0-x,_rng.randf_range(0.19,0.79))
			p = p.clamp(Vector2(22,79),size-Vector2(22,19))
			var clear := true
			for other in sites:
				if other.distance_squared_to(p) < 52.0*52.0:
					clear = false
					break
			if clear: break
		sites.append(p)
		if i in [1,5,6,9,11]: west = not west
		var birth := _now + 0.225*i + 0.54*p.y/size.y + _rng.randf_range(-0.15,0.15)
		var freeze := next_snap - 1.22 + float(order[i]) * 0.145
		var r := _rng.randf_range(6.1,9.3) if i % 3 == 1 else _rng.randf_range(10.3,14.4)
		var speed := _rng.randf_range(14,39) if not runoff else 94.0
		_bead(p, r, birth, freeze, speed, runoff)
		var side := 1.0 if i%2 == 0 else -1.0
		_bead(p+Vector2(6.0*side, 2.18*r),r*0.52,birth+0.12,freeze+0.25,4.0,false)
		if i % 2 == 0:
			_bead(p+Vector2(-13.0*side,-17), r*0.34,birth+0.33,freeze+0.13,14.0,false)


func finger(p: Vector2, size: Vector2, contact: int) -> void:
	var side := 1.0 if p.x < size.x * 0.5 else -1.0
	# A touch during the snap also releases any star caught underneath.
	for b in _drops:
		if b.frozen and p.distance_squared_to(b.p) < 52.0*52.0:
			b.frozen = false
			b.contact = contact
			b.lock = _now+1.15
			b.mass *= b.fade*b.fade
			b.fade = 1.0
	# Two larger drops on the lower lip and three beads on the sides.
	for i in 5:
		var offset: Vector2 = [Vector2(18,34),Vector2(-31,19),Vector2(51,-4),Vector2(-12,46),Vector2(38,-29)][i]
		offset.x *= side
		var at := (p+offset).clamp(Vector2(15,68),size-Vector2(15,13))
		_bead(at,[10.7,7.6,4.9,5.1,3.8][i],_now+0.065*i,_now+1.23+0.13*i,
			[49.0,35.0,15.0,7.0,13.0][i],false,contact)


func _slide(b: Drop, dt: float) -> void:
	var age := _now-b.born
	if age <= 0.0: return
	if b.frozen:
		var t := _now-b.lock
		var life := 1.18 if b.contact >= 0 else 2.47
		b.fade = 1.0-smoothstep(life*0.52,life,t)
		b.tail = maxf(0.0,b.tail-58.0*dt)
		return
	b.r = sqrt(b.mass)*smoothstep(0.0,0.39,age)
	var rail := _sill-0.64*b.r
	var gap := rail-b.p.y
	if gap < 0.01 and not b.landed:
		b.landed = true
		b.pause = _now + 0.46 + 0.07*b.salt
		b.speed = 0.0
		if b.runoff: released.emit()
	var limit := _bottom-0.45*b.r if b.runoff and b.landed and _now > b.pause else rail
	var pinned := b.p.y >= limit-0.01
	var flatten := 0.59 if pinned else 0.0
	if b.p.y >= _bottom-0.45*b.r-0.1: flatten = 0.96
	b.squash = move_toward(b.squash,flatten,dt*4.8)
	# Contact-line pinning and release. Distance controls the wobble,
	# so it stops moving when the bead stops.
	var gate := sin(age*5.4+b.salt) + 0.38*sin(age*12.3-b.salt)
	var pull := 0.09+1.98*smoothstep(-0.48,0.68,gate)
	if b.p.y > _sill: pull = maxf(0.93,pull)
	var target := b.slip*pull*smoothstep(0.30,0.69,age)
	b.speed = 0.0 if pinned else lerpf(b.speed,target, minf(dt*14.0,1.0))
	var dy := minf(b.speed*dt,maxf(0.0,limit-b.p.y))
	b.p.y += dy
	b.distance += dy
	b.p.x += dy*(0.115*cos(0.064*b.distance+b.salt)+0.05*cos(0.16*b.distance))
	var retreat := 10.0 if b.speed > 15.0 else 31.0
	if b.runoff and b.p.y > _sill:
		# Flatten against the foot before stopping. Wait for the wet
		# trail to leave the button before freezing the puddle.
		var gap_bottom := _bottom-0.45*b.r-b.p.y
		b.squash = maxf(b.squash,0.96*(1.0-smoothstep(0.0,1.26*b.r,gap_bottom)))
		if gap_bottom < 0.1: retreat = 115.0
	b.tail = clampf(b.tail+dy-dt*retreat,0.0,3.54*b.r)
	if _now < b.lock: return
	if b.runoff and (b.squash < 0.95 or b.tail > 0.3*b.r): return
	b.frozen = true
	b.speed = 0.0
	b.lock = _now
	if b.r > 0.5: seized.emit(b.p,b.r,b.contact)


func _coalesce(a: Drop, b: Drop) -> void:
	if a.frozen or b.frozen or a.r < 0.8 or b.r < 0.8: return
	if a.contact != b.contact or a.p.distance_squared_to(b.p) > (a.r+b.r)*(a.r+b.r)*0.84: return
	if b.mass > a.mass:
		_coalesce(b,a)
		return
	var total := a.mass+b.mass
	a.p = a.p.lerp(b.p, b.mass/total)
	a.mass = minf(total, 17.5*17.5)
	a.slip = minf(115.0,a.slip*1.13)
	a.speed += 16.0
	b.r = 0.0
	b.fade = 0.0


func step(now: float, dt: float, sill: float, bottom: float) -> void:
	_now = now
	_sill = sill
	_bottom = bottom-4.2
	area = Rect2()
	for b in _drops: _slide(b,dt)
	for i in _drops.size():
		var b := _drops[i]
		if not b.frozen and b.r > 0.8:
			for j in range(i+1,_drops.size()): _coalesce(b,_drops[j])
	for i in range(_drops.size()-1,-1,-1):
		var b := _drops[i]
		if b.fade <= 0.0:
			_drops.remove_at(i)
		elif b.r >= 0.55:
			var rect := _box(b)
			area = area.merge(rect) if area.has_area() else rect
	visible = area.has_area()
	if visible: queue_redraw()


func _box(b: Drop) -> Rect2:
	var w := 3.0+b.r*(1.15+0.74*b.squash)
	var h := 3.0+1.7*b.r
	var top := maxf(h, b.tail+0.42*b.r)
	return Rect2(b.p.x-w, b.p.y-top, w*2.0, top+h)


func _draw() -> void:
	for b in _drops:
		if b.r < 0.55: continue
		var rect := _box(b)
		var pts := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
			rect.end,Vector2(rect.position.x,rect.end.y)])
		var q := PackedVector2Array()
		var packed := Vector2(16.0*roundf(b.r*10.0),16.0*roundf(b.tail/b.r*10.0))
		for p in pts: q.append((p-b.p)/b.r + packed)
		# Pack the wake and the radius into vertex attributes above the range of
		# local UVs (±8 radii). No per-drop materials.
		var freeze := smoothstep(0.0,0.44,_now-b.lock) if b.frozen else 0.0
		# Velocity is zero once locked. Reuse its channel for orientation.
		var motion := b.salt/TAU if freeze > 0.004 else clampf(b.speed/132.0,0.0,1.0)
		var data := Color(motion,b.squash,freeze if freeze > 0.004 else 0.0,b.fade)
		var attributes := PackedColorArray([data])
		draw_primitive(pts,attributes,q)
