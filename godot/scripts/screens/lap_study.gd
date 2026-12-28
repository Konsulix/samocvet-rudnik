extends SubViewport
## The lapidary's background: the cabinet itself, seen through the lapidary's own shifted lens laid over the machine on the
## bench. Both machines are one model (machine.glb, bench.py), so the stone, the slurry and the drops of Lapidary fall on
## the disc of this one to the pixel. The room is a guest here: no bars, no plates, no finds (Cabinet3D.guest).

const STAND := preload("res://shaders/lap_stand_in.gdshader")
var room := Cabinet3D.new()
var arrive := 0.0            # 0 - in the middle of the room, facing the bench; 1 - the lapidary's own frame
var origin := Transform3D.IDENTITY
var _lens: Camera3D
var _source: Camera3D
var _over := Transform3D.IDENTITY     # from the lapidary's world to the cabinet's
var _composite: ShaderMaterial


func build(composite: ShaderMaterial, extent: Vector2i, cam: Camera3D) -> void:
	name = "Study"
	size = extent
	own_world_3d = true
	gui_disable_input = true
	msaa_3d = Viewport.MSAA_4X
	use_debanding = true
	_composite = composite
	_source = cam
	room.guest = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("weather="): room.weather = a.get_slice("=", 1)
	add_child(room)
	_lens = room._camera
	# the stool stands where the lens does
	(room.house.get_node("place_bench/stool") as Node3D).visible = false


## The lapidary's machine becomes a stand-in: unseen, it only hides what is behind it.
func lay(machine: Node3D) -> void:
	_over = room.wheel.global_transform * machine.global_transform.affine_inverse()
	var m := ShaderMaterial.new()
	m.shader = STAND
	m.render_priority = -20
	for n: Node in machine.find_children("*", "MeshInstance3D", true, false):
		var mesh := n as MeshInstance3D
		mesh.material_override = m
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## After every tween of the frame, or this picture would trail the stone by one.
func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(follow)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(follow)


func follow() -> void:
	var cam := _source
	if cam == null or _lens == null or not cam.is_inside_tree(): return
	var t := _over * cam.global_transform
	t.basis = t.basis.orthonormalized()
	var k := smoothstep(0.0, 1.0, arrive)
	const NEAR := .05
	var wide := 2.0 * NEAR * tan(deg_to_rad(37.5))
	if k < 1.0:
		var yaw := -PI * .25
		var d := Vector3(sin(yaw), 0.0, -cos(yaw))
		var from := Transform3D(Basis.from_euler(Vector3(Cabinet3D.PITCH, -yaw, 0.0)), Vector3.UP * Cabinet3D.EYE - d * Cabinet3D.BACK)
		if origin != Transform3D.IDENTITY: from = origin
		t = from.interpolate_with(t, k)
	_lens.global_transform = t
	_lens.set_frustum(lerpf(wide, cam.size, k), cam.frustum_offset * k, NEAR, 18.0)
	_lens.h_offset = cam.h_offset * k
	_lens.v_offset = cam.v_offset * k


## A finger on the water hand, in the lapidary's points (`dens` pixels each).
func touch(at: Vector2, dens: float) -> bool:
	return arrive >= 1.0 and room.wheel.hand.touch(_lens, at * dens)
