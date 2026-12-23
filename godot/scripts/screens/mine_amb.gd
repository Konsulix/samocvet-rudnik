class_name MineAmb
extends Node
## The home screen's quiet soundscape: the cave breathing under everything, crickets on the surface, the cage winch
## when the headframe runs, the cart rolling in the chosen gallery and picks knocking in the open ones. All of it goes
## through Sfx's muffled "Amb" bus.
## The drawn mine (MineView) calls shot() at the moments its
## animation shows (a pick striking, the cage setting off, a cart rolling out), so sound and picture agree.
## Only the screen that is shown sounds: the loops pause while their screen is hidden.

const AMB := "res://assets/audio/amb/"
## level of each layer on the bus (dB)
const DB := {cave = -6.0, crickets = -16.0, winch = -12.0, cart = -9.0, pick = -4.0}

var scene: Node2D          # the drawn mine (MineView), which calls shot()
var _cave: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _hums := {}         # name -> [player, wanted dB]: loops of a place (a waterfall, a furnace) its screen keeps at a level

func _init(s: Node2D) -> void:
	scene = s

func _ready() -> void:
	Sfx.amb_bus()
	# the beds under everything: the drawn mine screens name their own (no crickets by the cold sea)
	var beds: Array = scene.amb_beds()
	if "cave" in beds:
		_cave = _loop("cave")
	if "crickets" in beds:
		_crickets = _loop("crickets")
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = Sfx.AMB_BUS
		add_child(p)
		_pool.append(p)

func _loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = Sfx.AMB_BUS
	var st: AudioStream = _stream(n)
	st.set("loop", true)
	p.stream = st
	p.volume_db = -50.0
	add_child(p)
	# a random place in the loop, faded in, so coming home never starts on the same drip
	p.play(randf() * st.get_length() * 0.8)
	create_tween().tween_property(p, "volume_db", float(DB[n]), 2.5)
	return p

func _stream(n: String) -> AudioStream:
	if not _streams.has(n):
		_streams[n] = load(AMB + n + ".ogg")
	return _streams[n]

## one sound now: a layer of this file (winch_N, cart_N), a mine's own file ("copper/crow_1": its level is in the
## file, db is all), or a board sample ("pick", or an Sfx sample name); db on top of the layer's own level
func shot(n: String, db := 0.0, pitch := 1.0) -> void:
	if not scene.is_visible_in_tree():
		return
	if "/" in n:
		_shot(_stream(n), db, pitch)
	elif n == "pick":
		_shot(Sfx.pick_stream(), DB.pick + db, pitch)
	elif n.begins_with("winch") or n.begins_with("cart"):
		_shot(_stream(n), float(DB[n.get_slice("_", 0)]) + db, pitch)
	else:
		var sm: Dictionary = Sfx.SAMPLES[n]
		var takes: Array = sm.f
		_shot(Sfx._sample(takes[randi() % takes.size()]), float(sm.db) + db, pitch * float(sm.get("pitch", 1.0)))

## like shot() for a mine's own file, but past the bus's low-pass and reverb (as far down as the bus, though): a sound
## that is nearly all highs - St. Elmo's thin buzz - would be filtered away to nothing
func shot_clear(n: String, db := 0.0, pitch := 1.0) -> void:
	if not scene.is_visible_in_tree() or Save.d.get("mute", false):
		return
	_shot(_stream(n), db + Sfx.AMB_DB, pitch, "Master")

func _shot(st: AudioStream, db: float, pitch := 1.0, bus := Sfx.AMB_BUS) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.bus = bus
	p.stream = st
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()

## a place's loop (a mine's own file, "copper/falls") held at `db` from now on - the screen calls it every frame with
## the level for how far the place is from the middle of the screen; -80 or below lets it fall silent
## clear: past the bus's low-pass and reverb (at the bus's level) - for a loop that is nearly all highs (cicadas)
func hum(n: String, db: float, clear := false) -> void:
	if clear:
		db = -80.0 if Save.d.get("mute", false) else db + Sfx.AMB_DB
	if not _hums.has(n):
		if db <= -60.0:
			return
		var p := AudioStreamPlayer.new()
		p.bus = "Master" if clear else Sfx.AMB_BUS
		var st: AudioStream = _stream(n)
		st.set("loop", true)
		p.stream = st
		p.volume_db = -60.0
		add_child(p)
		p.play(randf() * st.get_length() * 0.8)
		_hums[n] = [p, db]
	_hums[n][1] = db

func _process(dt: float) -> void:
	var on := scene.is_visible_in_tree()
	for lp in [_cave, _crickets]:
		if lp: (lp as AudioStreamPlayer).stream_paused = not on
	for n in _hums:
		var h: Array = _hums[n]
		var p: AudioStreamPlayer = h[0]
		p.stream_paused = not on
		# eased towards the wanted level (scrolling past a place swells and fades it, no jumps)
		p.volume_db = move_toward(p.volume_db, maxf(float(h[1]), -60.0), dt * 24.0)

