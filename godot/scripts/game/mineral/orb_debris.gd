extends Node3D
# The two cut brass bands and the small angular crystals share one light rig.
const SKIN=preload("res://scripts/game/mineral/orb_debris.gdshader")
const PLANE=Vector3(.32,.43,.84)
var brass=ShaderMaterial.new()
var mineral=ShaderMaterial.new()
var spray=MultiMeshInstance3D.new()
var dust_field=MultiMeshInstance3D.new()
var bands=[]
var broken_rings:Node3D
var split_frame:Basis
var specks=[]
var total=0

func batch(node:MultiMeshInstance3D)->void:
	add_child(node)
	var group=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	var crystal=SphereMesh.new()
	crystal.radial_segments=5
	crystal.rings=1
	crystal.radius=.62
	crystal.height=1.84
	group.mesh=crystal
	node.multimesh=group
	node.material_override=mineral
	node.custom_aabb=AABB(Vector3(-7,-7,-4),Vector3(14,14,9))

func _ready()->void:
	brass.shader=SKIN
	brass.set_shader_parameter("brass",true)
	mineral.shader=SKIN
	batch(spray)
	batch(dust_field)
	spray.multimesh.instance_count=22
	for hoop in 2:
		var radius=[.882,1.022][hoop]
		var count=5+hoop
		for j in count:
			var theta=TAU*(j+.41*hoop)/count
			var dir=Vector3(cos(theta),sin(theta),0.)
			var part=MeshInstance3D.new()
			add_child(part)
			part.material_override=brass
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var rows=[]
			for step in 13:
				var a=theta+TAU*(step/12.-.5)/count
				var offset=Vector3(cos(a),sin(a),0.)
				var ring=[]
				for corner in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
					ring.append(offset*(radius+.041*corner.x)+Vector3.BACK*corner.y*.075-dir*radius)
				rows.append(ring)
			for k in 12:
				for side in 4:
					var nxt=(side+1)%4
					quad(st,rows[k][side],rows[k+1][side],rows[k+1][nxt],rows[k][nxt])
			for k in [0,12]:quad(st,rows[k][0],rows[k][1],rows[k][2],rows[k][3])
			part.mesh=st.commit()
			bands.append([part,dir,radius,theta])
	hide()

func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	st.set_normal((b-a).cross(c-a).normalized())
	for p in [a,b,c,a,c,d]:st.add_vertex(p)

func prepare(theme:Color,marks:Dictionary,lab,pose:Basis)->void:
	mineral.set_shader_parameter("tint",theme)
	split_frame=pose*Basis(Quaternion(Vector3.BACK,PLANE.normalized()))
	specks.clear()
	var rand=RandomNumberGenerator.new()
	rand.seed=53411
	var per_item=clampi(705/marks.size(),16,48)
	for cell in marks:
		for j in per_item:
			var angle=rand.randf()*TAU
			var base=lab.spot(cell)+Vector3(cos(angle),sin(angle),.1)*sqrt(rand.randf())*.31
			specks.append([base,marks[cell]+rand.randf()*.053,rand.randf_range(.27,.415),angle,rand.randf_range(.031,.107)])
	dust_field.multimesh.instance_count=specks.size()
	show()

func crystal(axis:Vector3,angle:float,p:Vector3,s:float)->Transform3D:
	return Transform3D(Basis(axis,angle).scaled(Vector3.ONE*maxf(.0001,s)),p)

func stream(time:float,on:bool)->void:
	dust_field.visible=on
	if not on:return
	var group=dust_field.multimesh
	total=0
	for q in specks:
		var u:float=(time-q[1])/q[2]
		if u<0. or u>=1.:continue
		var phi=q[3]+u*4.2
		var spiral=Vector3(cos(phi)*.33,sin(phi)*.18,.24*sin(phi))
		var p=q[0]+Vector3(.41*u*u,1.24*u,.53*u)+spiral*sin(PI*u)
		var size=q[4]*(1.-smoothstep(.21,1.,u))
		var tr=crystal(Vector3(.5,.4,.7).normalized(),phi+u*5.,p,size)
		tr.basis=Basis(Vector3.BACK,.29+cos(phi)*.34).scaled(Vector3(.73,1.58,.85))*tr.basis
		group.set_instance_transform(total,tr)
		total+=1
	group.visible_instance_count=total

func finale(age:float,center:Vector3,metal:bool)->void:
	var active=age>=0. and age<.397
	spray.visible=active
	if metal and not broken_rings:
		broken_rings=preload("res://scripts/game/mineral/brass_break.gd").new()
		add_child(broken_rings)
	if broken_rings:
		broken_rings.visible=metal and active
		if broken_rings.visible:broken_rings.sample_at(age,center,split_frame)
	for q in bands:
		var part=q[0]
		part.visible=active and not metal
		if not part.visible:continue
		var dir=split_frame*q[1]
		var speed=3.1+sin(q[3]*3.35)
		var travel=age*(speed-2.8*age)
		var size=.55*(1.-smoothstep(.105,.392,age))
		var spin=Basis(Vector3(dir.y,-dir.x,.4).normalized(),age*speed*3.4)
		var pos=center+dir*(q[2]*.55+travel)+Vector3(0.,-3.9*age*age,age*1.52)
		part.transform=Transform3D((spin*split_frame).scaled(Vector3.ONE*maxf(.001,size)),pos)
	if not active:return
	for j in spray.multimesh.instance_count:
		var theta=j*2.39996
		var ray=Vector3(cos(theta),sin(theta),.44)
		var offset=ray*(.092+age*(2.5+sin(theta*9.)*1.32))+Vector3.DOWN*4.*age*age
		var size=(.117+sin(theta*5.)*.037)*(1.-smoothstep(.08,.31,age))
		spray.multimesh.set_instance_transform(j,crystal(ray.normalized(),theta+age*12.,center+offset,size))
