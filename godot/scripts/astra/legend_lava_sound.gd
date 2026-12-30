# All voices belong to the card. Samples come from the loading-screen bank.
# The continuous sound is tucked under the percussive ones except in a breach.
extends RefCounted

var _players: Array[AudioStreamPlayer] = []
var _fire: AudioStreamPlayer
var _samples: Dictionary[String,AudioStream] = {}
var _rng := RandomNumberGenerator.new()
var _next := 0
var _hiss_at := -5.0
var _creak_at := -5.0
var _muted := true


func prepare(parent: Node, number: int) -> void:
	_rng.seed = number ^ 83741
	for key: String in ["impact","surge","strain","scale"]:
		_samples[key] = Keep.res("res://assets/astra/lava_%s.ogg"%key)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		parent.add_child(voice)
		_players.append(voice)
	_fire = AudioStreamPlayer.new()
	parent.add_child(_fire)
	_fire.stream = Sfx._sample(Sfx.SAMPLES.br_pour.f[0])


func listen(audible: bool) -> void:
	_muted = not audible or Save.d.get("mute", false)
	if _muted:
		for voice in _players:
			if voice.playing:
				voice.stop()
		if is_instance_valid(_fire) and _fire.playing:
			_fire.stop()


func bed(heat: float, pressure: float, pour: float) -> void:
	if _muted:
		return
	if not _fire.playing:
		_fire.play(_rng.randf_range(0.0, 1.7))
	_fire.pitch_scale = 0.54 + 0.19 * pressure + 0.18 * pour
	var db := -30.5 + 7.0 * heat + 6.0 * pressure + 4.0 * pour
	_fire.volume_db = maxf(-60.0, db - 21.0 * (1.0 - smoothstep(0.0, 0.42, heat)))


# Offset and speed change independently. Do not retrigger a long hiss for
# each tiny member of a shower.
func strike(key: String, db: float, pitch: float, take := -1, start := 0.0) -> void:
	if _muted:
		return
	var v := _players[_next]
	_next = (_next + 1) % _players.size()
	if _samples.has(key):
		v.stream = _samples[key]
	else:
		var files: Array = Sfx.SAMPLES[key].f
		var k := _rng.randi_range(0, files.size() - 1) if take < 0 else take
		v.stream = Sfx._sample(files[k])
	v.volume_db = db
	v.pitch_scale = pitch if key == "surge" else pitch * _rng.randf_range(0.94,1.06)
	v.play(start)


func forming(now: float, r: float) -> void:
	if now - _creak_at > 0.66:
		_creak_at = now
		strike("yaga_sizzle", -16.0 + 0.42 * r, 1.62 - r * 0.062, 0, _rng.randf_range(0.0, 0.39))
		if r > 10.0:
			strike("den_torch", -16.0, 0.77)
			strike("rumble", -17.5, 0.41)


func splash(now: float, r: float) -> void:
	var size := smoothstep(3.0, 13.0, r)
	var speed := lerpf(1.67,0.72,size)
	var start := _rng.randf_range(0.01,0.16)*(1.0-size)
	strike("impact", -23.0 + 10.0 * size,speed,0,start)
	if size > 0.36:
		strike("heart_dub", -25.0 + 9.0 * size, 1.08 - 0.52 * size)
	if now - _hiss_at > 0.62 or size > 0.64:
		_hiss_at = now
		strike("steam_hiss", -24.0 + 10.0 * size, 1.53 - 0.79 * size, 0, _rng.randf_range(0.0,0.11))
	if size > 0.81:
		strike("knock", -21.0, 0.66)


# t is time relative to the first contact with the divider. The pour and
# the first fracture can have different lengths each time.
func eruption(t: float, dt: float, duration: float, force: float) -> void:
	var prev := t - dt
	if prev < -1.50 and t >= -1.50:
		# The two crests in this recording are the fracture and the impact.
		# Keep them in sync even for a shorter, lighter pour.
		strike("surge", -13.1 + 6.1 * (force - 1.0), 1.0, 0, 1.54+t)
	if prev < -1.31 and t >= -1.31:
		strike("frost_snap", -15.0, 0.47)
	if prev < -0.54 and t >= -0.54:
		strike("geo_burst", -7.0, 0.68 / force, 0)
		strike("sh_flame", -13.5, 0.78 * force)
	if prev < 0.0 and t >= 0.0:
		strike("heart_lub", -10.0, 0.51)
		strike("steam_hiss", -10.0, 0.68)
		strike("br_hammer", -21.5, 0.58 / force, 0)
	if prev < 0.67 and t >= 0.67:
		strike("strain", -15.5, 0.84 * force)
	if prev < duration and t >= duration:
		strike("yaga_sizzle", -12.0, 0.69)
		strike("den_torch", -17.0, 0.87)
	var cooled := t - duration
	if cooled >= 1.60 and cooled - dt < 1.60:
		strike("frost_snap", -13.0, 0.71)
	if cooled >= 1.94 and cooled - dt < 1.94:
		strike("scale", -15.5, 0.71)
		strike("rockfall", -12.0, 0.91)
	if cooled >= 2.96 and cooled - dt < 2.96:
		strike("scale", -18.0, 1.18, 0, 0.23)
		strike("br_clang", -22.0, 1.06)
