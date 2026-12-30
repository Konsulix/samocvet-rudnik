# The skull's pigment is unshaded. Send a thin pass of *reflected*
# fire over the existing cranium, so socket, orbit and chips on the
# rim of the hollow turn in the light with the player's finger.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Skull := preload("res://scripts/astra/skull.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")

var _bone: MeshInstance3D
var _shine := ShaderMaterial.new()
var _pose := Basis.IDENTITY


func build(number: int) -> void:
	# Bear branch of Skull._make. Reproduce the three mounting rotations
	# of the scan, including the offset of a halo, without reading a
	# mesh or opening bear.json. The two landmark positions are in the
	# shader in the reference frame of the original bear scan.
	var layout := {}
	Skull._roll(number,{"beast":"bear","mineral":"amethyst2"},layout)
	var rng := RandomNumberGenerator.new()
	rng.seed = number^0xa933
	var hand := -1. if rng.randf()<.5 else 1.
	var yaw := .8
	if layout.form=="twins":
		yaw *= .48
	elif layout.form=="halo":
		yaw = .92
	var pitch := .26 if layout.form=="halo" else .04
	_pose = Basis(Vector3.BACK,rng.randf_range(-.11,.11))
	_pose *= Basis(Vector3.UP,-hand*(yaw+rng.randf_range(-.14,.14)))
	_pose *= Basis(Vector3.RIGHT,pitch)
	_shine.shader = preload("res://shaders/astra_cave_orbit.gdshader")
	_shine.set_shader_parameter("to_scan",_pose.transposed())
	_shine.render_priority = -51


func setup(stage: Stage) -> void:
	_bone = stage.stone.find_child("cranium",true,false) as MeshInstance3D
	if is_instance_valid(_bone) and _bone.material_overlay==null:
		_bone.material_overlay = _shine


func advance(stage: Stage, visit: Visit, lamps: Vector2) -> float:
	if not is_instance_valid(_bone):
		return visit.turn
	var spark := Stage.pulse(visit.at,.069,.419,.642,1.48)
	var pull := maxf(spark,visit.tease*.83)
	var impact := Stage.pulse(visit.swing,-.056,.044,.096,.335)
	var a := lamps*(1.-.938*visit.hush)+Vector2.ONE*impact*.664
	_shine.set_shader_parameter("wick",Vector4(a.x,a.y,stage.seconds,pull))
	if visit.eyes<.001 or visit.at<0.:
		return visit.turn
	var forward := _bone.global_basis*_pose.z
	var facing := forward.dot(stage.cam.global_basis.x)/maxf(.001,forward.length())
	var follow := 1.-smoothstep(1.38,2.52,visit.at)
	return lerpf(visit.turn,facing*.406,.84*follow)


func restore() -> void:
	if is_instance_valid(_bone) and _bone.material_overlay==_shine:
		_bone.material_overlay = null
