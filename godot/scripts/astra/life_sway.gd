## One motion history per specimen. The view already limits the integration step.
extends RefCounted

var _previous: Vector3
var _fast := Vector2.ZERO
var _slow := Vector2.ZERO

func _init(rotation: Vector3) -> void:
	_previous = rotation

# During a drag spin_v is the potential throw, even when the finger has
# stopped. Measure the actual drag instead. After release ignore the card's
# automatic return to its front, the 0.45 rad/s drift and the slight nod.
func response(dt: float, rotation: Vector3, dragging: bool, spin_v: float) -> Vector2:
	if dt <= 0.0: return Vector2.ZERO
	var yaw := angle_difference(_previous.y, rotation.y) / dt if dragging else signf(spin_v) * maxf(absf(spin_v) - 0.45, 0.0)
	var pitch := (rotation.x - _previous.x) / dt
	_previous = rotation
	pitch = signf(pitch) * maxf(absf(pitch) - 0.09, 0.0)
	var speed := Vector2(yaw, pitch)
	if speed == Vector2.ZERO and _slow == Vector2.ZERO and _fast == Vector2.ZERO:
		return Vector2.ZERO
	# Saturate sharp flicks. The slower component unloads the stem during
	# a long turn, then carries it just past upright as the hand stops.
	var target := speed / sqrt(16.0 + speed.length_squared())
	_fast = _fast.lerp(target, 1.0 - exp(-19.0 * dt))
	_slow = _slow.lerp(target, 1.0 - exp(-6.0 * dt))
	if speed == Vector2.ZERO and maxf(_fast.length_squared(), _slow.length_squared()) < 0.000004:
		_fast = Vector2.ZERO
		_slow = Vector2.ZERO
	return (_fast - 0.65 * _slow).limit_length(0.6)
