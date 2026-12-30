extends Node

func _ready() -> void:
	if not "save=cove_cards" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	var cases := {"trilobite":7,"amber":53,"ammonite":39,"gypsum":2146,"celestine":194,"opal":31,"petrified_wood":29}
	for sid: String in cases:
		var st := {sid = sid, id = cases[sid], gi = 0, tier = 2, area = 2, dl = 2, legend = false, traits = [], g = 100, value = 100, kind = "crystal"}
		if sid == "trilobite": st.integ = 62
		if sid == "amber": st.bug = "moth_luna"
		Stones.astra_mark(st)
		var card := PanelContainer.new()
		card.position = Vector2(15,48)
		card.size.x = 360
		add_child(card)
		var box := VBoxContainer.new()
		card.add_child(box)
		var view := Reveal.stone_card(box,st,400)
		if sid == "trilobite":
			var words := box.find_children("*","Label",true,false).map(func(l: Label) -> String: return l.text)
			assert("Condition" in words and "Chipped" in words and not "Preserved" in words)
		await view.built
		await get_tree().create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/card-"+sid+".png")
		if sid == "ammonite":
			var chips := box.find_children("*","Label",true,false).map(func(l: Label) -> String: return l.text)
			assert("Living tide" in chips)
		print("CARD ", sid, " ", st.value, " ", st.g, " ", Awards.genes_of(st))
		card.queue_free()
		await get_tree().process_frame
	get_tree().quit()
