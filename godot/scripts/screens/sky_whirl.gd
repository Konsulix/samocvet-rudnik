class_name SkyWhirl
extends Node
## The secret of the Mines sky (25.12, the user's idea; docs/backlog.md): flick after flick the same way and the sky gathers
## speed - its stars drawn out into arcs as on a long exposure, the land falling behind it, the wind rising. After three
## whole turns on end it catches and stops dead: a blow, a shower of stars, and the brightest of them comes down behind a
## settlement and lies there glowing. The first time - the secret award Star Shaker. What the fallen star is good for is
## not decided yet: tapped, it only says its name.
## One flick is as it always was: a throw joins the run only when the sky is still flying the same way (CARRY).

const TURNS := 3.0
const TOP := 15.0              # radians a second, the most it can be whirled up to
const CARRY := 2.0             # still flying so fast, a touch does not stop it at once
const NEED := 6.0              # and so fast it must go to break
const FOLLOW := 1.75           # after the blow: the great star is let go; how long it falls
const FLY := 1.55
const LIE := Vector2(-16.5, -14.2)   # where it lies: from its mine across (on the side away from the houses), and down

var s: MinesSky
var speed := 0.0               # radians a second, evened
var turned := 0.0              # how far round without a rest, one way
var slip := 0.0                # how far the land has fallen behind the sky
var trail := 0.0
var at := -1.0                 # seconds since the blow
var falls: Array = []          # the shower: when (after the blow), lon, lat, lean, size
var _was := 0.0
var _rest := 0.0
var _tick := 0
var _brake := {}
var _mine := 0
var _landed := false
var _told := false
var _wind: AudioStreamPlayer
var _auto := -1.0              # (a snapshot key, sky_whirl: throws it by itself)
var _tap := -9.0

func _init(sky: MinesSky) -> void:
	s = sky

func _ready() -> void:
	_was = s.yaw
	if "sky_whirl" in OS.get_cmdline_user_args(): _auto = 1.6
	_wind = AudioStreamPlayer.new()
	var w := (load("res://assets/audio/amb/ice/wind.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	w.loop = true
	_wind.stream = w
	_wind.volume_db = -80.0
	add_child(_wind)

## 0 .. 1: how near it is to breaking
func strain() -> float:
	return clampf(absf(turned) / (TAU * TURNS), 0.0, 1.0)

## the sky is not the finger's now: it is being stopped, or the star is on its way
func busy() -> bool:
	return not _brake.is_empty() or (at >= 0.0 and at < FOLLOW + FLY + 0.35)

## what of the figures is seen: flying past too fast to be read, they fade
func calm() -> float:
	return 1.0 - 0.85 * smoothstep(6.5, 11.0, absf(speed))

func flash() -> float:
	if at < 0.0: return 0.0
	var land := at - FOLLOW - FLY
	return exp(-at * 5.0) + (0.45 * exp(-land * 3.0) if land > 0.0 else 0.0)

## a new throw on top of what is left of the last
func join(left: float, flick: Vector2) -> Vector2:
	if left * flick.x <= 0.0 or s._zoom > 1.3: return flick
	return Vector2(clampf(left * 0.96 + flick.x, -TOP, TOP), flick.y)

func drag() -> float:
	return lerpf(1.0, 0.36, minf(1.0, strain() * 1.4))

## every frame, the sky already turned
func step(dt: float) -> void:
	if _auto > 0.0 and s._t > _auto and not busy() and at < 0.0:
		_auto += 0.42
		s._look = []
		s._spin = join(s._spin.x, Vector2(MinesSky.FLICK, 0.0))
	if at >= 0.0:
		at += dt
		_after(dt)
	if not _brake.is_empty(): _stop(dt)
	var d := s.yaw - _was
	_was = s.yaw
	speed = lerpf(speed, d / maxf(dt, 0.001), 1.0 - exp(-dt * 14.0))
	var v := absf(speed)
	# (the arrows' own turns do not count)
	if s._look or s._zoom > 1.3 or s._sel >= 0 or busy(): turned = turned if busy() else 0.0
	else:
		if d * turned < 0.0 and v > 0.5: turned = 0.0
		turned += d
		_rest = _rest + dt if v < 1.5 else 0.0
		if _rest > 0.35: turned *= exp(-dt * 5.0)
	var k := strain()
	# the land lets go of the sky as it gathers speed, and comes back under it as it slows
	if _brake.is_empty():
		slip += d * 0.85 * smoothstep(0.30, 0.85, k) * smoothstep(3.0, 7.0, v)
		if v < 2.5:
			var home := roundf(slip / TAU) * TAU
			slip = lerpf(slip, home, 1.0 - exp(-dt * 2.6))
			if absf(slip - home) < 0.0005: slip = home
	trail = clampf(speed * lerpf(0.012, 0.036, k), -0.5, 0.5) * smoothstep(2.5, 7.0, v)
	# it strains: a notch under the finger at every quarter, a crack now and then
	var n := int(absf(turned) / (TAU / 4.0))
	if n > _tick and k > 0.2 and _brake.is_empty():
		Sfx.buzz(6 + int(16.0 * k))
		if n in [5, 8, 10]: Sfx.play("sky_creak", n - 5)
	_tick = n
	var loud := smoothstep(3.0, 13.0, v) * (0.35 + 0.65 * k)
	if loud > 0.01 and not Save.d.get("mute", false):
		if not _wind.playing: _wind.play(randf() * 4.0)
		_wind.volume_db = linear_to_db(loud) + 2.0
		_wind.pitch_scale = 0.8 + 0.9 * loud
	elif _wind.playing: _wind.stop()
	if k >= 1.0 and v > NEED and not busy(): _break()

# ---------------------------------------------------------------- the blow

## it catches: from here to the stop in one breath, the next mine that way in the middle
func _break() -> void:
	var way := signf(speed)
	var v := absf(speed)
	var least := 2.5
	var far := INF
	for a: int in s._plates:
		var l := fposmod((deg_to_rad(MinesSky.place(a).x) - s.yaw) * way - least, TAU) + least
		if l < far:
			far = l
			_mine = a
	_brake = {from = s.yaw, to = s.yaw + way * far, t = 0.0, long = 1.35 * far / v, pit = s.pit, slip = slip, way = way}
	s._spin = Vector2.ZERO
	s._down = false
	s._path.clear()
	at = -1.0
	_landed = false
	_told = false

func _stop(dt: float) -> void:
	_brake.t += dt
	var u := minf(1.0, float(_brake.t) / float(_brake.long))
	s.yaw = lerpf(_brake.from, _brake.to, 1.0 - pow(1.0 - u, 1.35))
	s.pit = lerpf(_brake.pit, _row(), smoothstep(0.0, 1.0, u))
	slip = lerpf(_brake.slip, roundf(float(_brake.slip) / TAU) * TAU, u * u)
	s._want = Vector2(s.yaw, s.pit)
	if u < 1.0: return
	_blow(float(_brake.way), float(_brake.to))
	_brake = {}

func _row() -> float:
	return deg_to_rad(clampf(MinesSky.place(_mine).y + MinesSky.AIM, MinesSky.LOW, MinesSky.HIGH))

func _blow(way: float, yaw: float) -> void:
	at = 0.0
	turned = 0.0
	slip = roundf(slip / TAU) * TAU
	set_meta("way", way)
	set_meta("yaw", yaw)
	Sfx.play("sky_slam")
	Sfx.buzz(70)
	falls.clear()
	var c := rad_to_deg(yaw)
	for i in 84:
		var off := randf_range(-36.0, 36.0)
		falls.append([0.05 + 4.2 * pow(randf(), 2.3), c + off, randf_range(16.0, 64.0), off / 36.0 * 0.75 + randf_range(-0.12, 0.12), 0.7 + 1.3 * pow(randf(), 2.0)])
	# (counted now: whoever leaves before it is down has shaken it loose all the same)
	Save.d["star_down"] = _mine
	Awards.once("star_shaker")
	Save.persist()

func _after(dt: float) -> void:
	# the whole vault rings after the blow, the look then follows the star down
	if at < FOLLOW + FLY + 0.35:
		var ring := exp(-at * 4.6)
		s.yaw = float(get_meta("yaw")) + float(get_meta("way")) * 0.075 * ring * sin(at * 24.0)
		var down := smoothstep(FOLLOW - 0.1, FOLLOW + FLY, at)
		s.pit = lerpf(_row(), deg_to_rad(11.0), down) + 0.030 * ring * sin(at * 31.0)
		var hit := at - FOLLOW - FLY
		if hit > 0.0: s.pit += 0.014 * exp(-hit * 7.0) * sin(hit * 34.0)
		s._want = Vector2(s.yaw, s.pit)
	if at < 3.0 and randf() < dt * 3.0: Sfx.play("sky_chime")
	if not _landed and at > FOLLOW + FLY:
		_landed = true
		Sfx.play("sky_land")
		Sfx.buzz(90)
	if not _told and at > FOLLOW + FLY + 1.3:
		_told = true
		Awards.check()
	if at > 7.0:
		at = -1.0
		falls.clear()

# ---------------------------------------------------------------- the star

## where it lies, or INF
func ember() -> Vector2:
	var a := int(Save.d.get("star_down", -1))
	if a < 0 or not s._plates.has(a) or not _brake.is_empty() or (at >= 0.0 and at < FOLLOW + FLY): return Vector2.INF
	return _lies(a)

func _lies(a: int) -> Vector2:
	# (the houses stand to one side of the middle: MinesSky._draw_hamlet)
	return Vector2(MinesSky.place(a).x - signf(sin(a * 2.4 + 1.0)) * absf(LIE.x), LIE.y)

func tapped(p: Vector2) -> bool:
	var e := ember()
	if e == Vector2.INF: return false
	var q := s._see(e, slip)
	if q.z < 0.3 or Vector2(q.x, q.y).distance_to(p) > 34.0: return false
	_tap = s._t
	Sfx.play("sky_chime")
	Sfx.buzz(10)
	return true

func draw(on: Control, star: Texture2D, soft: Texture2D) -> void:
	for f: Array in falls: s._draw_fall((at - float(f[0])) / 0.85, f)
	_draw_ember(on, star, soft)
	var u := (at - FOLLOW) / FLY
	if at < 0.0 or u <= 0.0 or u > 1.5: return
	# the great one: slow to come loose, then faster and faster, over the peaks and down
	var to := _lies(_mine)
	var side := signf(MinesSky.place(_mine).x - to.x)
	var from := Vector2(to.x + side * 21.0, 57.0)
	var go := func(v: float) -> Vector2:
		var p := s._see(Vector2(lerpf(from.x, to.x, v), lerpf(from.y, to.y, pow(v, 1.12))), slip)
		return Vector2(p.x, p.y)
	var head := pow(minf(u, 1.0), 1.7)
	var live := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(1.0, 1.5, u))
	var pts := PackedVector2Array()
	var hot := PackedColorArray()
	var warm := PackedColorArray()
	var dust := PackedColorArray()
	const M := 34
	for i in M + 1:
		var v := head * i / M
		pts.append(go.call(v))
		var near := clampf(1.0 - (head - v) / 0.34, 0.0, 1.0)
		var gone := 1.0 - smoothstep(0.98, 1.12, u)
		hot.append(Color(1.0, 0.97, 0.88, near * near * live * gone))
		warm.append(Color(1.0, 0.80, 0.46, 0.34 * near * live * gone))
		dust.append(Color(0.80, 0.84, 1.0, 0.13 * live * smoothstep(0.0, 0.3, v)))
	if pts[0].distance_to(pts[M]) > 3.0:
		on.draw_polyline_colors(pts, dust, 3.0, true)
		on.draw_polyline_colors(pts, warm, 9.0, true)
		on.draw_polyline_colors(pts, warm, 5.0, true)
		on.draw_polyline_colors(pts, hot, 2.2, true)
	if u < 1.0:
		var h := pts[M]
		var r := (26.0 + 22.0 * head) * smoothstep(0.0, 0.15, u) * (1.0 + 0.10 * sin(at * 47.0))
		on.draw_texture_rect(soft, Rect2(h - Vector2(r, r) * 1.5, Vector2(r, r) * 3.0), false, Color(1.0, 0.76, 0.42, 0.34))
		for k in 2: on.draw_texture_rect(star, Rect2(h - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.96, 0.86))
		# sparks it sheds
		for i in 14:
			var v := head - 0.02 - 0.26 * fposmod(i * 0.618 + at * 1.3, 1.0)
			if v <= 0.0: continue
			var p: Vector2 = go.call(v) + Vector2(sin(i * 12.9), cos(i * 7.3)) * 34.0 * (head - v)
			on.draw_circle(p, 1.2, Color(1.0, 0.86, 0.56, 0.8 * (1.0 - (head - v) / 0.28)), true, -1.0, true)

func _draw_ember(on: Control, star: Texture2D, soft: Texture2D) -> void:
	var e := ember()
	if e == Vector2.INF: return
	var q := s._see(e, slip)
	if q.z < 0.3 or q.x < -120.0 or q.x > s.size.x + 120.0: return
	var p := Vector2(q.x, q.y)
	var z := s._zoom
	var dim := s._in * (1.0 - 0.7 * s._lift)
	# the light of its fall over the whole slope
	var hit := at - FOLLOW - FLY if at >= 0.0 else 99.0
	if hit < 3.0:
		var w := (250.0 - 90.0 * exp(-hit * 6.0)) * z
		on.draw_texture_rect(soft, Rect2(p - Vector2(w, w * 0.40), Vector2(w, w * 0.40) * 2.0), false, Color(1.0, 0.74, 0.42, 0.62 * exp(-hit * 1.9)))
	var up := 1.4 * exp(-(s._t - _tap) * 1.8) + 1.6 * exp(-hit * 1.2)
	var beat := 0.80 + 0.14 * sin(s._t * 1.3) + 0.06 * sin(s._t * 4.1) + up
	var g := 27.0 * z * (0.9 + 0.25 * beat)
	on.draw_texture_rect(soft, Rect2(p - Vector2(g, g * 0.62), Vector2(g, g * 0.62) * 2.0), false, Color(1.0, 0.72, 0.36, minf(0.8, 0.40 * beat) * dim))
	# a thin light standing over it
	var tall := (54.0 + 44.0 * up) * z
	on.draw_texture_rect(soft, Rect2(p - Vector2(2.2 * z, tall), Vector2(4.4 * z, tall * 1.12)), false, Color(1.0, 0.90, 0.68, minf(0.7, 0.34 * beat) * dim))
	var r := 21.0 * z * (0.8 + 0.3 * beat)
	for k in 2: on.draw_texture_rect(star, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.95, 0.84, dim))
	for i in 5:
		var u := fposmod(s._t * 0.16 + i * 0.2, 1.0)
		var c := p + Vector2(7.0 * sin(i * 4.7 + s._t * 0.7) * (0.3 + u), -4.0 - 42.0 * u) * z
		on.draw_circle(c, 0.9 * z, Color(1.0, 0.84, 0.54, 0.8 * sin(u * PI) * dim), true, -1.0, true)
