## (13.12) what makes a card freeze: opens the cards of the inventory's test finds one by one (`fx_list` marks them),
## records every frame for HOLD s — its "logic" (every _process and _draw, from the frame's start to the renderer's)
## and its "draw" (the renderer, shader/pipeline compiles and the wait on the GPU in it) — and prints per card the worst
## frame, the hitches and the steady cost. Run: `-- save=cb screen=stones fx_list=yaga,candle,... ui=card_bench`
## [`cb_hold=S`] [`cb_only=N`]; lines start with CARDBENCH.
extends Node

const HOLD := 7.0
var museum: Node
var _t0 := 0
var _tp := 0
var _frames: Array = []   # [t since open (s), gpu ms, logic ms (frame but renderer), draw ms, viewports, _process..renderer ms]
var _open_at := 0
var _rec := false
var _measured := {}
var _prev := 0   # usec: the last frame's end

func _ready() -> void:
	process_priority = -100000
	RenderingServer.frame_pre_draw.connect(func(): _tp = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_post)
	_run()

func _process(_dt: float) -> void:
	_t0 = Time.get_ticks_usec()

func _post() -> void:
	var now := Time.get_ticks_usec()
	var gap := (now - _prev) / 1000.0
	_prev = now
	if not _rec or _t0 == 0: return
	# GPU time of every viewport (the screen and the cards' own layers), as the GPU measured it a frame or two ago
	var gpu := 0.0
	var vps: Array = [get_tree().root] + get_tree().root.find_children("*", "SubViewport", true, false)
	for v: Viewport in vps:
		var rid := v.get_viewport_rid()
		if not _measured.has(rid):
			_measured[rid] = true
			RenderingServer.viewport_set_measure_render_time(rid, true)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	# (logic: the whole frame but the renderer — work resumed after an `await` runs before any _process; on a desktop
	# the wait for vsync is in it too, so it is never under ~16 ms at 60 fps: only the hitches over that matter)
	_frames.append([(_tp - _open_at) / 1e6, gpu, gap - (now - _tp) / 1000.0, (now - _tp) / 1000.0, vps.size(), (_tp - _t0) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0])

func _run() -> void:
	var hold := HOLD
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cb_hold="): hold = float(a.get_slice("=", 1))
		if a.begins_with("cb_only="): only = int(a.get_slice("=", 1))
	await get_tree().create_timer(2.0).timeout
	# (`cb_warm`: first wait for the background warm-up of the cards' shaders, as a player idling on a screen would)
	if "cb_warm" in OS.get_cmdline_user_args():
		var w0 := Time.get_ticks_msec()
		while not Spec.cards_warm_done:
			await get_tree().create_timer(0.5).timeout
		print("CARDBENCH warm-up waited %.1f s" % ((Time.get_ticks_msec() - w0) / 1000.0))
	if "cb_fonts" in OS.get_cmdline_user_args():
		# (a test: the letters of the game's fonts at every size, drawn once, all but unseen)
		var lay := CanvasLayer.new()
		add_child(lay)
		var txt := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 .,:;!?'-·%×()/"
		for f: Font in [UI.display, UI.body, UI.body_bold]:
			for sz in range(8, 41):
				var l := Label.new()
				l.text = txt
				l.add_theme_font_override("font", f)
				l.add_theme_font_size_override("font_size", sz)
				l.modulate = Color(1, 1, 1, 0.004)
				lay.add_child(l)
		await RenderingServer.frame_post_draw
		lay.queue_free()
		await get_tree().create_timer(0.5).timeout
	var list: Array = Save.d.coll.filter(func(c: Dictionary) -> bool: return c.get("fx_list", false) or "cb_all" in OS.get_cmdline_user_args())
	print("CARDBENCH cards ", list.size())
	var rows: Array = []
	for i in list.size():
		if only >= 0 and i != only: continue
		var s: Dictionary = list[i]
		_frames.clear()
		_open_at = Time.get_ticks_usec()
		_rec = true
		museum.call("_open_stone", s)
		# (`cb_nofx`: the card without its effect's layers — what is left is the card and the stone; the difference is
		# what the effect costs)
		if "cb_nofx" in OS.get_cmdline_user_args():
			await get_tree().process_frame
			for sv in get_tree().root.find_children("*", "SubViewportContainer", true, false) + get_tree().root.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is SpecView):
				if not sv is SpecView: continue
				for cn in (sv as Node).get_signal_connection_list("built"):
					(sv as Node).disconnect("built", cn.callable)
		await get_tree().create_timer(hold).timeout
		_rec = false
		if "cb_layers" in OS.get_cmdline_user_args(): await _layers(String(Admin.fx_of(s)))
		var r := _sum(s, hold)
		for sv in get_tree().root.find_children("*", "Control", true, false):
			if sv is SpecView: r += " | lively %s" % str(sv.get("_lively"))
		rows.append(r)
		print("CARDBENCH ", r)
		Ov.close()
		await get_tree().create_timer(1.5).timeout
	print("CARDBENCH done")
	get_tree().quit()

## (`cb_layers`) what each layer of the open card costs the GPU: every visible CanvasItem with a shader of its own,
## hidden for a moment, and the frame's GPU time with and without it; a SubViewport — its updates stopped
func _gpu_avg(n: int) -> float:
	for k in 4: await RenderingServer.frame_post_draw
	var sum := 0.0
	for k in n:
		await RenderingServer.frame_post_draw
		var vps: Array = [get_tree().root] + get_tree().root.find_children("*", "SubViewport", true, false)
		for v: Viewport in vps:
			var rid := v.get_viewport_rid()
			if not _measured.has(rid):
				_measured[rid] = true
				RenderingServer.viewport_set_measure_render_time(rid, true)
			sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return sum / n

func _layers(fx: String) -> void:
	var root: Node = get_tree().root.get_node_or_null("Ov")
	if root == null: return
	var items: Array = []
	for n in root.find_children("*", "", true, false):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and (n as CanvasItem).material is ShaderMaterial:
			var sh := ((n as CanvasItem).material as ShaderMaterial).shader
			if sh and not sh.resource_path.ends_with("plain.gdshader"): items.append(n)
		elif n is SubViewport and (n as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
			items.append(n)
	var rows: Array = []
	for n: Node in items:
		if not is_instance_valid(n): continue
		var base := await _gpu_avg(30)
		var what := ""
		if n is SubViewport:
			var was := (n as SubViewport).render_target_update_mode
			(n as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
			var off := await _gpu_avg(30)
			if is_instance_valid(n): (n as SubViewport).render_target_update_mode = was
			what = "viewport %s %s" % [n.name, str((n as SubViewport).size)]
			rows.append([base - off, what])
		else:
			var ci := n as CanvasItem
			ci.visible = false
			var off := await _gpu_avg(30)
			if is_instance_valid(ci): ci.visible = true
			what = "%s %s" % [(ci.material as ShaderMaterial).shader.resource_path.get_file(), str(ci.get("size")) if "size" in ci else ""]
			rows.append([base - off, what])
	rows.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	for r: Array in rows.slice(0, 8):
		print("CARDBENCH   layer %-10s %+.2f ms  %s" % [fx, float(r[0]), r[1]])

## frame ms = logic + draw (the gap between frames on a desktop is vsync — left out)
func _sum(s: Dictionary, hold: float) -> String:
	var worst := 0.0
	var wl := 0.0
	var wd := 0.0
	var wt := 0.0
	var big := 0      # frames over 50 ms
	var hitch_ms := 0.0
	var sl := 0.0
	var sd := 0.0
	var sn := 0
	var sg := 0.0
	var nv := 0
	for f: Array in _frames:
		var ms: float = f[2] + f[3]
		if ms > worst:
			worst = ms
			wl = f[2]
			wd = f[3]
			wt = f[0]
		if ms > 50.0:
			if "cb_slow" in OS.get_cmdline_user_args(): print("CARDBENCH   slow %.2f s: logic %.0f draw %.0f | own-process..render %.0f, TIME_PROCESS %.0f, physics %.0f" % [f[0], f[2], f[3], f[5], f[6], f[7]])
			big += 1
			hitch_ms += ms
		if f[0] > hold - 3.0:
			sl += f[5]
			sd += f[3]
			sg += f[1]
			nv = maxi(nv, f[4])
			sn += 1
	# (`cb_trace`) the GPU and the frame, every half second of the hold: how a card's load moves with its own clock
	if "cb_trace" in OS.get_cmdline_user_args():
		var bins := {}
		for f: Array in _frames:
			var b := int(float(f[0]) * 2.0)
			if not bins.has(b): bins[b] = [0.0, 0.0, 0.0, 0]
			bins[b][0] += float(f[1])
			bins[b][1] += float(f[2]) + float(f[3])
			bins[b][2] = maxf(bins[b][2], float(f[2]) + float(f[3]))
			bins[b][3] += 1
		var keys := bins.keys()
		keys.sort()
		for b: int in keys:
			var v: Array = bins[b]
			print("CARDBENCH   t %4.1f  gpu %5.2f ms  frame %5.1f ms (worst %4.0f)" % [b * 0.5, v[0] / v[3], v[1] / v[3], v[2]])
	return "%-18s worst %5.0f ms (logic %4.0f, draw %4.0f) at %.1f s | >50ms: %d frames, %5.0f ms | steady logic %.2f draw %.2f gpu %.2f ms, %d viewports" % [
		String(Admin.fx_of(s)), worst, wl, wd, wt, big, hitch_ms, sl / maxi(sn, 1), sd / maxi(sn, 1), sg / maxi(sn, 1), nv]
