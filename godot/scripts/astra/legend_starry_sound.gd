# Card-local voices, all from the game's splash bank. The glass and
# the flying rock have different registers but share the same bell.
extends RefCounted

var _voices: Array[AudioStreamPlayer2D] = []
var _wind: AudioStreamPlayer2D
var _metal: AudioStreamPlayer2D
var _source := 175.
var _pitch := 1.
var _bank: Dictionary = {}
var _muted := true
var _index := 0
var _note := -1
var _whirl := false
var _spin_at := -4.


func setup(parent: Node) -> void:
	for key in ["sky_star","sky_land","sky_slam","sky_chime","geo_ring","den_torch",
		"yaga_sizzle","frost_snap","heart_dub","rumble","br_clang"]:
		_bank[key] = Sfx._sample(Sfx.SAMPLES[key].f[0])
	for i in 16:
		var player := AudioStreamPlayer2D.new()
		player.max_distance = 4000.
		player.attenuation = .01
		player.panning_strength = .87
		parent.add_child(player)
		_voices.append(player)


func stop() -> void:
	_muted = true
	_wind = null
	_metal = null
	for player in _voices:
		if is_instance_valid(player) and player.playing:
			player.stop()


func listen(shown: bool) -> void:
	if not shown or Save.d.get("mute",false):
		if not _muted:
			stop()
	else:
		_muted = false


func _play(key: String, db: float, speed: float, offset := .0, x := 175.) -> AudioStreamPlayer2D:
	if _muted or Save.d.get("mute",false):
		return null
	var voice: AudioStreamPlayer2D
	for i in _voices.size():
		var v := _voices[_index]
		_index = (_index+1)%_voices.size()
		if not v.playing:
			voice = v
			break
		if not voice and v.stream==_bank["sky_chime"]:
			voice = v
	if not voice:
		return null
	if voice==_wind: _wind = null
	if voice==_metal: _metal = null
	voice.position = Vector2(x,240.)
	voice.stream = _bank[key]
	# The central gain of the 2D mixer is half in each channel.
	voice.volume_db = db+5.9
	voice.pitch_scale = speed
	voice.play(offset)
	return voice


func follow(sun: Vector4, runner: Vector3) -> void:
	if sun.w>.001:
		_source = sun.x
		if _wind and _wind.playing:
			_wind.position.x = _source
	if runner.z>.0 and _metal and _metal.playing:
		_metal.position.x = runner.x


func pin(p: Vector2, fallen: bool) -> void:
	var scale := [.79,.89,1.057,1.185,1.333,1.58,1.778,2.117]
	var which := posmod(roundi(p.x*.018+p.y*.037),scale.size())
	if which==_note:
		which = (_note+2)%scale.size()
	_note = which
	_play("sky_chime",-14.7 if fallen else -17.9,scale[which],.0,p.x)
	_play("geo_ring",-24.,1.61 if fallen else 1.18,.0,p.x)


func turn(speed: float, now: float) -> void:
	if not _whirl and speed>.57 and now-_spin_at>2.8:
		_spin_at = now
		_whirl = true
		_play("sky_star",-24.,1.74,.51)
		_play("sky_chime",-25.,.63)
	if speed<.13:
		_whirl = false


func streak(speed: float, x: float) -> void:
	_play("den_torch",-26.4,speed,.23,x)


func runner(flash: bool, x: float) -> void:
	if flash:
		_play("sky_chime",-19.,1.87,.0,x)
		_play("geo_ring",-25.,1.44,.0,x)
	else:
		_metal = _play("br_clang",-25.,1.73,.0,x)


func ignite(x: float, direction: float) -> void:
	_source = x
	_pitch = 1. if direction>.0 else .936
	_play("sky_chime",-16.3,.557*_pitch,.0,x)
	_play("yaga_sizzle",-22.,.53*_pitch,.0,x)


func launch() -> void:
	_play("frost_snap",-10.,.79*_pitch,.035,_source)
	_play("den_torch",-9.,1.51*_pitch,.0,_source)
	_wind = _play("sky_star",-6.4,1.11*_pitch,.019,_source)


func shear() -> void:
	_play("rumble",-15.,1.17*_pitch,.0,_source)
	_play("yaga_sizzle",-13.6,1.16*_pitch,.0,_source)


func strike(x: float) -> void:
	_source = x
	_play("sky_slam",-9.8,1.19*_pitch,.0,x)
	_play("heart_dub",-10.5,.71,.0,x)
	_play("sky_land",-12.3,1.29*_pitch,.037,x)
	_play("geo_ring",-13.,.84,.0,x)


func echo() -> void:
	_play("sky_chime",-15.7,1.46*_pitch,.0,_source)
