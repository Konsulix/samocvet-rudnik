extends "res://scripts/main.gd"
## The way of a stone: the inventory, Cut, the bench in the cabinet, the cut itself, back to its card.
## `res://tests/cabinet_cut.tscn -- save=x quiet fill=14 screen=stones weather=rain lapi_auto=0.9 [cut=oval] [quit_mid] [out=dir]`
## A film: --write-movie f.avi --fixed-fps 30

func _ready() -> void:
	super._ready()
	if not Spec.warm_done: await Spec.warmed
	await get_tree().create_timer(1.0).timeout
	var st := {}
	for s: Dictionary in Save.d.coll:
		if Lapidary.can_cut(s) and (st.is_empty() or int(s.value) > int(st.value)): st = s
	assert(not st.is_empty())
	(screen as Museum)._open_stone(st)
	await get_tree().create_timer(2.4).timeout
	(screen as Museum)._cut_panel(st)
	await get_tree().create_timer(1.6).timeout
	_shot("0_ask")
	for b: Button in Ov.holder().find_children("*", "Button", true, false):
		if b.text == "Cut":
			b.pressed.emit()
			break
	await get_tree().process_frame
	var lap := get_tree().root.find_children("*", "Lapidary", true, false)[0] as Lapidary
	assert(lap._study != null and lap._hand == null, "The old scene or the old hand")
	var i := 1
	var before := Time.get_ticks_msec()
	while is_instance_valid(lap) and lap.is_inside_tree():
		await get_tree().create_timer(.45).timeout
		if not is_instance_valid(lap): break
		if args.has("cut") and lap._choosing and not lap._arriving: lap._apply_cut(String(args.cut))
		if i < 12 or lap._over: _shot("%02d" % i)
		i += 1
		if args.has("quit_mid") and lap._scores.size() >= 2 and not lap._over:
			lap._close_pressed()
			lap._close_pressed()
			assert(lap._over, "Twice on the cross does not stop it")
		assert(Time.get_ticks_msec() - before < 90000, "The cut has no end")
	for k in 40: await get_tree().process_frame
	assert(screen is Museum and Ov.is_open(), "Not back at the stone's card")
	assert(String(st.cut) != "" and st.has("grade") and st.has("facets"))
	_shot("99_card")
	print("CUT %s, grade %s, value %d, back at its card" % [st.cut, st.grade, st.value])
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()


func _shot(id: String) -> void:
	if not args.has("out"): return
	DirAccess.make_dir_recursive_absolute(String(args.out))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(String(args.out).path_join(id + ".jpg"))
