## (13.12) Pictures and sounds a card loads as it opens, kept for the whole run (`Keep.res(path)` for `load(path)`):
## loaded from disk at each opening, freed with the card, they held it up to ~50 ms (the trilobite's two sand scans).
## `Spec._warm_cards` loads them ahead, behind the home screen, one at a time (PATHS).
class_name Keep

static var _r := {}

static func res(path: String) -> Resource:
	if not _r.has(path): _r[path] = load(path)
	return _r[path]

## (at the game's end: let go before the renderer is — held in a static past it, the shaders kept for the cards
## since 15.12 were reported leaked)
static func release() -> void:
	_r.clear()

const PATHS := [
	# The card is selected by path on view.built: parsed on the loading screen.
	"res://scripts/astra/legend_phoenix_warm.gd",
	"res://scripts/astra/legend_starry_warm.gd",
	"res://scripts/astra/card_starry.gd",
	"res://assets/astra/starry/galactic.png", "res://assets/astra/starry/lagoon.png",
	"res://assets/astra/starry/lanterns.png", "res://assets/astra/starry/plasma.png",
	"res://scripts/astra/card_den.gd",
	"res://scripts/astra/card_phoenix.gd", "res://scripts/astra/card_phoenix_fire.gd",
	"res://assets/astra/phoenix/flight.res", "res://assets/astra/phoenix/coals.res",
	"res://assets/astra/phoenix/raven.res", "res://assets/astra/phoenix/hornbill.res",
	"res://assets/astra/phoenix/spoonbill.res", "res://assets/astra/phoenix/cascade.res",
	"res://assets/audio/astra/phoenix_kindle.wav", "res://assets/audio/astra/phoenix_return.wav",
	"res://assets/audio/amb/copper/wings_0.ogg",
	"res://assets/astra/den/spelaeus.res", "res://assets/astra/den/paintings.png",
	"res://assets/astra/den/shadow.png", "res://assets/astra/den/strike.png",
	"res://assets/audio/amb/cave.ogg",
	"res://scripts/astra/card_lava.gd",
	"res://assets/astra/legend_basalt.png",
	"res://assets/astra/lava_impact.ogg", "res://assets/astra/lava_surge.ogg",
	"res://assets/astra/lava_strain.ogg", "res://assets/astra/lava_scale.ogg",
	"res://assets/textures/dense_sand/dense_sand_disp_1k.jpg", "res://assets/textures/dense_sand/dense_sand_diff_1k.jpg",
	"res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg", "res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg",
	"res://assets/textures/gold/gold_diff.png", "res://assets/textures/gold/gold_nrm.png", "res://assets/textures/gold/gold_rough.png",
	"res://assets/specimen/lurker/strider.png", "res://assets/specimen/lurker/head.png", "res://assets/specimen/lurker/body.png",
	"res://assets/specimen/fern3d/frond_a.obj", "res://assets/specimen/fern3d/frond_b.obj", "res://assets/specimen/fern3d/frond_a_d.png",
	"res://assets/specimen/fern3d/frond_a_n.png", "res://assets/specimen/fern3d/frond_b_d.png", "res://assets/specimen/fern3d/frond_b_n.png", "res://assets/specimen/fern3d/shoot.png",
	"res://assets/textures/concrete_moss/concrete_moss_diff_1k.jpg", "res://assets/textures/concrete_moss/concrete_moss_nor_gl_1k.jpg",
	"res://assets/ui/card_back.png", "res://assets/ui/card_back/logo.png", "res://assets/ui/card_back/plate.png",
	"res://assets/ui/card_back/vial.png", "res://assets/ui/card_back/back_agate.png", "res://assets/ui/card_back/back_lapis.png",
	"res://assets/ui/card_back/back_malachite.png", "res://assets/audio/amb/fire/burn.ogg", "res://assets/audio/sfx/bowl_ping.ogg",
	"res://assets/audio/amb/crickets.ogg"]
