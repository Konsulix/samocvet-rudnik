# Called by Keep during the splash only. An early console preview can
# attach the card before the splash ends. Keep the warm-up out of attach.
extends RefCounted


static func _static_init() -> void:
	if Engine.is_editor_hint() or not OS.get_cmdline_user_args().has("phx=new"):
		return
	# Reveal asks the original genome for badge names before view.built.
	# Its first request otherwise reads and smooths the bird on the UI thread.
	for bird: String in ["raven","hornbill","spoonbill"]:
		SpecSkull.body(bird)
	for path in ["skull_feathers","fluorite","amethyst2","skull","skull_rock"]:
		var m := ShaderMaterial.new()
		m.shader = Keep.res("res://shaders/astra/"+path+".gdshader")
		m.get_rid()
	# Finish the flight models already requested by the shared loader.
	# In particular the first butterfly should not await a PackedScene
	# while the player's live skull is being assembled by a worker.
	var life := Keep.res("res://scripts/astra/our_life.gd") as GDScript
	for kind: String in Nature.FLIES[0]+Nature.FLIES[1]:
		if life.Flight.models.has(kind):
			life.Flight._style(kind)
