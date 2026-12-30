# Move the real controls, retaining their hit areas and text. LegendStage's
# Pose saves the live container layout and restores it, even on early exit.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
enum { CELL, PRICE, CHIP, BUTTON }

class Item:
	var node: Control
	var kind: int
	var at: Vector2
	var light := 0.0
	var sweep := 0.0
	var ping := -10.0


var _items: Array[Item] = []
var keys: Array[Item] = []
var _size := Vector2.ZERO


func _watch(node: Control, kind: int) -> void:
	var item := Item.new()
	item.node = node
	item.kind = kind
	_items.append(item)
	if kind == BUTTON:
		keys.append(item)


func setup(stage: Stage) -> void:
	var row := stage.price.get_parent().get_parent()
	for cell in row.get_children():
		if cell is VBoxContainer:
			_watch(cell,PRICE if cell == stage.price.get_parent() else CELL)
	for label: Label in stage.box.find_children("*","Label",true,false):
		if label.has_meta("chip") and label.is_visible_in_tree() and not label.is_queued_for_deletion():
			_watch(label,CHIP)
	for button in stage.buttons:
		if button.is_visible_in_tree() and button.has_meta("find_kind"):
			_watch(button,BUTTON)


func _measure(stage: Stage) -> void:
	for item in _items:
		if is_instance_valid(item.node):
			stage.release(item.node)
			item.at = stage.point(item.node)
	_size = stage.info.size


func catch_button(x: float, when: float) -> void:
	var distance := INF
	var nearest: Item
	for item in keys:
		var dx := absf(item.at.x-x)
		if dx < distance and is_instance_valid(item.node):
			nearest = item
			distance = dx
	if nearest:
		nearest.ping = when


func button_top(stage: Stage) -> float:
	for item in keys:
		if is_instance_valid(item.node):
			return item.at.y - item.node.size.y*0.5 + 3.0
	return stage.card.size.y-18.0


func respond(stage: Stage, hits: PackedVector4Array, surge: Vector4, course: Vector4, fire: float) -> void:
	if _size != stage.info.size:
		_measure(stage)
	var now := stage.seconds
	if fire > 0.001:
		stage.pose(stage.title_label, Vector2(0,-1.34*fire), Vector2(1.0+0.013*fire,1.0), 0.0,
			Color.WHITE.lerp(Color(1.46,0.64,0.34),fire))
	else:
		stage.release(stage.title_label)
	for item in _items:
		if not is_instance_valid(item.node):
			continue
		var p := item.at
		var y := p.y-stage.rim
		var bottom := item.kind == BUTTON
		var chip := item.kind == CHIP
		var price := item.kind == PRICE
		var heat := 0.0
		var kick := 0.0
		var lean := 0.0
		var progress := 0.0
		for mark in hits:
			var t := now-mark.y
			if mark.z<0.1 or t>3.64:
				continue
			# The panel conducts fastest across the lip. The long, heavy
			# spills can also reach the bar of a badge or the button below.
			var dx := p.x-mark.x
			var reach := mark.z*(2.31+3.69*mark.w)
			var strength := smoothstep(1.8,11.8,mark.z)
			var k := 1.0-smoothstep(3.0,41.0+mark.z*5.7+item.node.size.x*0.28,absf(dx))
			var lag := absf(dx)/309.0 + maxf(0.0,y-18.0)/169.0
			var pass_t := t-lag
			var transfer := k*(0.39+0.61*strength)*(1.0-smoothstep(reach+14.0,reach+95.0,y))
			if bottom:
				transfer = maxf(transfer, k*strength*(0.23+0.39*mark.w))
			var energy := transfer*Stage.pulse(pass_t,0.0,0.23,0.46,1.24+strength)
			if energy > heat:
				heat = energy
				progress = smoothstep(0.0,1.23,pass_t)
				lean = clampf(dx/67.0,-1.0,1.0)
			if pass_t>0.0:
				kick += sin(pass_t*17.0)*exp(-4.3*pass_t)*transfer
		var load_k := 0.0
		var weight := 0.0
		if surge.x>0.0:
			var dx := p.x-course.x
			var side := signf(dx)
			var arrive := absf(dx)/((154.0+29.0*surge.z*side)*surge.w)
			var hot_side := 0.5+0.5*surge.z*signf(p.x-stage.width*0.5)
			var lag := arrive*0.72+maxf(0.0,y-19.0)*0.0071
			if bottom:
				lag = 1.98-0.48*hot_side
			var local := surge.x-lag
			var temp := Stage.pulse(local,-0.03,0.49,surge.y-0.56,surge.y+1.57)
			heat = maxf(heat,temp*(0.82+0.18*hot_side))
			progress = smoothstep(0.0,1.12,local)
			var inner := 1.0-smoothstep(0.0,137.0,absf(dx))
			weight = Stage.pulse(surge.x,0.0,0.26,surge.y+1.14,surge.y+3.51)
			load_k = weight*(0.48+0.52*inner)*surge.w
			if bottom:
				load_k = temp*(0.56+0.44*hot_side)
			lean = clampf(dx/103.0,-1.0,1.0)
			var wave := maxf(0.0,surge.x-absf(dx)*0.0014)
			kick += 1.89*sin(wave*18.5)*exp(-4.35*wave)
		if bottom and now-item.ping<1.6:
			var t := now-item.ping
			var strike := Stage.pulse(t,0.0,0.063,0.22,1.26)
			heat = maxf(heat,strike)
			kick += sin(t*18.4)*exp(-4.9*t)*1.76
			progress = smoothstep(0.0,0.89,t)
		item.light = heat
		item.sweep = progress
		if maxf(maxf(heat,absf(kick)),load_k)<0.002:
			stage.release(item.node)
			if price:
				stage.release(stage.price)
			continue
		var offset := Vector2(0,load_k*9.7-heat*1.7+3.2*kick)
		var tilt := -lean*(heat*0.057+0.031*load_k)
		var factor := Vector2(1.0+heat*0.029,1.0+0.035*heat-0.035*kick)
		var hot := Color(1.88,0.78,0.42)
		if bottom:
			var side := signf(p.x-stage.width*0.5)
			offset = Vector2(-1.41*side*heat,-load_k*3.1+heat*1.86+3.58*kick)
			tilt = side*(heat*0.039+load_k*0.022)
			factor = Vector2(1.0-0.03*heat,1.0-0.054*kick)
			hot = Color(1.56,0.78,0.52)
		elif chip:
			offset = Vector2(-lean*heat*2.7,load_k*4.63-heat*2.11+kick*3.27)
			tilt *= 1.24
			factor = Vector2.ONE*(1.0+heat*0.069)
		elif price:
			var pulse := maxf(0.0,kick)
			stage.pose(stage.price, Vector2(0,1.16*pulse), Vector2.ONE*(1.0+0.14*heat+0.064*pulse), 0.0,
				Color.WHITE.lerp(Color(1.0,1.41,1.76),heat))
		stage.pose(item.node,offset,factor,tilt,Color.WHITE.lerp(hot,heat))
