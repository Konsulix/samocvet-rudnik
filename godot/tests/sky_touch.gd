extends Node
## The Mines sky under a finger: how evenly it goes, how far a flick throws it, what a tap opens, the pinch.
##   --headless --fixed-fps 60 res://tests/sky_touch.tscn -- save=<name>
var s: MinesSky

func _finger(at: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at
	e.pressed = down
	s._gui_input(e)

func _move(at: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = at
	s._gui_input(e)

func _tap(at: Vector2) -> void:
	_finger(at, true)
	await _wait(3)
	_finger(at, false)
	await _wait(2)

func _wait(n: int) -> void:
	for i in n: await get_tree().process_frame

func _say(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])

func _fresh(area: int) -> void:
	if Ov.is_open(): Ov.close()
	if s: s.queue_free()
	await _wait(30)
	Save.d.area = area
	Save.d.reached = area
	s = MinesSky.new()
	add_child(s)
	await _wait(90)

func _shut() -> void:
	Ov.close()
	await _wait(60)

func _ready() -> void:
	Save.d.boss_tier = [3, 2, 1, 0]
	Save.d.boss_won = [true, true, true, false]
	await _wait(10)
	await _fresh(3)
	# a finger at one speed, its touches coming out of step with the frames (none, one or two a frame)
	var x := 330.0
	_finger(Vector2(x, 300), true)
	var way: Array = []
	var rounded: Array = []
	var last := 0.0
	var last_r := 0.0
	for f in 60:
		for k in [1, 2, 0, 1, 1, 0, 2, 1][f % 8]:
			x -= 2.3
			_move(Vector2(x, 300))
		await get_tree().process_frame
		var h: Node2D = s._holds[3]
		var p: Vector3 = s._see(MinesSky.place(3))
		var c: float = h.position.x + s._plates[3].size.x / 2.0
		if absf(c - p.x) > 0.01: _say(false, "the plate is off its figure by %.3f" % (c - p.x))
		if f > 12:
			way.append(c - last)
			rounded.append(roundf(c) - last_r)
		last = c
		last_r = roundf(c)
	var spread := func(a: Array) -> float:
		var m := 0.0
		for v: float in a: m += v / a.size()
		var q := 0.0
		for v: float in a: q += (v - m) * (v - m) / a.size()
		return sqrt(q)
	print("STEADY a frame's step %.2f pt +- %.2f; the touches themselves +- %.2f" % [way[20], spread.call(way), 2.3 * 1.5 * sqrt(0.5)])
	await _wait(20)
	OS.delay_msec(80)
	var y0 := s.yaw
	_finger(Vector2(x, 300), false)
	await _wait(60)
	_say(absf(s.yaw - y0) < 0.01, "a finger that stopped throws nothing (%.1f deg)" % rad_to_deg(s.yaw - y0))
	# flicks
	for v: float in [250.0, 700.0, 1500.0, 2600.0]:
		await _fresh(3)
		x = 340.0
		_finger(Vector2(x, 300), true)
		var from := s.yaw
		for f in 7:
			x -= v / 60.0
			await _tick()
			_move(Vector2(x, 300))
		_finger(Vector2(x, 300), false)
		await _wait(240)
		print("FLICK %4d pt/s: %.0f degrees in all, %.0f of them under the finger" % [v, rad_to_deg(s.yaw - from), rad_to_deg((340.0 - x) * 1.5 / s._focal() / cos(s.pit))])
	# taps
	await _fresh(3)
	for side: float in [0.02, 0.5, 0.98]:
		var r := Rect2((s._holds[3] as Node2D).position, s._plates[3].size)
		await _tap(r.position + r.size * Vector2(side, 0.9))
		_say(Ov.is_open() and s._sel == 3, "a tap on the plate at %.0f%% opens the card" % (side * 100))
		await _shut()
	var r := Rect2((s._holds[3] as Node2D).position, s._plates[3].size)
	_finger(r.get_center(), true)
	for k in 8:
		await _tick()
		_move(r.get_center() - Vector2(6.0 * k, 0))
	_finger(r.get_center() - Vector2(48, 0), false)
	await _wait(5)
	_say(not Ov.is_open(), "a drag from the plate turns the sky, no card")
	# the arrows, fast
	await _fresh(3)
	for k in 5:
		s._step(1)
		await _wait(3)
	await _wait(120)
	var c: int = s._centre()
	_say(c == 0 and String((s._arrows[1].get_meta("name") as Label).text) == String(Data.AREAS[1].n) and (s._arrows[1].get_meta("name") as Label).modulate.a > 0.99, "five quick arrows: mine %d, the next is said %s" % [c, (s._arrows[1].get_meta("name") as Label).text])
	# a pinch: what was under the fingers stays there
	await _fresh(3)
	var at := Vector2(240, 380)
	var spot := s._under(at)
	_finger(at - Vector2(30, 0), true, 0)
	_finger(at + Vector2(30, 0), true, 1)
	for k in 20:
		await _tick()
		_move(at - Vector2(30 + 2 * k, 0), 0)
		_move(at + Vector2(30 + 2 * k, 0), 1)
	await _wait(4)
	var after := s._see(spot)
	var off := at.distance_to(Vector2(after.x, after.y))
	_say(s._zoom > 2.0 and off < 2.0, "pinch: %.2f times closer, what was under the fingers moved %.1f pt" % [s._zoom, off])
	_finger(at, false, 0)
	_finger(at, false, 1)
	await _wait(10)
	_say(not Ov.is_open() and not s._pinched, "a pinch opens nothing")
	await _tap(Vector2(195, 380))
	_say(not Ov.is_open(), "close to, a tap opens nothing")
	await _tap(Vector2(195, 380))
	await _wait(90)
	_say(absf(s._zoom - 1.0) < 0.01 and s._arrows[0].visible, "twice: back again (%.2f)" % s._zoom)
	# a small figure says its name (run with the key sky_small)
	if s._edges.has("plesio"):
		await _fresh(2)
		var pl := s._see(MinesSky.SMALL.plesio[1])
		await _tap(Vector2(pl.x, pl.y))
		await _wait(40)
		_say(s._tag.text == "The Plesiosaur" and s._tag.modulate.a > 0.9 and not Ov.is_open(), "the plesiosaur tapped at %.0f, %.0f: %s" % [pl.x, pl.y, s._tag.text])
		await _wait(200)
		_say(s._tag.modulate.a < 0.01, "and the name is gone again")
	# the whirl: swipe after swipe the same way breaks it, and it gives itself back
	Save.d.erase("star_down")
	await _fresh(3)
	var swipes := 0
	while not s._whirl.busy() and swipes < 20:
		swipes += 1
		await _swipe(340.0, -1.0, 1500.0)
		await _wait(12)
	_say(s._whirl.busy() and swipes >= 10 and absf(s._whirl.turned) >= TAU * 6.0, "whirled: it broke at swipe %d" % swipes)
	_finger(Vector2(200, 300), true)
	_finger(Vector2(200, 300), false)
	await _wait(330)
	var em := s._whirl.ember()
	_say(not s._whirl.busy() and em != Vector2.INF and Awards.n("star_shaker") == 1 and not Ov.is_open(), "a star lies under mine %d, the award is given" % int(Save.d.get("star_down", -1)))
	var ep := s._see(em, s._whirl.slip)
	_say(absf(s.yaw - s._want.x) < 0.01 and absf(fposmod(s._whirl.slip + PI, TAU) - PI) < 0.01, "the land is back under the sky")
	await _tap(Vector2(ep.x, ep.y))
	await _wait(30)
	_say(s._tag.text == "A fallen star" and s._tag.modulate.a > 0.9 and not Ov.is_open(), "the star tapped at %.0f, %.0f: %s" % [ep.x, ep.y, s._tag.text])
	# the hardest swipes, hardly a pause between them
	await _fresh(3)
	swipes = 0
	while not s._whirl.busy() and swipes < 20:
		swipes += 1
		await _swipe(380.0, -1.0, 3600.0)
		await _wait(5)
	_say(s._whirl.busy() and swipes >= 10, "the hardest: it broke at swipe %d" % swipes)
	# wherever it falls, no plate is over it, however one looks
	for a in 5:
		await _fresh(4)
		Save.d["star_down"] = a
		var bad := 1e9
		for dx in range(-30, 31, 6):
			for dy in [MinesSky.LOW, 12.0, 26.0, 41.0]:
				var e := s._whirl.ember()
				s.yaw = deg_to_rad(e.x + dx)
				s.pit = deg_to_rad(dy)
				s._want = Vector2(s.yaw, s.pit)
				s._place_plates()
				var q := s._see(e, s._whirl.slip)
				if q.x < 0.0 or q.x > s.size.x or q.y > s.size.y - s._foot: continue
				for b: int in s._plates:
					if not s._holds[b].visible: continue
					var pr := Rect2(s._holds[b].position, s._plates[b].size)
					bad = minf(bad, Vector2(q.x, q.y).distance_to(Vector2(q.x, q.y).clamp(pr.position, pr.end)))
		_say(bad > 24.0, "the star under mine %d: no plate nearer than %.0f pt" % [a, bad])
	Save.d.erase("star_down")
	# there and back again: never breaks
	await _fresh(3)
	for k in 16:
		await _swipe(340.0 if k % 2 == 0 else 60.0, -1.0 if k % 2 == 0 else 1.0, 1500.0)
		await _wait(12)
	_say(not s._whirl.busy() and s._whirl.at < 0.0, "to and fro it does not break")
	# unhurried swipes: neither
	await _fresh(3)
	for k in 14:
		await _swipe(300.0, -1.0, 700.0)
		await _wait(45)
	_say(s._whirl.at < 0.0 and not s._whirl.busy(), "looked round without haste it does not break (%.0f deg)" % rad_to_deg(s.yaw))
	# a touch on the flying sky stops it and opens nothing
	await _fresh(3)
	await _swipe(340.0, -1.0, 1500.0)
	await _wait(6)
	await _tap(Vector2(195, 300))
	var y1 := s.yaw
	await _wait(30)
	_say(absf(s.yaw - y1) < 0.05 and not Ov.is_open(), "a touch stops the flying sky (%.1f deg on), no card" % rad_to_deg(s.yaw - y1))
	# one mine reached: the switch down on the bar
	await _fresh(0)
	_say(absf(s._switch.position.y - (s.size.y - s._nav - 8.0 - MinesSky.SWITCH.y)) < 0.5 and s._arrows.is_empty(), "one mine: the switch stands on the tabs' bar")
	var n0: int = s._shown(0)
	_say(true, "the snake's lines: now %d of %d" % [n0, s._edges[0].size()])
	get_tree().quit()

## a frame, in real time too (a flick is measured by the clock)
func _tick() -> void:
	OS.delay_msec(15)
	await get_tree().process_frame

func _swipe(from: float, side: float, v: float) -> void:
	var x := from
	_finger(Vector2(x, 300), true)
	for f in 7:
		x += side * v / 60.0
		await _tick()
		_move(Vector2(x, 300))
	_finger(Vector2(x, 300), false)
