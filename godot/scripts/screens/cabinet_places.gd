extends Control
## What answers a finger in the study: a box round each piece of furniture that opens something, and the small plate
## with its name that comes up on the furniture or the wall over it when its wall is faced. What only moves is CabinetLife's.

## id: [anchor in the house, the box in the anchor's own axes, the plate's point there, the plate's word]
const PLACES := {
	case = ["place_stones", AABB(Vector3(-1.3, 1.0, -.44), Vector3(2.6, 1.37, .78)), Vector3.ZERO, ""],
	stones = ["place_stones", AABB(Vector3(-1.4, 0, -.44), Vector3(2.8, 1.0, .78)), Vector3(0, 2.52, -.40), "Stones"],
	awards = ["place_fire", AABB(Vector3(-.38, 1.45, .05), Vector3(1.26, .85, .5)), Vector3(.23, 2.27, .10), "Awards"],
	jewels = ["place_jewels", AABB(Vector3(-.95, 0, -.41), Vector3(1.85, 2.5, .7)), Vector3(0, 2.76, -.05), "Jewellery"],
	workshop = ["place_bench", AABB(Vector3(-1.4, .62, -.40), Vector3(2.8, .34, .78)), Vector3(-.22, .73, -.42), "Workshop"],
	artifacts = ["place_niche_1", AABB(Vector3(-1.12, -.17, -.34), Vector3(2.24, .97, .71)), Vector3(.30, 1.02, -.20), "Artifacts"],
}

const SMALL := .8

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
		p.pivot_offset = p.size * .5
		p.scale = Vector2.ONE * SMALL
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
		p.position = (s - p.size * .5).round()


## What is under the finger: a plate, or the nearest box on the way. {} - nothing.
func hit(at: Vector2) -> Dictionary:
	for id: String in plates:
		var p := plates[id] as Control
		if p.visible and p.modulate.a > .4 and p.get_global_rect().grow(11.0).has_point(at):
			return {id = id, dist = 0.0, point = (anchors[id] as Node3D).global_position}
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
			best = {id = id, point = point, dist = near}
	return best


func press(id: String) -> void:
	var p := plates.get("stones" if id == "case" else id) as Control
	if p:
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector2.ONE * SMALL * 1.1, .08)
		tw.tween_property(p, "scale", Vector2.ONE * SMALL, .16)
