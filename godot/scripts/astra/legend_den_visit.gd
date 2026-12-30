# Denner's approach, hesitation, rear and lunge. A visit can end without
# contact. Absolute times are on the card's clock, never wall time.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Sound := preload("res://scripts/astra/legend_den_sound.gd")
const Approach := preload("res://scripts/astra/legend_den_approach.gd")
enum { WATCH, SNIFF, RAKE, AMBUSH }

var approach := Approach.new()
var at := -1.0
var kind := WATCH
var side := 1.0
var shadow := 0.0
var brace := 0.0
var run := 0.0
var hush := 0.0
var face := 0.0
var eyes := 0.0
var jaw := 0.0
var curl := 0.0
var rear := 0.0
var rush := 0.0
var sniff := 0.0
var blink := 1.0
var turn := 0.0
var duck := 0.0
var lean := 0.0
var rumple := 0.0
var breath := -4.0
var swing := -50.0       # relative to the instant the claws cross the divider
var mark := 50.0         # time since last impact, including after withdrawal
var raking := 1.0
var _next := 6.0
var _hold := -1.0
var _look := 0.0
var _last := -20.0
var _go := 5.0
var _strike := INF
var _grip := 0.0
var tease := 0.0
var _visits := 0
var _rng := RandomNumberGenerator.new()


func setup(number: int) -> void:
	_rng.seed = number
	approach.setup(number)
	_next = _rng.randf_range(5.64,7.36)
	side = 1.0 if _rng.randf()<0.57 else -1.0


func _begin(called: bool) -> void:
	at = 0.0
	var roll := _rng.randf()
	if _visits>0 and _rng.randf()<0.73:
		side = -side
	var attack := 0.34 if _visits==0 else (0.32 if kind>=RAKE else 0.74)
	if called:
		attack = 0.54
	if roll<attack:
		kind = RAKE if _rng.randf()<0.57 else AMBUSH
	elif _rng.randf()<0.53:
		kind = SNIFF
	else:
		kind = WATCH
	_visits += 1
	var blink_at := _rng.randf_range(3.31,4.26)
	_grip = _rng.randf_range(0.82,1.08)
	_go = _rng.randf_range(5.74,6.87)
	if kind>=RAKE:
		_attack(_rng.randf_range(5.17,5.76) if kind==RAKE else _rng.randf_range(5.93,6.54))
	approach.begin(_strike,kind==SNIFF,blink_at)


func _attack(instant: float) -> void:
	_strike = instant
	_go = instant+1.02


func call_bear(now: float, sound: Sound) -> void:
	if now-_last<0.32:
		return
	var provoked := now-_last<3.6
	_last = now
	tease = 1.0
	sound.play("knock",-17.0,1.06)
	if at<0.0:
		_begin(true)
	elif _strike==INF and at<_go+0.12:
		if provoked or at>1.28:
			kind = AMBUSH
			_attack(maxf(2.15,at+1.26))
		else:
			sound.play("den_huff",-16.0,0.87,2)
	elif at<_strike-1.6 and provoked:
		_attack(maxf(2.06,at+1.36))


func hand(down: bool) -> void:
	_hold = 0.0 if down else -1.0


func _cue(t: float, dt: float) -> bool:
	return at>=t and at-dt<t


func _beats(dt: float, sound: Sound) -> void:
	if _cue(0.094,dt):
		sound.step(0.09)
	if _cue(0.754,dt):
		sound.step(0.74)
	if _cue(0.588,dt):
		sound.play("den_huff",-13.6,0.749,0)
		breath = 0.0
	if _cue(1.38,dt) and _strike>3.74:
		sound.lurk()
	if _cue(3.99,dt) and kind==SNIFF:
		sound.play("den_huff",-13.0,0.87,2)
		breath = 0.0
	if _cue(_strike-1.16,dt):
		sound.roar(kind==AMBUSH)
		Sfx.buzz(32)
	if _cue(_strike-0.64,dt):
		sound.play("den_torch",-11.0,0.83)
		breath = 0.0
	if _cue(_strike,dt):
		sound.hit()
		mark = at-_strike
		raking = side
		Sfx.buzz(83)
	if _cue(_strike+0.124,dt):
		sound.play("den_scrape",-10.0,0.78,1)
	if _cue(_strike+0.211,dt):
		sound.play("nodule",-12.5,0.626,0)
	if _cue(_strike+0.32,dt):
		sound.play("rockfall",-15.0,1.08)
	if _cue(_go+0.18,dt):
		sound.play("den_huff",-16.0,0.73,1)
		breath = 0.0


func advance(now: float, dt: float, sound: Sound) -> void:
	mark += dt
	breath += dt
	if mark>=5.16 and mark-dt<5.16:
		sound.play("rockfall",-22.0,0.81)
	if mark>=6.49 and mark-dt<6.49:
		sound.play("br_clang",-27.5,0.918,0,1.67)
	if _hold>=0.0:
		_hold += dt
		if _hold>=0.76 and _hold-dt<0.76 and at<0.0:
			sound.lurk(true)
	_look = move_toward(_look,smoothstep(0.41,1.21,_hold),dt*1.72)
	tease = move_toward(tease,0.0,dt*1.28)
	if at<0.0 and now>=_next and _look<0.04:
		_begin(false)
	if at>=0.0:
		at += dt
		_beats(dt,sound)
		if at>=_go+1.69:
			at = -1.0
			_next = now+_rng.randf_range(15.1,21.8)
			_strike = INF
	swing = at-_strike if _strike<INF else -50.0
	var warning := Stage.pulse(at,0.0,0.57,1.36,1.93)
	brace = maxf(warning,_look*0.61)
	run = Stage.pulse(at,1.46,1.81,_go-0.3,_go+0.52)
	var dark := Stage.pulse(at,0.29,1.24,_go+0.24,_go+1.64)
	hush = maxf(dark,0.72*_look)
	var reveal := Stage.pulse(at,1.27,2.50,_go,_go+1.23)
	var shine := Stage.pulse(at,0.87,1.54,_go+0.28,_go+1.53)
	eyes = maxf(shine,_look)
	rear = Stage.pulse(swing,-1.34,-0.98,-0.89,-0.55)
	rush = Stage.pulse(swing,-0.99,-0.62,0.028,0.97)
	var jolt := Stage.pulse(swing,-0.36,-0.051,0.071,0.45)
	var watch := Stage.pulse(at,1.71,2.85,_go-0.78,_go+0.25)
	face = maxf(reveal*(_grip+0.12*tease+0.47*rush),_look*.103)
	# After a held hand fades, finish releasing its fixation too.
	if eyes>.001 or face>.001 or approach.focus!=Vector2.ZERO:
		approach.advance(at,swing,_go,side,_look,dt)
		blink = approach.blink
	lean = maxf(maxf(shine,_look*0.82),reveal)
	shadow = maxf(Stage.pulse(at,0.547,1.628,3.31,4.72),maxf(0.346*reveal,0.973*rush))
	shadow = maxf(shadow,0.34*_look)
	duck = maxf(0.42*_look,maxf(warning*0.82,reveal*0.31+0.59*rush))
	sniff = Stage.pulse(breath,0.0,0.21,0.39,0.96)
	if kind==SNIFF:
		sniff = maxf(sniff,0.67*Stage.pulse(at,3.43,3.57,3.64,3.97))
	var turn_back := 0.27 if kind==SNIFF else 0.16
	turn = side*(0.271-0.30*watch+turn_back*smoothstep(3.14,4.56,at)+0.124*rush-0.29*jolt)
	turn *= 1.0-_look*(1.0-shine)
	rumple = jolt
	# (30.12) one gape for the mouth and the throat: the roar swells as it
	# opens, the jaw shivers with the recording, and both close together.
	var gape := Stage.pulse(swing,-1.23,-0.63,-0.018,0.91)
	sound.throat(gape)
	jaw = maxf(0.032+0.042*sniff+0.041*watch,gape*lerpf(0.87,1.0,sound.voice()))
	curl = maxf(0.17*tease+0.083*watch,Stage.pulse(swing,-1.41,-0.79,0.09,0.89))
