# cardshot.ps1 legend_meter ... 1170x2532 attaches just the meter.
# Same code path on a real effect, only when that test size is requested.
extends Node

const TARGET := "winsize=1170x2532"
const PERIOD := 10.0
# TIME_PROCESS can keep a single startup peak across many frames. Always
# publish the first ten seconds too, including every individual slow frame.
const SETTLE := 2.1
var _tag: String
var _age := 0.0
var _then := 0
var _attached := 0
var _opening := SampleWindow.new()
var _running := SampleWindow.new()
var _work := 0
var _pipelines := Vector4i(-1, -1, -1, -1)


class SampleWindow:
	var n := 0
	var duration := 0.0
	var total := 0.0
	var worst := 0.0
	var worst_delta := 0.0
	var worst_wall := 0.0
	var slow := 0
	var usec := 0
	var peak := 0

	func record(delta: float, cpu: float, step: float, work: int) -> void:
		n += 1
		duration += delta
		total += cpu
		worst = maxf(cpu, worst)
		worst_delta = maxf(delta, worst_delta)
		worst_wall = maxf(step, worst_wall)
		usec += work
		peak = maxi(peak, work)
		if delta > 0.05 or step > 0.05:
			slow += 1

	func summary() -> String:
		return "%.3fs n=%d process_avg=%.3f process_max=%.3f dt_avg=%.3f dt_max=%.3f wall_max=%.3f over50=%d fx_avg=%.3f fx_max=%.3f ms" % [
			duration, n, 1000 * total / n, 1000 * worst, 1000 * duration / n,
			1000 * worst_delta, 1000 * worst_wall, slow, usec * 0.001 / n, peak * 0.001]


static func attach(ctx: Dictionary) -> void:
	begin(ctx, "off")


static func begin(ctx: Dictionary, label: String) -> Node:
	if label != "off" and not OS.get_cmdline_user_args().has(TARGET):
		return null
	var meter: Node = load("res://scripts/astra/card_legend_meter.gd").new()
	meter._tag = label
	meter._attached = Time.get_ticks_usec()
	(ctx.card as Control).add_child(meter)
	print("[astra.legend] %s attached %d ms" % [label, Time.get_ticks_msec()])
	return meter


func account(start_usec: int) -> void:
	if is_processing():
		_work += Time.get_ticks_usec() - start_usec


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if not _then:
		print("[astra.legend] %s first dt=%.3f since_attach=%.3f ms" % [_tag, delta*1000, (now-_attached)*0.001])
		_then = now
		_work = 0
		return
	var step := (now - _then) * 0.000001
	_then = now
	var cpu := Performance.get_monitor(Performance.TIME_PROCESS)
	if _age < 1.0 or delta > 0.045:
		var counts := Vector4i(
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)),
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)),
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)))
		if counts != _pipelines:
			print("[astra.legend] %s frame=%d pipelines (canvas,mesh,surface,draw)=" % [_tag, _opening.n], counts)
			_pipelines = counts
	if (delta > 0.045 or step > 0.045) and _opening.slow < 10:
		print("[astra.legend] %s t=%.3f frame=%d dt=%.3f wall=%.3f fx=%.3f ms" % [
			_tag, _age, _opening.n, delta * 1000, step * 1000, _work * 0.001])
	if _age < PERIOD:
		_opening.record(delta, cpu, step, _work)
		if _age + delta >= PERIOD:
			print("[astra.legend] %s %s opening " % [_tag, get_window().size], _opening.summary())
	if _age >= SETTLE:
		_running.record(delta, cpu, step, _work)
		if _running.duration >= PERIOD:
			print("[astra.legend] %s %s running " % [_tag, get_window().size], _running.summary())
			set_process(false)
	_age += delta
	_work = 0
