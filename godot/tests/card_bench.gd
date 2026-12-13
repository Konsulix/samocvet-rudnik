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
var _frames: Array = []   # [t since open (s), dt ms, logic ms, draw ms]
var _open_at := 0
var _rec := false
var _measured := {}

func _ready() -> void:
	process_priority = -100000
	RenderingServer.frame_pre_draw.connect(func(): _tp = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_post)
	_run()

func _process(_dt: float) -> void:
	_t0 = Time.get_ticks_usec()

func _post() -> void:
	if not _rec or _t0 == 0: return
	var now := Time.get_ticks_usec()
	# GPU time of every viewport (the screen and the cards' own layers), as the GPU measured it a frame or two ago
	var gpu := 0.0
	var vps: Array = [get_tree().root] + get_tree().root.find_children("*", "SubViewport", true, false)
	for v: Viewport in vps:
		var rid := v.get_viewport_rid()
		if not _measured.has(rid):
			_measured[rid] = true
			RenderingServer.viewport_set_measure_render_time(rid, true)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	_frames.append([(_tp - _open_at) / 1e6, gpu, (_tp - _t0) / 1000.0, (now - _tp) / 1000.0, vps.size()])

func _run() -> void:
	var hold := HOLD
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cb_hold="): hold = float(a.get_slice("=", 1))
		if a.begins_with("cb_only="): only = int(a.get_slice("=", 1))
	await get_tree().create_timer(2.0).timeout
	var list: Array = Save.d.coll.filter(func(c: Dictionary) -> bool: return c.get("fx_list", false))
	print("CARDBENCH cards ", list.size())
	var rows: Array = []
	for i in list.size():
		if only >= 0 and i != only: continue
		var s: Dictionary = list[i]
		_frames.clear()
		_open_at = Time.get_ticks_usec()
		_rec = true
		museum.call("_open_stone", s)
		await get_tree().create_timer(hold).timeout
		_rec = false
		var r := _sum(s, hold)
		rows.append(r)
		print("CARDBENCH ", r)
		Ov.close()
		await get_tree().create_timer(1.5).timeout
	print("CARDBENCH done")
	get_tree().quit()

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
			big += 1
			hitch_ms += ms
		if f[0] > hold - 3.0:
			sl += f[2]
			sd += f[3]
			sg += f[1]
			nv = maxi(nv, f[4])
			sn += 1
	return "%-18s worst %5.0f ms (logic %4.0f, draw %4.0f) at %.1f s | >50ms: %d frames, %5.0f ms | steady logic %.2f draw %.2f gpu %.2f ms, %d viewports" % [
		String(Admin.fx_of(s)), worst, wl, wd, wt, big, hitch_ms, sl / maxi(sn, 1), sd / maxi(sn, 1), sg / maxi(sn, 1), nv]
