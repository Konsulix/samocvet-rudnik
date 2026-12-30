# Local voices only. A gust can never finish over the next card or play
# late after an unmute. The animation clock also runs the volume curves.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
var _fire: AudioStreamPlayer
var _feathers: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _bank: Dictionary = {}
var _muted := true
var _previous := -20.
var _brushed := -10.
var _pop := .58
var _rng := RandomNumberGenerator.new()


func prepare(parent: Node, number: int) -> void:
	_rng.seed = number^0x1772
	for key in ["yaga_sizzle","candle_take","den_torch","sky_slam","light","br_pour"]:
		_bank[key] = Sfx._sample(Sfx.SAMPLES[key].f[0])
	_bank.kindle = Keep.res("res://assets/audio/astra/phoenix_kindle.wav")
	_bank.mend = Keep.res("res://assets/audio/astra/phoenix_return.wav")
	for i in 10:
		var v := AudioStreamPlayer.new()
		parent.add_child(v)
		_voices.append(v)
	_fire = _voices[0]
	_fire.stream = _bank.br_pour
	_fire.pitch_scale = .81
	_feathers = _voices[1]
	_feathers.stream = Keep.res("res://assets/audio/amb/copper/wings_0.ogg")
	_feathers.pitch_scale = .37


func stop() -> void:
	_muted = true
	for v in _voices:
		if is_instance_valid(v) and v.playing:
			v.stop()


func _play(key: String, db: float, speed: float) -> void:
	if _muted or Save.d.get("mute",false):
		return
	for i in range(2,_voices.size()):
		var v := _voices[i]
		if not v.playing:
			v.stream = _bank[key]
			v.pitch_scale = speed
			v.volume_db = db
			v.play()
			return


func finger(seconds: float) -> void:
	if seconds-_brushed<.27:
		return
	if seconds-_brushed>.75:
		_play("candle_take",-19.,1.76)
	_play("yaga_sizzle",-13.6,_rng.randf_range(1.13,1.66))
	_brushed = seconds


func listen(rhythm: Vector4, beat: float) -> void:
	var now := rhythm.x
	var t := rhythm.y
	var last := _previous
	_previous = t
	if Save.d.get("mute",false):
		if not _muted:
			stop()
		return
	_muted = false
	# Fire draws one more breath with the lifting arms. A whole beat
	# without even the loop between the falling ash and the first spark.
	var air := 1.-Stage.pulse(t,1.56,2.38,3.43,4.27)
	if air<.001:
		if _fire.playing:
			stop()
		return
	var roar := Stage.pulse(t,.0,.24,1.32,2.37)
	roar += Stage.pulse(t,3.53,4.76,6.53,8.52)*.87
	var quiet := -25.4+3.1*rhythm.z
	var db := lerpf(quiet,-10.8,roar)+linear_to_db(air)
	_fire.volume_db = db-24.*(1.-smoothstep(.0,.57,now))
	if not _fire.playing:
		_fire.play(_rng.randf_range(.27,2.9))
	if t<0.:
		if now>=_pop:
			_pop = now+_rng.randf_range(1.69,3.24)
			_play("yaga_sizzle",-23.+2.7*rhythm.z,_rng.randf_range(.78,1.19))
		return
	if last<0.:
		_play("kindle",-5.2,1.01)
		_play("candle_take",-11.1,.78)
	if last<.76 and t>=.76:
		_play("yaga_sizzle",-9.8,.93)
	if last<3.51 and t>=3.51:
		_play("candle_take",-12.8,.57)
	if last<3.94 and t>=3.94:
		_play("den_torch",-11.4,.75)
	var gust := t-beat
	if last<beat-.278 and gust>=-.278:
		_feathers.volume_db = -10.2
		_feathers.play()
	if _feathers.playing:
		if gust>.23:
			_feathers.stop()
		else:
			_feathers.volume_db = -7.7-23.*smoothstep(.052,.227,gust)
	if last<beat-.183 and gust>=-.183:
		_play("den_torch",-6.,.71)
	if last<beat-.054 and gust>=-.054:
		_play("sky_slam",-9.7,1.04)
	if last<beat+.17 and gust>=.17:
		_play("yaga_sizzle",-9.2,.82)
	if last<beat+.53 and gust>=.53:
		_play("mend",-5.6,.98)
	if last<7.13 and t>=7.13:
		_play("light",-18.2,1.42)
		_pop = now+1.24
