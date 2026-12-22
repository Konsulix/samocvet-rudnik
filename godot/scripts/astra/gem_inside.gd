extends RefCounted
## What a crystal kept inside, seen in the gem cut from it (22.12). The game side only hands over the keys; how each
## looks behind facets is this file's (and shaders/gem_carve.gdshader's) business.

## her gene keys that show inside a gem now; the game asks this list (Stones.gem_inner) — a key absent here stays with the rough
const KEYS: Array[String] = []

## mat — the gem's gem_carve material (body colour, seed and shell already set or set right after); keys — of KEYS;
## seed_v — the stone's own seed, the one its crystal was built by; turn — the gem's axes in the planes' space (table normal = turn * UP);
## size — the gem's scale in that space (1: girdle radius 1); centre — the middle of the gem there; sid — our species id.
## Called by the card (SpecGem) and by the wheel (Lapidary, again when another cut is chosen)
static func dress(_mat: ShaderMaterial, _keys: Array, _seed_v: int, _turn: Basis, _size: float, _centre: Vector3, _sid: String) -> void:
	pass

## where each shows, for the card's callouts: key -> [[point, normal]…] in the planes' space
static func marks(keys: Array, _seed_v: int, turn: Basis, size: float, centre: Vector3, _sid: String) -> Dictionary:
	var out := {}
	for k: String in keys: out[k] = [[centre + turn * Vector3(0, 0.3, 0) * size, turn * Vector3.UP]]
	return out
