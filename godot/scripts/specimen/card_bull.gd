class_name CardBull
extends Node
## (2.12) The thunder horns of the bull and the musk ox (a beast skull's legend «thunder», SpecBeastFx.HornArc) and
## what they do to the card, over the lightning's own card (CardBolt: the strike out to the frame, the charge round
## the brass, the price). Their head is seen by the lightning, a flash at a time (HornArc.ghost), and:
## - the strike that leaps out to the card is its butt: as the horns charge the head comes out of the dark and draws
##   back (the skull with it, a little), then it is thrown forward — and the card is knocked aside and swings back,
##   its figures and badges jolted after it. The bull is quick; the musk ox heavy: it draws back more than twice as
##   long and further, and knocks the card nearly twice as hard. It bellows only when the butt was teased out of it;
## - a tap on the stone teases it, by degrees: the first and its eyes flare, it blows sparks from its nose; the
##   second and the head is half there, drawn back, the horns crackling; the third and it butts at once (the
##   callouts open from the badges, as the other beasts': Reveal).
## Keys: `bull_tap=S` a tap every S seconds.

const KICK := 0.05            # the card's swing, radians
const TEASE_FOR := 4.0        # taps count as a row within this
const TEASES := 3

var card: Control
var view: SpecView
var info: Control
var arc: SpecBeastFx.HornArc
var _rot := 0.0
var _vel := 0.0
var _teased := 0
var _provoked := false       # the butt coming was teased out of it: it bellows (not at every butt: «it will pall»)
var _slowed := false
var _tease_t := 0.0
var _tap_every := 0.0
var _tap_in := 0.0
var _jolt := []               # [Control, lag, k]
var _hist := []
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "thunder" or card_.has_meta("bull_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.HornArc)
	if found.is_empty() or (found[0] as SpecBeastFx.HornArc).ghost == null: return
	card_.set_meta("bull_card", true)
	p.set_meta("bull_tap", true)
	var cb := CardBull.new()
	cb.card = card_
	cb.view = view_
	cb.info = info_
	cb.arc = found[0]
	card_.add_child(cb)

func _ready() -> void:
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("bull_tap="): _tap_every = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	arc.butted.connect(_butt)
	view.tapped.connect(_tease)
	tree_exiting.connect(_rest)

## the strike has leapt out: the card takes the blow
func _butt() -> void:
	if not view.is_visible_in_tree(): return
	_vel += (1.0 if rng.randf() < 0.5 else -1.0) * KICK * 22.0 * (1.9 if arc.heavy else 1.0)
	_teased = 0
	Sfx.play("bull_butt")
	if _provoked: Sfx.play("bull_bellow")
	_provoked = false
	Sfx.buzz(110 if arc.heavy else 60)
	# what is jolted after the card: the figures and the badges, each a little late
	_jolt.clear()
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.size.x < 4.0: continue
		_jolt.append([l, rng.randi_range(2, 7), rng.randf_range(1.2, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0)])

## a tap on the stone: teased; the third in a row and it charges
func _tease() -> void:
	if not is_instance_valid(arc): return
	_teased = _teased + 1 if _tease_t > 0.0 else 1
	_tease_t = TEASE_FOR
	arc.tease(_teased)
	Sfx.play("bull_snort")
	Sfx.buzz(18 + 10 * _teased)
	# (it shies: a small start of the card)
	_vel += (1.0 if rng.randf() < 0.5 else -1.0) * KICK * 3.0 * _teased
	if _teased >= TEASES:
		_teased = 0
		for c in card.get_children():
			if c is CardBolt and (c as CardBolt)._t < 0.0 and (c as CardBolt)._charging < 0.0:
				(c as CardBolt)._wait = 0.0
				_provoked = true

func _rest() -> void:
	if is_instance_valid(card): card.rotation = 0.0
	if is_instance_valid(view) and is_instance_valid(view.live): view.live.scale = Vector3.ONE
	for j: Array in _jolt:
		if is_instance_valid(j[0]): (j[0] as Control).rotation = 0.0

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(arc) or not is_instance_valid(card):
		queue_free()
		return
	if not _slowed:
		for c in card.get_children():
			if c is CardBolt:
				_slowed = true
				if arc.heavy: (c as CardBolt).charge_t = 1.4
	if _tease_t > 0.0: _tease_t -= dt
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_tease()
	# the skull moves with its head: back a little as it draws back, at the viewer with the butt
	if is_instance_valid(view.live):
		view.live.scale = Vector3.ONE * (1.0 - (0.09 if arc.heavy else 0.05) * arc.pull + (0.16 if arc.heavy else 0.1) * arc.lunge * arc.lunge)
	# a spring: the card swings back and settles
	var steps := maxi(1, int(ceil(dt / 0.008)))
	for i in steps:
		var h := dt / steps
		_vel += (-_rot * 260.0 - _vel * 11.0) * h
		_rot += _vel * h
	if absf(_rot) < 0.0002 and absf(_vel) < 0.002:
		_rot = 0.0
		_vel = 0.0
	# (only while it is not being opened or turned by something else)
	if card.scale.is_equal_approx(Vector2.ONE):
		card.pivot_offset = Vector2(card.size.x * 0.5, card.size.y)
		card.rotation = _rot
	_hist.push_front(_rot)
	if _hist.size() > 12: _hist.pop_back()
	var still := _rot == 0.0
	for j: Array in _jolt:
		if not is_instance_valid(j[0]): continue
		var l: Control = j[0]
		l.pivot_offset = l.size * 0.5
		l.rotation = float(_hist[mini(int(j[1]), _hist.size() - 1)]) * float(j[2])
	if still and _hist.all(func(x: float) -> bool: return x == 0.0): _jolt.clear()
