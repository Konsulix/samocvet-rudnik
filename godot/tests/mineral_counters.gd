extends "res://scripts/main.gd"
# Run tests/mineral_counters.tscn -- save=field_counters_30 quiet level=1
func _ready() -> void:
	if not "save=field_counters_30" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	await super._ready()
	await get_tree().create_timer(2.4).timeout
	var lv = screen
	lv.busy = true
	for key in ["coin", "pop", "special"]:
		var arg := 2 if key == "pop" else 0
		var index := Sfx._next
		seed(1894)
		print("MIX original_", key, " ", Engine.get_process_frames())
		Sfx.play(key, arg)
		var reference := Sfx._pool[index].volume_db
		assert(is_equal_approx(reference, Sfx.SAMPLES[key].db))
		await get_tree().create_timer(.95).timeout
		seed(1894)
		index = Sfx._next
		print("MIX counter_", key, " ", Engine.get_process_frames())
		for i in 6: lv._counter_sound(key, arg)
		assert(Sfx._next == (index + 1) % Sfx._pool.size())
		assert(is_equal_approx(Sfx._pool[index].volume_db, reference - 3.5))
		await get_tree().create_timer(.95).timeout
	# Flights finish at different instants. All updates must land even though
	# each sound only gets one voice for the group.
	var gi = lv.model.goal_index("c")
	assert(gi >= 0)
	var goal = lv.model.goals[gi]
	goal.left = 0
	lv.goal_boxes[gi].shown = 6
	var iron = lv.ore_shown.iron
	var ore = lv.ore_shown.ore
	var start := Sfx._next
	print("MIX arrivals ", Engine.get_process_frames())
	for i in 6:
		lv._fx_one({type="ore", r=3, c=i, kind="iron" if i%2 else "ore"}, {})
		lv._fx_one({type="goal", r=4, c=i, gi=gi, k="c", color=goal.t}, {})
	await lv._flights_done()
	assert(lv._flights == 0)
	assert(lv.ore_shown.iron == iron + 3 and lv.ore_shown.ore == ore + 3)
	assert(lv.goal_boxes[gi].shown == 0 and lv.goal_boxes[gi].done)
	assert(Sfx._next == (start + 3) % Sfx._pool.size())
	await get_tree().create_timer(.8).timeout
	start = Sfx._next
	lv._counter_sound("coin")
	assert(Sfx._next == (start + 1) % Sfx._pool.size())
	await get_tree().create_timer(.65).timeout
	print("COUNTER_MIX_OK")
	get_tree().quit()
