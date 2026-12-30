# Two steps out of the recess. The nose tests the air on the first;
# on the second, the gaze, nape and finally the skull turn to the player.
# The beats are bounded, so the animal can stop completely between them.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")

var weight := 0.0
var distance := 0.0
var aim := Vector2.ZERO
var angles := Vector3.ZERO
var neck := Vector3.ZERO
var ears := Vector3.ZERO
var sniff := 0.0
var exposure := 0.0
var blink := 1.0
var squint := 0.0
var focus := Vector2.ZERO
var finger := Vector2.ZERO

var _rng := RandomNumberGenerator.new()
var _span := 2.7
var _angle := .5
var _far := 11.0
var _off := .21
var _low := .37
var _notice := .48
var _sample := .27
var _second := false
var _listen := 1.0
var _scent := false
var _first_stride := .51
var _dip := .0
var _pause := .0
var _blink := INF
var _track := Vector2.ZERO
var _phase := 0.0
var _flick := 3.0


func setup(number: int) -> void:
	# Leave the choice of visit, roar, side and time of impact untouched.
	_rng.seed = number^0xbed42


func begin(strike: float, scent: bool, blink_at: float) -> void:
	# A provocation later in a visit must not retime a step already taken.
	_span = minf(_rng.randf_range(3.12,3.61),strike-2.05)
	_angle = _rng.randf_range(.465,.646)
	_far = _rng.randf_range(9.7,11.86)
	_off = _rng.randf_range(.175,.242)
	_low = _rng.randf_range(.281,.322)
	_notice = _rng.randf_range(.449,.50)
	_sample = _rng.randf_range(.191,.237)
	_second = scent or _rng.randf()<.46
	_listen = 1.0 if _rng.randf()<.5 else -1.0
	_blink = blink_at if _rng.randf()<.56 and blink_at<strike-1.67 else INF
	_scent = scent
	_phase = _rng.randf_range(0.,TAU)
	_flick = _rng.randf_range(2.7,3.5)
	_first_stride = _rng.randf_range(.43,.64)
	_dip = _rng.randf_range(-.047,.062)
	_pause = _rng.randf_range(.0,.13) if strike==INF else .0


func advance(t: float, swing: float, go: float, side: float, held: float, dt: float) -> void:
	_track = _track.move_toward(finger*held,dt*3.8)
	weight = (1.-smoothstep(-1.25,-.99,swing))*(1.-smoothstep(go-.62,go+.045,t))
	squint = maxf(.77*Stage.pulse(swing,-1.37,-1.11,-.924,-.69),
			.42*Stage.pulse(swing,-1.06,-.73,.062,.56))
	blink = 1.
	if _blink<INF and t>=_blink:
		# Open promptly if a tap interrupts a blink. The following
		# squint still leaves a sliver of reflected fire.
		var wake := 1.-smoothstep(-1.26,-1.16,swing)
		blink -= wake*Stage.pulse(t,_blink,_blink+.089,_blink+.151,_blink+.354)
	# Swivel first, then flatten the ears against the ruff. Let the
	# original lip-driven pin take over before the paw crosses the rim.
	var pin := Stage.pulse(swing,-1.34,-1.026,-.781,-.324)
	ears = Vector3(0.,0.,pin)
	focus = _track
	neck = Vector3.ZERO
	if t<0. or weight<=.0:
		weight = 0.
		return

	var u := clampf((t-.815)/_span,0.,1.+_pause)
	var step := smoothstep(.015,.32,u)
	var plant := Stage.pulse(u,.20,.28,.296,.36)
	var nose := Stage.pulse(u,_sample-.053,_sample+.019,_sample+.044,_sample+.119)
	if _second:
		nose += .71*Stage.pulse(u,_sample+.085,_sample+.124,_sample+.141,_sample+.197)
	var alert := u-_notice-_pause
	# A lingering visit has a second, deeper breath. The muzzle
	# lifts into the huff at 3.99 and drops as the steam clears.
	var test := Stage.pulse(t,3.62,3.93,4.03,4.44) if _scent else 0.
	sniff = maxf(nose,test)
	# (30.12, heavier) the nape starts, the skull follows for over a second.
	var lead := smoothstep(.012,.272,alert)
	var turn := smoothstep(.067,.432,alert)
	var settle := Stage.pulse(alert,.315,.424,.441,.523)
	var near := smoothstep(.023,.424,alert)
	var fill := Stage.pulse(u,.073,.26,.29,.381)
	var breath := Stage.pulse(alert,.006,.219,.246,.45)
	var lift := .144*fill+.182*breath+.098*test
	# Fixed physical scale. Move the eyes towards the camera, carrying
	# a little weight past the stop.
	distance = _far*(1.-_first_stride*step-(1.-_first_stride)*near)-.51*settle
	var x := lerpf(_off,.151,step)
	x = lerpf(x,.095,turn)-.012*settle
	var y := lerpf(_low,.318,step)+.019*plant-.013*nose-.019*test
	y += .017*turn-.018*lead+.012*settle
	aim = Vector2(.5-side*x,y)
	var yaw := lerpf(_angle+.067*step-.099*nose,.047,turn)-.083*settle+.11*test
	var pitch := lerpf(.164+_dip+.061*plant-.16*nose,.092,turn)+.041*settle-.134*test
	var roll := lerpf(.088-_dip-.046*nose,.015,turn)-.054*settle+.071*test
	angles = Vector3(pitch,side*yaw,side*roll)
	neck = Vector3(side*(.245*(turn-lead)-.103*(1.-turn)),lift,.114*(lead-turn))
	var near_ear := Stage.pulse(alert,-.061,.012,.123,.305)
	var far_ear := Stage.pulse(alert,.034,.14,.182,.387)
	ears.x = weight*(.67*near_ear-.40*nose)
	ears.y = weight*(.52*far_ear-.27*plant)
	if _listen<0.:
		ears = Vector3(ears.y,ears.x,pin)
	neck *= weight
	exposure = .63*smoothstep(.107,.377,u)+.37*smoothstep(.039,.354,alert)

	# One fixation point for both eyes. Saccades take fewer frames than
	# the turn. Do not follow a sine or drift between fixations.
	var lock := smoothstep(-.037,.002,alert)
	var search := Vector2(.41*side,-.21+.239*step)
	search.x -= side*.18*Stage.pulse(u,.17,.205,.28,.311)
	var check := Stage.pulse(alert,.129,.15,.206,.229)
	var glance := search*(1.-lock)+Vector2(-.152*side,-.067)*check
	focus += glance*weight*(1.-held)
	_live(t,side)


# (30.12) Half a ton is never quite still. Between the beats it breathes,
# shifts its weight and holds the head against it, while the eyes stay
# locked on the player. No two of the rhythms share a period.
func _live(t: float, side: float) -> void:
	# In through the nose quicker than out, with a rest at the bottom.
	var c := fposmod(t/2.63+_phase/TAU,1.)
	var air := smoothstep(0.,.36,c)*(1.-smoothstep(.43,.92,c))
	var sway := sin(t*1.13+_phase)+.45*sin(t*1.91+1.7*_phase)
	var hold := .62*sin(t*2.37+_phase*2.3)+.38*sin(t*3.71+.6*_phase)
	aim += weight*Vector2(-side*.0062*sway,-.0085*(air-.4)+.0018*hold)
	angles += weight*Vector3(-.034*(air-.4)+.011*hold,.017*sway+.009*hold,.013*sway)
	distance -= weight*.24*(air-.4)
	neck += weight*Vector3(.022*sway,.105*air,.015*hold)
	sniff = maxf(sniff,weight*.30*smoothstep(.02,.15,c)*(1.-smoothstep(.22,.38,c)))
	# An ear flicks at a drop or a spark, first one, then the other.
	var a := Stage.pulse(t,_flick,_flick+.07,_flick+.11,_flick+.27)
	var b := Stage.pulse(t,_flick+1.31,_flick+1.37,_flick+1.41,_flick+1.60)
	ears.x += weight*.42*a
	ears.y += weight*.36*b
