# Card-local voices, all from the game's splash bank. The glass and
# the flying rock have different registers but share the same bell.
extends RefCounted

var _voices: Array[AudioStreamPlayer] = []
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
	for i in 12:
		var player := AudioStreamPlayer.new()
		parent.add_child(player)
		_voices.append(player)


func stop() -> void:
	_muted = true
	for player in _voices:
		if is_instance_valid(player) and player.playing:
			player.stop()


func listen(shown: bool) -> void:
	if not shown or Save.d.get("mute",false):
		if not _muted:
			stop()
	else:
		_muted = false


func _play(key: String, db: float, speed: float, offset := .0) -> void:
	if _muted or Save.d.get("mute",false):
		return
	for i in _voices.size():
		var v := _voices[_index]
		_index = (_index+1)%_voices.size()
		if not v.playing:
			v.stream = _bank[key]
			v.volume_db = db
			v.pitch_scale = speed
			v.play(offset)
			return


func pin(p: Vector2, fallen: bool) -> void:
	var scale := [.79,.89,1.057,1.185,1.333,1.58,1.778,2.117]
	var which := posmod(roundi(p.x*.018+p.y*.037),scale.size())
	if which==_note:
		which = (_note+2)%scale.size()
	_note = which
	_play("sky_chime",-13.6 if fallen else -17.,scale[which])
	_play("geo_ring",-23.,1.61 if fallen else 1.18)


func turn(speed: float, now: float) -> void:
	if not _whirl and speed>.57 and now-_spin_at>2.8:
		_spin_at = now
		_whirl = true
		_play("sky_star",-24.,1.74,.51)
		_play("sky_chime",-25.,.63)
	if speed<.13:
		_whirl = false


func streak(speed: float) -> void:
	_play("den_torch",-24.,speed,.23)


func runner(flash: bool) -> void:
	if flash:
		_play("sky_chime",-18.,1.87)
		_play("geo_ring",-25.,1.44)
	else:
		_play("br_clang",-24.,1.73)


func ignite() -> void:
	_play("sky_chime",-15.,.557)
	_play("yaga_sizzle",-18.,.53)


func launch() -> void:
	_play("frost_snap",-10.,.79,.035)
	_play("den_torch",-9.,1.51)
	_play("sky_star",-5.8,1.11,.019)


func shear() -> void:
	_play("rumble",-14.,1.17)
	_play("yaga_sizzle",-11.,1.16)


func strike() -> void:
	_play("sky_slam",-9.5,1.19)
	_play("heart_dub",-10.5,.71)
	_play("sky_land",-12.3,1.29,.037)
	_play("geo_ring",-13.,.84)


func echo() -> void:
	_play("sky_chime",-13.,1.46)
