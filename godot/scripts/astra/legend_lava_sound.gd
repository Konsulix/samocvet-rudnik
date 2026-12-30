# All voices belong to the card. Samples come from the loading-screen bank.
# The continuous sound is tucked under the percussive ones except in a breach.
extends RefCounted

var _players: Array[AudioStreamPlayer] = []
var _fire: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _next := 0
var _hiss_at := -5.0
var _creak_at := -5.0
var _muted := true


func prepare(parent: Node, number: int) -> void:
	_rng.seed = number ^ 83741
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
		if _fire.playing:
			_fire.stop()


func bed(heat: float, pressure: float, pour: float) -> void:
	if _muted:
		return
	if not _fire.playing:
		_fire.play(_rng.randf_range(0.0, 1.7))
	_fire.pitch_scale = 0.54 + 0.19 * pressure + 0.18 * pour
	var db := -36.0 + 10.0 * heat + 8.0 * pressure + 9.0 * pour
	_fire.volume_db = maxf(-60.0, db - 21.0 * (1.0 - smoothstep(0.0, 0.42, heat)))


# Offset and speed change independently. Do not retrigger a long hiss for
# each tiny member of a shower.
func strike(key: String, db: float, pitch: float, take := -1, start := 0.0) -> void:
	if _muted:
		return
	var files: Array = Sfx.SAMPLES[key].f
	var k := _rng.randi_range(0, files.size() - 1) if take < 0 else take
	var v := _players[_next]
	_next = (_next + 1) % _players.size()
	v.stream = Sfx._sample(files[k])
	v.volume_db = db
	v.pitch_scale = pitch * _rng.randf_range(0.94, 1.06)
	v.play(start)


func forming(now: float, r: float) -> void:
	if now - _creak_at > 0.66:
		_creak_at = now
		strike("yaga_sizzle", -16.0 + 0.42 * r, 1.62 - r * 0.062, 0, _rng.randf_range(0.0, 0.39))
		if r > 10.0:
			strike("gas", -19.0, 0.61)


func splash(now: float, r: float) -> void:
	var size := smoothstep(3.0, 13.0, r)
	if r > 6.0:
		strike("heart_lub" if r > 9.2 else "heart_dub", -18.0 + 6.0 * size, 1.1 - 0.54 * size)
	else:
		strike("amber_drip", -22.0, _rng.randf_range(1.47, 2.04))
	if now - _hiss_at > 0.57 or size > 0.64:
		_hiss_at = now
		strike("steam_hiss", -22.0 + 11.5 * size, 1.53 - 0.84 * size, 0, _rng.randf_range(0.0, 0.085))
	if size > 0.81:
		strike("br_clang", -24.0, 0.69)


# t is time relative to the first contact with the divider. The pour and
# the first fracture can have different lengths each time.
func eruption(t: float, dt: float, duration: float, force: float) -> void:
	var prev := t - dt
	if prev < -1.32 and t >= -1.32:
		strike("rumble", -9.0, 0.34)
		strike("frost_snap", -13.0, 0.46)
	if prev < -0.54 and t >= -0.54:
		strike("geo_burst", -4.0, 0.63 / force, 0)
		strike("sh_flame", -9.5, 0.71 * force)
	if prev < 0.0 and t >= 0.0:
		strike("heart_lub", -7.0, 0.45)
		strike("steam_hiss", -9.0, 0.64)
		strike("br_clang", -17.5, 0.58 / force)
	if prev < 1.12 and t >= 1.12:
		strike("gas", -15.0, 0.57)
		strike("ap_phase", -29.0, 0.78, 1, 0.17)
	if prev < duration and t >= duration:
		strike("yaga_sizzle", -12.0, 0.69)
		strike("den_torch", -16.0, 0.81)
	var cooled := t - duration
	if cooled >= 1.60 and cooled - dt < 1.60:
		strike("frost_snap", -9.0, 0.67)
	if cooled >= 2.27 and cooled - dt < 2.27:
		strike("rockfall", -7.0, 0.79)
		strike("crust", -17.0, 0.87)
	if cooled >= 3.08 and cooled - dt < 3.08:
		strike("rockfall", -11.0, 1.13)
		strike("br_clang", -19.0, 1.38)
