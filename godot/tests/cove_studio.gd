extends Node

func _ready() -> void:
	if not "save=cove_studio" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	var studio := SpecStudio.make(300)
	add_child(studio.vp)
	studio.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var sheet := Image.create_empty(2100, 900, false, Image.FORMAT_RGBA8)
	var species := ["selenite","ammonite","trilobite","amber","wood","celestine","opal"]
	for row in 3:
		for col in species.size():
			var script: String = species[col]
			var seed_v: int = [2146, 11, 13, 53, 29, 194, 31][col] if row == 0 else [0, 372, 925][row]
			var st := {id = seed_v, sid = AstraSpecies.sid_of(script), gi = 0}
			if row:
				st.form = "skull"
				st.beast = "trex" if row == 1 else "spoonbill"
			Stones.astra_mark(st)
			var model := studio.show(Spec.of_stone(st))
			if not row and not col:
				model.set_process_mode(Node.PROCESS_MODE_DISABLED)
				var motion := model.find_child("Cleavage",true,false)
				var frames := Image.create_empty(1500,600,false,Image.FORMAT_RGBA8)
				for i in 10:
					model.rotation.y = 0.0 if i < 5 else PI*0.4
					motion.glass.set_shader_parameter("opening",float(i%5)*0.25)
					await RenderingServer.frame_post_draw
					var frame := studio.vp.get_texture().get_image()
					frame.convert(Image.FORMAT_RGBA8)
					frames.blit_rect(frame,Rect2i(0,0,300,300),Vector2i(i%5,i/5)*300)
				frames.save_png("res://build/cove-reunion.png")
				model.rotation.y = 0.0
			for i in 3: await RenderingServer.frame_post_draw
			var img := studio.vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(0,0,300,300), Vector2i(col,row)*300)
			print("DRAW ", row, " ", script)
		sheet.save_png("res://build/cove-sheet.png")
	get_tree().quit()
