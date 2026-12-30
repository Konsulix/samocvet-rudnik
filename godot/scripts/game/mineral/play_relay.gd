extends Node3D
# A board clear and a visible detonation are different instants. Preserve the
# body between them, then hand it to the projectile, blast or ring animation.
const RINGS=preload("res://scripts/game/mineral/resonance_rings.gd")
var b
var hits={}

func clear()->void:
	for item in hits.values():
		if item.gyro:
			item.gyro.hide()
			item.gyro.queue_free()
	hits.clear()

func prepare(offset:float)->void:
	var step=b.step_data
	var effect=b.effect
	if effect in [b.solo,b.sphere]:return
	for e in step.trace:
		if e.type!="clear" or e.sp=="":continue
		var cell=e.r*b.C+e.c
		if not b.pieces3d.has(cell) or hits.has(cell):continue
		if step.paired and cell in [b.pair.x,b.pair.y]:continue
		if cell==step.slot and b.arrangement[cell]!="o":continue
		var at=offset+e.t*.001
		hits[cell]={kind=b.arrangement[cell],at=at,launch=at+.07,gyro=null,
			lock=at+.205,finish=at+.56,theme=Color("#bdeaff"),targets={}}
	# The model can target the same stone from several orbs or a faster
	# shock front. Only the first successful clear owns its fragments.
	var claimed={}
	for e in step.trace:
		if e.type!="zap":continue
		var from=e.r*b.C+e.c
		if not hits.has(from):continue
		var item=hits[from]
		var i=e.tr*b.C+e.tc
		item.theme=effect.PALETTE[b.ids[i]]
		var at=offset+e.t*.001+.15
		if claimed.has(i) or effect.conversions.has(i):continue
		if absf(effect.marks.get(i,-1.)-at)>.001:continue
		claimed[i]=true
		item.targets[i]=at
		item.finish=maxf(item.finish,at+.405)
	for cell in hits:
		var item=hits[cell]
		if item.kind!="o":continue
		item.gyro=make_orb(cell,item)
		effect.end_time=maxf(effect.end_time,item.finish+.40)

func make_orb(cell:int,item:Dictionary):
	var g=RINGS.new()
	add_child(g)
	g.add_child(g.cuts)
	g.add_child(g.debris)
	g.b=b
	g.start=cell
	g.head=b.pieces3d[cell]
	g.frame=g.head.transform
	g.theme=item.theme
	g.origin=g.point(cell)
	g.hoops=[g.head.find_child("OrbitInner*",true,false),g.head.find_child("OrbitOuter*",true,false)]
	var ball=g.head.find_child("Mineral*",true,false)
	g.tint_mat=ball.get_active_material(0).duplicate()
	ball.set_surface_override_material(0,g.tint_mat)
	g.marks=item.targets
	g.debris.prepare(g.theme,{cell:0.},b,g.frame.basis.orthonormalized())
	g.debris.stream(0.,false)
	g.debris.hide()
	# Reuse the primary effect's actual split meshes. The hybrid attraction
	# path is sampled last, so the same stone cannot fly in two directions.
	var n=g.marks.size()
	if n:
		g.debris.dust_field.multimesh.instance_count=n*4*clampi(610/(n*4),4,13)
		for i in g.marks:
			var first=g.chips.size()
			for q in b.effect.chips:
				if q[7]==i:g.chips.append(q)
			g.seed_grains(i,first)
	return g

func sample_at(t:float)->void:
	for cell in hits:
		var item=hits[cell]
		if t<item.at:continue
		if item.gyro:
			sample_orb(item,t)
		elif t<item.launch:
			var u=smoothstep(item.at,item.launch,t)
			var body=b.pieces3d[cell]
			body.show()
			b.under[cell].show()
			body.basis=b.base_pose[cell].scaled(Vector3.ONE*(1.+.21*u))
			if body.has_meta("fire"):
				for mat in body.get_meta("fire").mats:mat.set_shader_parameter("ignition",.45+.55*u)

func sample_orb(item:Dictionary,t:float)->void:
	var g=item.gyro
	if g.initial.is_empty():
		for hoop in g.hoops:g.initial.append(hoop.basis.get_rotation_quaternion())
		g.debris.show()
	var lock=g.LOCK_TIME
	var span=g.BREAK-lock
	g.s=lock*(t-item.at)/(item.lock-item.at)
	if t>=item.lock:g.s=lock+span*(t-item.lock)/(item.finish-item.lock)
	if t>=item.finish:g.s=g.BREAK+t-item.finish
	g.resonator(t)
	# The chips use absolute model time, independent of the rings' windup.
	g.s=t
	g.move_chips()
	for i in item.targets:
		var left=item.targets[i]-t
		if left<=0.:continue
		var pulse=smoothstep(item.at,item.lock,t)*(.65+.35*cos(41.*left))
		var heat=pulse+.7*(1.-smoothstep(.0,.105,left))
		var mat=b.effect.skins[i]
		mat.set_shader_parameter("resonance",g.rgb(g.theme)*heat)
		mat.set_shader_parameter("fracture",heat*.82)
		b.pieces[i].scale*=1.+pulse*.059
		b.pieces[i].rotation.z+=sin(t*103.)*pulse*.064

func draw_marks(layer:Control,shine:Texture2D,t:float)->void:
	for cell in hits:
		var item=hits[cell]
		var g=item.gyro
		if not g or t<item.at:continue
		var center=b.pixel(cell)-Vector2(0.,g.lift*b.TS)
		var hue=item.theme.lerp(Color.WHITE,.43)
		var power=exp(-pow((t-item.lock)/.06,2.))+.84*exp(-pow((t-item.finish)/.057,2.))
		layer.draw_texture_rect(shine,Rect2(center-Vector2.ONE*52,Vector2.ONE*104),false,Color(hue,.56*power))
		for p in g.glints:
			var pos=p[0]*b.TS
			layer.draw_line(pos-p[1].limit_length(.16)*b.TS,pos,Color(hue,.56*p[2]),.87,true)
