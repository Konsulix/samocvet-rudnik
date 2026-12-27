extends Node3D
## The shaft and the grip share one angle, in the coordinates of the
## lapidary model. bench.py put the origin on the bench top.
const UNIT := .276
const AXLE := Vector3(-1.69, .45, -.93)
const GRIP := Vector3(-2.07, .11958155, -.76349575)
const PULLEY := 357.0 / 62.0
const OUTPUT := 399.0 / 62.0
const BELT := .714 * 16.0 / 5.64118472
const RATE := 1.28
const Water := preload("res://scripts/screens/pit_water.gd")

var angle := -1.35
var speed := RATE
var metal: ShaderMaterial
var hand := Water.new()


func mount(machine: MeshInstance3D, night: int, sediment: Texture2D) -> void:
	machine.add_child(self)
	position.y = .76 * UNIT
	scale = Vector3.ONE * UNIT
	metal = machine.material_override.duplicate() as ShaderMaterial
	machine.material_override = metal
	# Match the unindexed triangle runs in cabinet_drive.gdshaderinc.
	assert(machine.mesh.surface_get_array_len(0) == 21464 * 3)
	metal.set_shader_parameter("driven", true)
	add_child(hand)
	hand.fill(night, sediment)
	_drive()


func grip() -> Vector3:
	return AXLE + (GRIP - AXLE).rotated(Vector3.RIGHT, angle)


func _process(dt: float) -> void:
	# Positive Z is the downstroke. The weight of the rim smooths
	# the change of pace a little after the wrist passes the top.
	if hand.released():
		# Bearing drag and the load on the lap. No change of phase on
		# release or on return: even the belt follows this coast.
		speed = maxf(0.0, speed * exp(-.92 * dt) - .13 * dt)
	else:
		var push := (grip().z - AXLE.z) / .37
		speed = lerpf(speed, RATE * (1.0 + .31 * push), 1.0 - exp(-6.0 * dt))
	angle += speed * dt
	_drive(dt)


func _drive(dt := 0.0) -> void:
	metal.set_shader_parameter("wheel", Vector2.from_angle(angle))
	metal.set_shader_parameter("pulley", Vector2.from_angle(PULLEY * angle))
	metal.set_shader_parameter("output_gear", Vector2.from_angle(OUTPUT * angle))
	metal.set_shader_parameter("belt_travel", fposmod(BELT * angle, 1.0))
	var at := grip()
	hand.turn(dt, at, at - AXLE, speed)
