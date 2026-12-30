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
var _time := 0.0
var _roared := -4.0
var _warning_at := -1.0
var _gape := 0.0
var _voice := 1.0
var _take := 0

# How loud each field recording is, a value every 0.1 s (of its peak).
const LOUD := [
	[.07,.09,.19,.22,.26,.30,.43,.51,.56,.58,.56,.60,.66,.68,.65,.80,.84,.89,.92,.92,.78,.53,.73,1.,.85,.84,.92,.74,.70,.70,.59,.80,.29,.14],
	[.14,.32,.43,.55,.59,.70,.76,.74,.76,.74,.82,.78,.82,.83,.79,.73,.73,.71,.87,.77,.90,.77,.93,1.,.95,.95,.71,.24,.10],
	[.34,.42,.49,.73,.73,.82,.82,.77,.82,.84,.79,.66,.58,.63,.67,.84,1.,.90,.71,.29,.18,.09]]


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


func throat(gape: float) -> void:
	_gape = gape


# The recording under way, 0 to 1. Full while nothing is heard (muted).
func voice() -> float:
	return _voice


func listen(shown: bool, flame: float, hush: float, time: float) -> void:
	if not shown or Save.d.get("mute",false):
		if not _muted:
			stop()
		return
	_muted = false
	_time = time
	_voice = 1.0
	if _warning_at>=0.0 and _rumble and _rumble.playing:
		# Answer the held hand with the first low note. Let it die with
		# the two eyes even if the player lifts their finger early.
		var gain := minf(smoothstep(.018,.61,hush),1.-smoothstep(1.43,2.16,time-_warning_at))
		if gain<=.002 or (_roar and _roar.playing):
			_rumble.stop()
		else:
			_rumble.volume_db = -16.1+linear_to_db(gain)
	if _roar and _roar.playing:
		# The throat opens with the jaw. Give the first crack of brass
		# some space and let the growl die with the receding mouth.
		var age := time-_roared
		var duck := smoothstep(.907,.997,age)*(1.-smoothstep(1.131,1.42,age))
		var open := smoothstep(.03,.40,_gape) if age<1.15 else smoothstep(.015,.62,_gape)
		_roar.volume_db = -3.1-4.9*duck+linear_to_db(maxf(.001,open))
		var line: Array = LOUD[_take]
		var spot := _roar.get_playback_position()*10.
		var i := clampi(int(spot),0,line.size()-1)
		_voice = lerpf(line[i],line[mini(i+1,line.size()-1)],clampf(spot-i,0.,1.))
		if age>1.5 and _gape<.01:
			_roar.stop()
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
			_take = k
			_roared = _time
			if _rumble and _rumble.playing:
				_rumble.volume_db = -30.0
		if key=="bear_lurk":
			_rumble = v
		v.stream = Sfx._sample(files[k])
		v.volume_db = db
		v.pitch_scale = pitch*_rng.randf_range(0.955,1.049)
		v.play(start)
		break


func lurk(hand := false) -> void:
	if _muted or (_rumble and _rumble.playing):
		return
	_warning_at = _time if hand else -1.0
	if hand:
		play("bear_lurk",-22.0,0.706,0,0.084)
	else:
		play("bear_lurk",-14.5,0.81,0,0.17)


func step(nearby: float) -> void:
	play("den_step",-21.0+nearby*6.0,0.46+0.086*nearby,0)
	play("rockfall",-24.0+5.0*nearby,0.47+nearby*0.13)


func roar(ambush: bool) -> void:
	# Different lead-in lengths in the three field recordings. The harsh
	# part of the call catches the lunge, the rasp follows the swipe.
	var k := 0 if ambush else _rng.randi_range(0,2)
	if k==_last.get("bear_growl",-1):
		k = (k+_rng.randi_range(1,2))%3
	var start := 1.33 if k==0 else (.694 if k==1 else .126)
	play("bear_growl",-24.,.893 if k!=2 else .837,k,start)


func hit() -> void:
	play("bear_claw",-6.5,0.74,0)
	play("den_scrape",-10.0,1.28,0)
	play("br_clang",-20.0,0.695,0,1.666)
	play("heart_lub",-9.5,0.51)
