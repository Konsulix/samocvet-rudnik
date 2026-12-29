## Two shells still in the same piece of seabed. XY is the bedding plane
## until the last transform, so the fossil footprints can steer the break.
extends RefCounted

const Countercoil := preload("res://scripts/astra/ammonite_countercoil.gd")
const Whorl := preload("res://scripts/astra/ammonite_whorl.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const CONTACT := 192
const FIELD := 4.8
const SPACING := 0.086
var rng:=RandomNumberGenerator.new()
var stone:=Batch.new()
var strata:=FastNoiseLite.new()
var planes: Array[Plane]=[]
var joints:=PackedVector3Array()
var shadow:=PackedByteArray()
var large: Whorl
var child: Whorl
var turn:=Basis.IDENTITY
var color: int
var thick: float
var offset: Vector2

func _init(sd: int, traits: Dictionary) -> void:
    rng.seed=sd ^ 0x577022
    strata.seed=rng.randi()
    strata.frequency=2.24
    strata.fractal_octaves=4
    color=traits.rock
    thick=rng.randf_range(0.53,0.73)
    offset=Vector2(rng.randf(),rng.randf())
    shadow.resize(CONTACT*CONTACT)
    var angle:=rng.randf_range(-1.38,-0.23)
    if rng.randf()<0.5: angle=-PI-angle
    turn=Basis.from_euler(Vector3(rng.randf_range(-0.49,-0.19),rng.randf_range(-0.29,0.29),angle))
    large=Countercoil.new(sd,traits) if traits.counter else Whorl.new(sd,traits)
    child=Whorl.new(sd ^ 0x3905cd,traits,true)
    var a:=measure(large,0.65 if traits.counter else 1.0)
    var b:=measure(child,rng.randf_range(0.32,0.48))
    var c1:=Vector3(-b.size.x*0.49,0.0,0.077)
    var c2:=Vector3(a.size.x*0.49,rng.randf_range(-0.32,0.32),0.047)
    place(large,c1-Vector3(a.get_center().x,a.get_center().y,0))
    place(child,c2-Vector3(b.get_center().x,b.get_center().y,0))
    large.marks.two_tides=child.marks.mineral
    contact()
    var margin:=rng.randf_range(0.097,0.21)+float(traits.share.open-0.24)*1.32
    var cuts:=rng.randi_range(8,13)
    planes.append(Plane(Vector3.BACK,0.0))
    planes.append(Plane(Vector3.FORWARD,thick))
    for k in 4:
        var q:=Vector2.from_angle(k*PI/2+rng.randf_range(-0.45,0.45))*rng.randf_range(0.087,0.24)
        fracture(Vector3(q.x,q.y,-1),thick+rng.randf_range(0.04,0.22))
    for k in cuts:
        var face:=Vector2.from_angle((k+rng.randf_range(-0.36,0.36))*TAU/cuts)
        var d1:=face.x*c1.x+face.y*c1.y+0.5*Vector2(face.x*a.size.x,face.y*a.size.y).length()
        var d2:=face.x*c2.x+face.y*c2.y+0.5*Vector2(face.x*b.size.x,face.y*b.size.y).length()
        var span:=maxf(d1,d2)+margin+rng.randf_range(-0.092,0.19)
        var slope:=rng.randf_range(-0.21,0.29)
        fracture(Vector3(face.x,face.y,slope),span)
        if rng.randf()<0.83:
            var top:=face.rotated(rng.randf_range(-0.17,0.17))
            fracture(Vector3(top.x,top.y,rng.randf_range(0.75,2.4)),span-rng.randf_range(0.042,0.33))
        var bevel:=face.rotated(rng.randf_range(-0.23,0.23))
        var rise:=rng.randf_range(0.61,1.96)
        fracture(Vector3(bevel.x,bevel.y,-rise),span+rise*thick-rng.randf_range(0.14,0.45))
    for side in planes: break_plane(side)

func measure(body: Whorl, size: float) -> AABB:
    body.whole()
    var flatten:=Basis(Quaternion(body.pose.basis.z,Vector3.BACK))
    var previous:=body.pose.basis
    body.pose.basis=flatten*previous*size
    for mark in body.marks.values():
        mark[0]=flatten*mark[0]*size
        mark[1]=flatten*mark[1]
    var bounds:=AABB()
    var points:=body.pose*body.shell.points
    for p in points: bounds=bounds.expand(p)
    return bounds

func place(body: Whorl, shift: Vector3) -> void:
    body.pose.origin=shift
    var points:=body.pose*body.shell.points
    for j in points.size():
        var p:=points[j]
        var c:=body.shell.dyes[j]
        c.r*=0.28+0.72*smoothstep(-0.036,0.134,p.z)
        body.shell.dyes[j]=c
        if p.z< -0.13: continue
        var x:=int(CONTACT*(0.5+p.x/FIELD))
        var y:=int(CONTACT*(0.5+p.y/FIELD))
        var id:=clampi(x+y*CONTACT,0,shadow.size()-1)
        shadow[id]=maxi(shadow[id],int(251-99*maxf(0,p.z)))
    for key in body.marks:
        var pin: Array=body.marks[key]
        body.marks[key]=[turn*(pin[0]+shift),turn*pin[1]]
    body.pose=Transform3D(turn,Vector3.ZERO)*body.pose

# Two short chamfer passes diffuse a projected contact mask. It stays
# attached through rotation and costs the rock one texture fetch.
func contact() -> void:
    for i in range(CONTACT+1,shadow.size()-CONTACT-1):
        shadow[i]=maxi(shadow[i],maxi(maxi(shadow[i-1],shadow[i-CONTACT])-31,
            maxi(shadow[i-CONTACT-1],shadow[i-CONTACT+1])-44))
    for i in range(shadow.size()-CONTACT-2,CONTACT,-1):
        shadow[i]=maxi(shadow[i],maxi(maxi(shadow[i+1],shadow[i+CONTACT])-31,
            maxi(shadow[i+CONTACT-1],shadow[i+CONTACT+1])-44))

func fracture(n: Vector3, distance: float) -> void:
    planes.append(Plane(n.normalized(),distance/n.length()))

func clip(points: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var hull:=PackedVector3Array()
    var a:=points[-1]
    var da:=limit.distance_to(a)
    for b in points:
        var db:=limit.distance_to(b)
        if (da>0)!=(db>0):
            hull.append(a.lerp(b,da/(da-db)))
        if db<=0: hull.append(b)
        a=b
        da=db
    return hull

# Adjacent faces clip in a different order. Share the actual 3D corner
# and interpolate the edge from the same end on both faces.
func joint(p: Vector3) -> Vector3:
    for q in joints:
        if q.distance_squared_to(p)<0.00000004: return q
    joints.append(p)
    return p

# Independent breaks can run obliquely across the whole underside.
# Use matching samples on both sides of each shared edge, then scatter
# the interior sites of a Delaunay mesh in the plane of that break.
func break_plane(side: Plane) -> void:
    var n:=side.normal
    var u:=n.cross(Vector3.UP if absf(n.y)<0.86 else Vector3.RIGHT).normalized()
    var v:=n.cross(u)
    var c:=n*side.d
    var hull:=PackedVector3Array([c-(u+v)*5,c+(u-v)*5,c+(u+v)*5,c+(v-u)*5])
    for limit in planes:
        if limit==side: continue
        hull=clip(hull,limit)
        if hull.size()<3: return
    var flat:=PackedVector2Array()
    var points:=PackedVector3Array()
    var bounds:=Rect2(Vector2(u.dot(hull[0]),v.dot(hull[0])),Vector2.ZERO)
    for i in hull.size():
        var a:=joint(hull[i])
        var b:=joint(hull[(i+1)%hull.size()])
        if a==b: continue
        var steps:=maxi(1,roundi(a.distance_to(b)/SPACING))
        for j in steps:
            var p:=a.lerp(b,float(j)/steps) if a<b else b.lerp(a,float(steps-j)/steps)
            if j==0: p=a
            var q:=Vector2(u.dot(p),v.dot(p))
            bounds=bounds.expand(q)
            flat.append(q)
            points.append(erode(p))
    var boundary:=flat.duplicate()
    var y:=bounds.position.y
    while y<bounds.end.y:
        var x:=bounds.position.x
        while x<bounds.end.x:
            var q:=Vector2(x,y)+Vector2(rng.randf(),rng.randf())*SPACING*0.89
            x+=SPACING
            if not Geometry2D.is_point_in_polygon(q,boundary): continue
            var close:=false
            for other in boundary:
                if q.distance_squared_to(other)<0.0026:
                    close=true
                    break
            if close: continue
            flat.append(q)
            points.append(erode(c+u*q.x+v*q.y))
        y+=SPACING
    if flat.size()<3: return
    var planar:=flat.duplicate()
    var mid:=bounds.get_center()
    for i in planar.size():
        var delta:=planar[i]-mid
        planar[i]=delta*(1.0-0.007*delta.length_squared())
    var ids:=Geometry2D.triangulate_delaunay(planar)
    var fresh:=0.0 if n.z>0.99 else rng.randf_range(0.61,1.0)
    var shade:=rng.randf_range(0.79,1.0)
    for j in range(0,ids.size(),3):
        var a:=ids[j]
        var b:=ids[j+1]
        var k:=ids[j+2]
        var area:=(flat[b]-flat[a]).cross(flat[k]-flat[a])
        if absf(area)<0.0000005: continue
        var pigment:=Color(fresh,shade,rng.randf_range(0.92,1.0),1)
        var raw:=(points[b]-points[a]).cross(points[k]-points[a])
        var normal:=raw.normalized()*signf(area)
        stone.vertex(points[a],normal,pigment)
        stone.vertex(points[k if area>0 else b],normal,pigment)
        stone.vertex(points[b if area>0 else k],normal,pigment)

func erode(raw: Vector3) -> Vector3:
    # A single spatial displacement field keeps adjoining fracture planes
    # together, even across a stepped bedding seam.
    var p:=raw
    var a:=strata.get_noise_3dv(p*1.21)
    var b:=strata.get_noise_3dv(p*2.7+Vector3.ONE*12.4)
    var f:=strata.get_noise_3dv(p*0.57+Vector3.LEFT*6)
    var back:=smoothstep(0,0.35,-p.z)
    var contact_z:=0.056*a+0.024*b+0.04*f
    var fault:=p.y+0.52*p.x+0.06*a+0.041*f
    var ledge:=floorf(fault*1.67)-fault*1.67+0.5
    var dz:=contact_z*(1.0-0.45*back)+(0.021+0.038*back)*ledge+0.072*f*back
    var shear:=Vector2(p.x,p.y)*smoothstep(0.025,0.0,absf(p.z+0.26+0.12*p.y))
    var d:=Vector3(0.054*a+0.022*b,0.045*b-0.041*f,dz)
    return turn*(p+d-Vector3(shear.x,shear.y,0)*0.024)

func finish(root: Node3D, mat: ShaderMaterial) -> void:
    var image:=Image.create_from_data(CONTACT,CONTACT,false,Image.FORMAT_R8,shadow)
    mat.set_shader_parameter("footprint",ImageTexture.create_from_image(image))
    mat.set_shader_parameter("field",FIELD)
    mat.set_shader_parameter("turn",turn)
    mat.set_shader_parameter("offset",offset)
    mat.set_shader_parameter("ochre",color==1)
    mat.set_shader_parameter("outcrop",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
    stone.finish(root,"Seabed",mat,"base")
