extends Control
## What answers a finger in the study: a box round each piece of furniture that opens something, and the small plate
## with its name that comes up at its foot (over the niche) when its wall is faced. The desk, the door and the tapestry open nothing yet.

## id: [anchor in the house, the box in the anchor's own axes, the plate's point there, the plate's word]
const PLACES := {
	case = ["place_stones", AABB(Vector3(-1.3, 1.12, -.46), Vector3(2.6, 1.25, .8)), Vector3.ZERO, ""],
	stones = ["place_stones", AABB(Vector3(-1.4, 0, -.46), Vector3(2.8, 1.12, .8)), Vector3(0, 0, -.46), "Stones"],
	awards = ["place_fire", AABB(Vector3(-1.0, 0, -.2), Vector3(2.0, 2.3, .8)), Vector3(0, 0, -.35), "Awards"],
	map = ["place_garden", AABB(Vector3(-1.0, 0, -.25), Vector3(1.65, 1.85, 1.1)), Vector3(-.15, 0, -.9), "Map"],
	jewels = ["place_jewels", AABB(Vector3(-.95, 0, -.41), Vector3(1.85, 2.5, .7)), Vector3(0, 0, -.41), "Jewellery"],
	workshop = ["place_bench", AABB(Vector3(-1.4, 0, -.6), Vector3(2.8, 1.3, 1.1)), Vector3(0, 0, -.55), "Workshop"],
	artifacts = ["place_niche_1", AABB(Vector3(-1.12, -.17, -.34), Vector3(2.24, .97, .71)), Vector3(0, 1.14, -.34), "Artifacts"],
}

var camera: Camera3D
var anchors := {}
var plates := {}


func setup(house: Node3D, cam: Camera3D) -> void:
	camera = cam
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for id: String in PLACES:
		anchors[id] = house.get_node(String(PLACES[id][0])) as Node3D
		var word := String(PLACES[id][3])
		if word.is_empty(): continue
		var waiting := Awards.waiting() if id == "awards" else 0
		if waiting > 0: word += " · %d" % waiting
		var p := Kit.plaque(word, "", UI.TEXT, UI.display)
		add_child(p)
		p.reset_size()
		plates[id] = p
		if waiting > 0:
			# an award to be taken: its plate breathes
			var tw := p.create_tween().set_loops()
			tw.tween_property(p, "self_modulate", Color(1.7, 1.45, 1.05), .9).set_trans(Tween.TRANS_SINE)
			tw.tween_property(p, "self_modulate", Color.WHITE, .9).set_trans(Tween.TRANS_SINE)


## The plates go with the furniture; away from the middle of the screen they fade.
func follow() -> void:
	for id: String in plates:
		var p := plates[id] as Control
		var at := (anchors[id] as Node3D).to_global(PLACES[id][2] as Vector3)
		p.visible = not camera.is_position_behind(at)
		if not p.visible: continue
		var s := camera.unproject_position(at)
		p.modulate.a = 1.0 - smoothstep(.2, .42, absf(s.x / maxf(1.0, size.x) - .5))
		p.visible = p.modulate.a > .01
		p.position = (s - Vector2(p.size.x * .5, -4.0)).round()


## What is under the finger: a plate, or the nearest box on the way. {} - nothing.
func hit(at: Vector2) -> Dictionary:
	for id: String in plates:
		var p := plates[id] as Control
		if p.visible and p.modulate.a > .4 and p.get_rect().grow(9.0).has_point(at):
			return {id = id, point = (anchors[id] as Node3D).global_position}
	var from := camera.project_ray_origin(at)
	var dir := camera.project_ray_normal(at)
	var best := {}
	var near := INF
	for id: String in PLACES:
		var a := anchors[id] as Node3D
		var inv := a.global_transform.affine_inverse()
		var found: Variant = (PLACES[id][1] as AABB).intersects_ray(inv * from, inv.basis * dir)
		if found == null: continue
		var point := a.to_global(found as Vector3)
		if from.distance_to(point) < near:
			near = from.distance_to(point)
			best = {id = id, point = point}
	return best


func press(id: String) -> void:
	var p := plates.get("stones" if id == "case" else id) as Control
	if p:
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector2.ONE * 1.08, .08)
		tw.tween_property(p, "scale", Vector2.ONE, .16)
