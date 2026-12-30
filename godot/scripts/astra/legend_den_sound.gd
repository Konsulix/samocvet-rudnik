# The loops and the long tails belong to this card, including a roar
# already in progress. Never leave a delayed sound on a SceneTree timer.
extends RefCounted

var _pool: Array[AudioStreamPlayer] = []
var _cave: AudioStreamPlayer
var _fire: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _next := 0
var _last := {}
var _muted := true
var _roar: AudioStreamPlayer
var _rumble: AudioStreamPlayer


func prepare(parent: Node, number: int) -> void:
	_rng.seed = number ^ 73087
	for i in 12:
		var voice := AudioStreamPlayer.new()
		parent.add_child(voice)
		_pool.append(voice)
	_fire = _pool.pop_back()
	_cave = _pool.pop_back()
	_cave.stream = Keep.res("res://assets/audio/amb/cave.ogg")
	_fire.stream = Keep.res("res://assets/audio/amb/fire/burn.ogg")


func stop() -> void:
	_muted = true
	for player in _pool:
		if is_instance_valid(player) and player.playing:
			player.stop()
	for player in [_cave,_fire]:
		if is_instance_valid(player) and player.playing:
			player.stop()


func listen(shown: bool, flame: float, hush: float, time: float) -> void:
	if not shown or Save.d.get("mute",false):
		if not _muted:
			stop()
		return
	_muted = false
	var fade := 22.0*(1.0-smoothstep(0.0,0.64,time))
	_cave.volume_db = -12.0-hush*6.0-fade
	_fire.volume_db = -34.0+flame*11.0-hush*4.0-fade
	if not _cave.playing:
		_cave.play(_rng.randf_range(0.0,7.0))
	if not _fire.playing:
		_fire.play(_rng.randf_range(0.0,1.7))


func play(key: String, db: float, pitch: float, take := -1, start := 0.0) -> void:
	if _muted or Save.d.get("mute",false):
		return
	var files: Array = Sfx.SAMPLES[key].f
	var k := take
	if k<0:
		k = _rng.randi_range(0,files.size()-1)
		if files.size()>1 and k==_last.get(key,-1):
			k = (k+1)%files.size()
	if key=="bear_growl" and _roar and _roar.playing:
		return
	if key=="bear_lurk" and _rumble and _rumble.playing:
		return
	_last[key] = k
	for i in _pool.size():
		var v := _pool[_next]
		_next = (_next+1)%_pool.size()
		if v.playing:
			continue
		if v==_rumble:
			_rumble = null
		if v==_roar:
			_roar = null
		if key=="bear_growl":
			_roar = v
			if _rumble and _rumble.playing:
				_rumble.volume_db = -30.0
		if key=="bear_lurk":
			_rumble = v
		v.stream = Sfx._sample(files[k])
		v.volume_db = db
		v.pitch_scale = pitch*_rng.randf_range(0.955,1.049)
		v.play(start)
		break


func step(nearby: float) -> void:
	play("den_step",-21.0+nearby*6.0,0.46+0.086*nearby,0)
	play("rockfall",-24.0+5.0*nearby,0.47+nearby*0.13)


func hit() -> void:
	play("bear_claw",-6.5,0.74,0)
	play("den_scrape",-10.0,1.28,0)
	play("br_clang",-17.0,0.747,0,1.666)
	play("heart_lub",-9.5,0.51)
