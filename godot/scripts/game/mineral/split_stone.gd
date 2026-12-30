extends Node3D
var cols:=8
# Split a convex mineral with two planes. Keep and seal both halves of each cut.
const CORE=preload("res://scripts/game/mineral/split_core.gdshader")
const EPS:=.00001
const DELAY:=.093
var cuts:Array=[]
var planes:Array=[]
var bits:Array[Dictionary]=[]
var pool:Array[MeshInstance3D]=[]
var lifetime:=0.
var fx:=RandomNumberGenerator.new()

func clip(solid:Array,plane:Vector4,sign_k:float)->Array:
	var result:=[]
	var border:=PackedVector3Array()
	var normal:=Vector3(plane.x,plane.y,plane.z)
	for face in solid:
		var polygon:PackedVector3Array=face.pts
		var left:=PackedVector3Array()
		for i in polygon.size():
			var a:=polygon[i]
			var b:=polygon[(i+1)%polygon.size()]
			var da:=(normal.dot(a)+plane.w)*sign_k
			var db:=(normal.dot(b)+plane.w)*sign_k
			if da>=0.:left.append(a)
			if (da<0.)!=(db<0.):
				var cut:=a.lerp(b,da/(da-db))
				left.append(cut)
				var exists:=false
				for v in border:
					if v.distance_squared_to(cut)<EPS*EPS:
						exists=true
						break
				if not exists:border.append(cut)
		if left.size()>=3:result.append({pts=left,n=face.n,inside=face.inside})
	if border.size()>=3:
		var centre:=Vector3.ZERO
		for v in border:centre+=v
		centre/=border.size()
		var x:=(border[0]-centre).normalized()
		var y:=normal.cross(x)
		var sorted:=Array(border)
		sorted.sort_custom(func(a:Vector3,b:Vector3):
			return atan2((a-centre).dot(y),(a-centre).dot(x))<atan2((b-centre).dot(y),(b-centre).dot(x)))
		result.append({pts=PackedVector3Array(sorted),n=-normal*sign_k,inside=true})
	return result

func fragment(faces:Array,mat:ShaderMaterial)->Dictionary:
	var midpoint:=Vector3.ZERO
	var count:=0
	for face in faces:
		for v in face.pts:
			midpoint+=v
			count+=1
	assert(count>0)
	midpoint/=count
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var volume:=0.
	for face in faces:
		var pts:PackedVector3Array=face.pts
		var n:Vector3=face.n
		for j in range(1,pts.size()-1):
			var a:=pts[0]
			var b:=pts[j]
			var c:=pts[j+1]
			var cross:=(b-a).cross(c-a)
			if cross.length_squared()<.00000000001:continue
			volume+=absf((a-midpoint).dot(cross))/6.
			for v in ([a,c,b] if cross.dot(n)>0. else [a,b,c]):
				st.set_uv(Vector2(.5+v.x/1.15,.5-v.y/1.15))
				st.set_uv2(Vector2(float(face.inside),v.z))
				st.set_normal(n)
				st.add_vertex(v-midpoint)
	st.set_material(mat)
	return {mesh=st.commit(),offset=midpoint,volume=volume}

func prepare(kit:RefCounted,palette:Array)->void:
	for k in 6:
		var mat:=ShaderMaterial.new()
		mat.shader=CORE
		mat.set_shader_parameter("paint",kit.originals[k])
		var tone:Color=palette[k]
		mat.set_shader_parameter("body",Vector3(tone.r,tone.g,tone.b))
		var data:Array=kit.meshes[k].surface_get_arrays(0)
		var pts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var faces:=[]
		var first:=0
		while first<pts.size():
			var n:=normals[first]
			var start:=first
			while first<pts.size() and normals[first].is_equal_approx(n):first+=1
			faces.append({pts=pts.slice(start,first),n=n,inside=false})
		for variant in 3:
			var angle:=.48+sin(k*4.18)*.31+variant*.86
			var a:=Vector4(cos(angle),sin(angle),-.22+.23*variant,.028-.017*variant)
			var b:=Vector4(-sin(angle+.32-variant*.22-variant*.22),cos(angle+.32),.34-.24*variant,-.037+.044*variant)
			planes.append([a,b])
			var parts:=[]
			var volume:=0.
			for side in [-1.,1.]:
				var half:=clip(faces,a,side)
				for other in [-1.,1.]:
					var f:=fragment(clip(half,b,other),mat)
					assert(f.volume>.0001)
					parts.append(f)
					volume+=f.volume
			for f in parts:f.mass=clampf(f.volume*4./volume,.48,1.66)
			cuts.append(parts)

func pattern(i:int,k:int)->int:
	return k*3+((i%cols)+2*(i/cols)+k)%3

func clear()->void:
	for b in bits:b.node.hide()
	bits.clear()

func burst(cells:Array[int],types:Array[int],at:Vector2,big:bool,sequence:int,gain:float)->void:
	clear()
	fx.seed=sequence
	lifetime=.0
	for i in cells:
		var loc:=Vector2(i%cols+.5,i/cols+.5)
		var ray:=(loc-at).normalized()*Vector2(1,-1)
		var origin:=Vector3(loc.x-4.,4.5-loc.y,0.)
		for f in cuts[pattern(i,types[i])]:
			if pool.size()==bits.size():
				var obj:=MeshInstance3D.new()
				obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(obj)
				pool.append(obj)
			var node:=pool[bits.size()]
			node.mesh=f.mesh
			node.hide()
			var p:Vector3=f.offset
			var axis:=Vector2(p.x,p.y).normalized().rotated(fx.randf_range(-.15,.15))
			var force:=fx.randf_range(.8,1.16)/sqrt(float(f.mass))
			var dir:=axis*force*(1.02+1.36*gain)+(ray*1.94 if big else Vector2.ZERO)
			var speed:=Vector2(dir.x,dir.y+.47)
			var lift:float=fx.randf_range(1.7,2.1)*force+gain*(3.25 if big else 1.15)
			var omega:=Vector3(-axis.y,axis.x,fx.randf_range(-.67,.67))*force*(3.65+gain*2.6)
			var stop:=fx.randf_range(.26,.33)+(.18 if big else .04*gain)
			bits.append({node=node,base=origin+p,speed=speed,lift=lift,omega=omega,life=stop})
			lifetime=maxf(lifetime,stop+DELAY)

func simulate(age:float)->void:
	if age>=lifetime:
		clear()
		return
	var t:=age-DELAY
	for b in bits:
		var node:MeshInstance3D=b.node
		node.visible=t>=0. and t<b.life
		if not node.visible:continue
		# The first floor strike loses horizontal momentum and most of its spin.
		var hit:float=b.lift/17.
		var after:=maxf(0.,t-hit)
		var flight:=minf(t,hit)
		var hop:=maxf(0.,after*(.26*b.lift-17.*after))
		var z:float=flight*(b.lift-17.*flight)+hop
		var path:float=flight+.032*(1.-exp(-after*26.))
		var p:Vector3=b.base+Vector3(b.speed.x*path,b.speed.y*path-6.*path*path+z*.15,z)
		p.x=clampf(p.x,-3.91,3.91)
		p.y=clampf(p.y,-4.41,4.41)
		var gone:=smoothstep(b.life*.50,b.life,t)
		node.scale=Vector3.ONE*maxf(.001,(1.-gone)*(1.+z*.13))
		node.position=p
		node.rotation=b.omega*path
