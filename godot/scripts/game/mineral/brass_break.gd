extends Node3D
# Rebuild the bevelled brass section of the GLB in the common release plane.
# Unequal, matching breaks keep each hoop recognisable as a pair.
const SURFACE=preload("res://scripts/game/mineral/brass_break.gdshader")
const SCALE_AT_BREAK=.548
var parts=[]
var section=[]

func _ready()->void:
	for j in 4:
		var quadrant=Vector2.RIGHT.rotated(PI*.25+PI*.5*j).sign()
		for h in 4:
			var corner=Vector2.RIGHT.rotated(PI*.5*j+PI*h/6.)
			section.append([quadrant*Vector2(.029,.063)+.012*corner,corner])
	for hoop in 2:
		var seam=[.32,.82][hoop]
		var opposite=seam+PI+[-.19,.28][hoop]
		build_arc(hoop,seam,opposite)
		build_arc(hoop,opposite,seam+TAU)

func put(st:SurfaceTool,v:Array)->void:
	st.set_normal(v[1])
	st.set_uv(v[2])
	st.add_vertex(v[0])

func triangle(st:SurfaceTool,a:Array,b:Array,c:Array)->void:
	var cross:Vector3=(b[0]-a[0]).cross(c[0]-a[0])
	put(st,a)
	if cross.dot(a[1])>0.:
		put(st,c)
		put(st,b)
	else:
		put(st,b)
		put(st,c)

func build_arc(hoop:int,lo:float,hi:float)->void:
	var radius=[.882,1.022][hoop]
	var mid=(lo+hi)*.5
	var dir=Vector3(cos(mid),sin(mid),0.)
	# Pivot at the centre of mass of the arc, not its outer rim.
	var centroid=dir*radius*sin((hi-lo)*.5)/((hi-lo)*.5)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev=[]
	var steps=ceili((hi-lo)*19.)
	for j in steps+1:
		var u=float(j)/steps
		var angle=lerpf(lo,hi,u)
		var row=[]
		for h in section.size():
			var xy:Vector2=section[h][0]
			var n:Vector2=section[h][1]
			var shear=.36*xy.y+.33*xy.x+.008*sin(76.*xy.y+21.*xy.x)
			var a=angle+shear*exp(-minf(u,1.-u)*56.)
			var radial=Vector3(cos(a),sin(a),0.)
			var point=radial*(radius+xy.x)+Vector3.BACK*xy.y-centroid
			row.append([point,radial*n.x+Vector3.BACK*n.y,Vector2(u,float(h)/16.)])
		for h in row.size():
			var next=(h+1)%row.size()
			if j>0:
				triangle(st,prev[h],row[h],row[next])
				triangle(st,prev[h],row[next],prev[next])
			if j==0 or j==steps:
				var normal=Vector3(-sin(angle),cos(angle),0.)*(-1. if j==0 else 1.)
				var end=Vector3(cos(angle),sin(angle),0.)*radius-centroid
				triangle(st,[end,normal,Vector2(u,2.)],[row[h][0],normal,Vector2(u,2.1)],[row[next][0],normal,Vector2(u,2.2)])
		prev=row
	var node=MeshInstance3D.new()
	add_child(node)
	node.mesh=st.commit()
	node.material_override=ShaderMaterial.new()
	node.material_override.shader=SURFACE
	parts.append([node,centroid,dir])

func sample_at(age:float,center:Vector3,release:Basis)->void:
	for j in parts.size():
		var q=parts[j]
		var node:MeshInstance3D=q[0]
		var delay=[.013,.018,0.,.004][j]
		var t=maxf(0.,age-delay)
		var duration=[.263,.29,.327,.302][j]
		node.visible=t<duration
		if not node.visible:continue
		var dir:Vector3=release*q[2]
		var tangent=release.z.cross(dir)
		var offset=t/(1.+3.8*t)
		var velocity=dir*[1.69,1.47,3.55,3.22][j]+tangent*[.35,-.18,.25,-.61][j]
		var rise=[.68,.46,1.08,.82][j]
		var pos=center+release*q[1]*SCALE_AT_BREAK+velocity*offset+Vector3(0.,-4.1*t*t,rise*t-5.8*t*t)
		var axis=(tangent+dir*[.51,-.61,-.36,.41][j]+release.z*[.49,-.41,-.3,.46][j]).normalized()
		var turn=Basis(axis,offset*[5.2,-5.7,-4.9,5.1][j])
		node.transform=Transform3D((turn*release).scaled(Vector3.ONE*SCALE_AT_BREAK),pos)
		node.material_override.set_shader_parameter("time_after",t)
		node.material_override.set_shader_parameter("opacity",1.-smoothstep(duration*.41,duration,t))
