extends Node
## the first gem ever: do the lapidary's notes hold the needle and the heat, and does the tap that takes one away grind nothing?
##   godot --path godot --resolution 390x844 res://tests/lapi_notes.tscn -- save=<a new name>
var l: Lapidary
func tap(at := Vector2(195, 500)) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

func say(what: String) -> void:
	print("LAPI %-34s note %-5s needle %.3f heat %.3f done %d" % [what, Coach.up(l), l._mark, l._heat, l._done_n])

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func _ready() -> void:
	Coach.off = false
	for k in ["t_lapi_tap", "t_lapi_heat", "t_lapi_swipe"]: (Save.d.tut as Array).erase(k)
	l = Lapidary.new()
	l.stone = {id = 7, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 100, integ = 100, area = 0}
	get_tree().root.add_child.call_deferred(l)
	await wait(2.6)   # (the lens comes to the bench first)
	l._start_cutting()
	await wait(0.4)
	say("before the note")
	await wait(1.6)
	say("note 1 up")
	await wait(1.5)
	say("note 1, 1.5 s on")
	get_viewport().get_texture().get_image().save_png("user://lapi_note.png")
	await tap()
	say("tapped the note away")
	await wait(1.5)
	say("playing, 1.5 s (no heat yet)")
	for i in 2:
		await tap()
		await wait(1.6)
		say("ground facet %d" % (i + 1))
		var m := l._heat
		await wait(1.0)
		say("  1 s on (stands: %s)" % is_equal_approx(m, l._heat))
		await tap()
		say("  tapped away")
		await wait(1.0)
		say("  playing")
	get_tree().quit()
