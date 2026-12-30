## A sawn fossil. The inner edge of every strip is the next turn's outer
## edge, sampled at the same stations. The septa bow between these edges.
extends "res://scripts/astra/ammonite_whorl.gd"

const PER_TURN := 264
const STEP := TAU/PER_TURN
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Calcite := preload("res://scripts/astra/calcite.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")
const Batch := preload("res://scripts/astra/batch.gd")
var section:=Surface.new()
var crystals:=Batch.new()
var vugs:=RandomNumberGenerator.new()
var pockets: Array[int]=[]
var mineral_at:=1
var across:=22
var twin:=Transform3D.IDENTITY
var outline:=PackedVector3Array()
var rim:=PackedFloat32Array()
var last: int
var width: int
var opposed:=false
var across_join:=Transform3D.IDENTITY
var sealed:=false
var water_at: Vector3
var water_size: float
var irregular:=RandomNumberGenerator.new()
var barren:=0.0
var teeth: Array[Facets]=[]
var large_vug: Vector3
var chief_radius: float
var previous_gap:=0.0
var broken:=0
var empty:=0

func saw(recipe: Dictionary) -> void:
    opposed=recipe.counter
    sealed=recipe.wet
    if recipe.form=="mirror": across=16
    if opposed: across=10 if recipe.form=="mirror" else 16
    irregular.seed=rng.seed ^ 0x5d1a32
    barren=irregular.randf_range(0.011,0.41)+0.21*age
    var hand:=signf(pose.basis.determinant())
    pose.basis=Basis(Vector3.UP,-0.27*hand)*pose.basis
    last=PER_TURN*(5 if speed<0.128 else 4)
    if opposed: last=PER_TURN*4
    width=rng.randi_range(11,17)
    if recipe.spar:
        vugs.seed=rng.seed ^ 0x44086
        pockets=[0]
        if recipe.form=="sawn":
            var geode:=vugs.randi_range(3,8)
            pockets.append_array([geode,geode+1,vugs.randi_range(11,13)])
    for i in last+PER_TURN+1:
        var t:=i*STEP
        var r:=exp(-speed*t)
        var tooth:=cos(TAU*(rib_at(t)+sweep))
        var w:=1.0+girth*(0.979+0.022*tooth+0.014*sin(t*11.4+phase)+0.011*cos(t*46.1)*wear)
        if t<TAU:
            var scar_d:=absf(t-scar+0.021*sin(41.0*t))
            var edge:=1.0-smoothstep(0.09,0.22+age*0.68+0.42*loss,scar_d)
            var notch:=0.66+0.19*sin(t*14.8+phase)+0.15*sin(t*33.1)
            w-=girth*edge*notch*(0.66*loss+0.93*age)*smoothstep(0.0,0.39,t)
        var bevel:=0.009+0.135*(1.0-smoothstep(TAU-0.12,TAU+0.06,t))
        rim.append(r*w)
        outline.append(Vector3(cos(t)*r*w,-sin(t)*r*w,-bevel*girth*r))
    if opposed:
        # The two sides of the saddle share one flat lip, reversed.
        across_join=Transform3D(Basis(Vector3.BACK,PI),Vector3.RIGHT*(rim[0]+rim[PER_TURN]))
        outline[0].z=0.0
        outline[PER_TURN].z=0.0
        pose.basis=Basis.from_euler(Vector3(-0.15,0.074,rng.randf_range(-1.03,-0.65)))
    underside()
    var first:=0
    var index:=0
    while first<last:
        var length:=chamber_span(index)
        if last-first-length<8: length=last-first
        chamber(first,length,index)
        first+=length
        index+=1
    mouth_and_core()
    if recipe.form=="window": broken_coat(recipe.mineral)
    if opposed:
        var k:=roundi(0.5*across)
        marks.countercoil=[pose*section.points[k],pose.basis.z]
    if recipe.form=="mirror": bookmatch()

func chamber_span(index: int) -> int:
    var length:=rng.randi_range(width-2,width+2)
    if index==0: length=rng.randi_range(23,39)
    if sealed and index==0: length=maxi(length,42)
    return length

func bookmatch() -> void:
    var angle:=rng.randf_range(-1.28,-0.77)
    if opposed: angle=rng.randf_range(-1.62,-1.34)
    var hinge:=Basis(Vector3.UP,rng.randf_range(0.26,0.46))
    var left:=Transform3D(hinge*Basis(Vector3.BACK,angle),Vector3.ZERO)
    var extent:=0.0
    for p in left*shell.points: extent=maxf(extent,p.x)
    for p in left*section.points: extent=maxf(extent,p.x)
    if opposed:
        for p in (left*across_join)*shell.points: extent=maxf(extent,p.x)
        for p in (left*across_join)*section.points: extent=maxf(extent,p.x)
    left.origin.x=-extent-0.034
    var mirror:=Transform3D(Basis.FLIP_X,Vector3.ZERO)
    var angle_z:=rng.randf_range(0.32,0.65)*(1.0 if rng.randf()<0.5 else -1.0)
    var tilt:=Vector3(-0.09,rng.randf_range(-0.12,0.12),angle_z)
    var pair:=Transform3D(Basis.from_euler(tilt),Vector3.ZERO)
    var new_pose:=pair*left
    twin=pair*mirror*left
    var at: Vector3=pose.affine_inverse()*marks.mineral[0]
    for pin in marks.values():
        pin[0]=new_pose*(pose.affine_inverse()*pin[0])
        pin[1]=new_pose.basis*pose.basis.inverse()*pin[1]
    marks.mineral=[new_pose*at,new_pose.basis.z]
    marks.mirror=[twin*at,twin.basis.z]
    pose=new_pose

func chipped(p: Vector3, t: float, v: float) -> Vector3:
    if opposed or t>0.72: return p
    var delta:=0.18*pow(1-v,4.0)-(0.077+0.025*sin(16*v+phase))*sin(PI*v)
    return p.rotated(Vector3.BACK,-delta*(1-smoothstep(0,0.72,t)))

func underside() -> void:
    for i in last+1:
        var t:=i*STEP
        var row:=station(t)
        var rib:=rib_at(t)
        for j in across+1:
            var b:=PI*j/across
            var x:=cos(b)
            var z:=sin(b)
            var v:=0.5-0.5*x
            var p:=outline[i].lerp(outline[i+PER_TURN],v)
            var bend:=sweep*(x-0.65*(1.0-x*x))
            var crest:=0.5+0.5*cos(TAU*(rib+bend))
            var h:=1.0+relief*(crest*crest-0.33)+0.019*sin(2*b+t*8)
            p+=row.basis.x*(0.19*x*z*h)-row.basis.y*(z*h*(0.99+0.1*x))
            if opposed and i==0:
                p=outline[0].lerp(outline[PER_TURN],v)-Vector3.BACK*(z*girth*plump)
            p=chipped(p,t,v)
            var shade:=0.35+0.65*smoothstep(-1.0,-0.32,x)
            if t>TAU: shade*=1.0-0.64*smoothstep(0.5,1.0,x)
            shell.add(p,Vector2(rib+bend,1.0-b/TAU),Vector2(t,0),Color(shade,crest,1,1))
    shell.grid(0,across+1,true)

# The lobes are part of the actual boundary. In particular a section does
# not slide over a straight septum when the observer looks along the cut.
func on_face(i: int, v: float) -> Vector3:
    if opposed and i==0: return outline[0].lerp(outline[PER_TURN],v)
    if v<=0.0: return chipped(outline[i],i*STEP,0)
    if v>=1.0: return outline[i+PER_TURN]
    var t:=i*STEP
    var arch:=v*(1.0-v)*(0.61+0.39*cos(v*PI-0.27)+0.13*sin(3.13*t+phase))
    arch+=0.018*sin(v*4.0*PI+0.72)*sin(v*PI)
    var bend:=arch*smoothstep(0,0.45,t)
    var r:=lerpf(rim[i],rim[i+PER_TURN],v)*exp(-speed*bend)
    var z:=lerpf(outline[i].z,outline[i+PER_TURN].z,v)
    var lip:=smoothstep(0.0,0.064,minf(v,1.0-v))
    z=lerpf(z,r*(0.004+0.0016*sin(t*1.72+phase)),lip)
    return chipped(Vector3(cos(t+bend)*r,-sin(t+bend)*r,z),t,v)

func chamber(start: int, span: int, index: int) -> void:
    var base:=section.points.size()
    var aspect:=span*STEP*rim[start]/(rim[start]-rim[start+PER_TURN])
    var tint:=Color(rng.randf(),rng.randf(),0.0,minf(1,aspect*0.52))
    var furnished:=index in pockets
    var water:=sealed and index==0
    var hollow:=furnished or (not water and index<33 and irregular.randf()<barren)
    if hollow and not furnished: empty+=1
    # Carry one break across a shared septum. Both neighbouring chambers
    # use the same height at the join and the same missing arc of wall.
    var split_at:=irregular.randf_range(0.21,0.77)
    var crack:=split_at if irregular.randf()<0.03+0.21*loss+0.38*age else 0.0
    if water or furnished or index>36: crack=0.0
    if crack>0.0: broken+=1
    var variation:=irregular.randf()
    var slack:=0.044+0.081*variation+0.091*age
    var size:=rim[start]-rim[start+PER_TURN]
    for i in range(start,start+span+1):
        var u:=float(i-start)/span
        for j in across+1:
            var v:=0.5-0.5*cos(PI*j/across)
            var p:=on_face(i,v)
            var polish:=sin(PI*u)*sin(PI*v)
            p.z-=polish*rim[i]*(0.001+wear*pow(1.0-tint.r,2.0)*0.014)
            var break_at:=previous_gap if u<0.5 else crack
            var corner:=minf(u,1.0-u)
            var lost:=0.0
            if break_at>0.0:
                var split:=absf(v-break_at)+0.027*sin(v*31+phase)
                lost=(1.0-smoothstep(0.064,0.16+age*0.14,split))*(1.0-smoothstep(0.0,0.17,corner))
                p.z-=size*lost*(0.056+0.058*age)*sin(PI*v)
            var pit:=0.0
            if hollow:
                # The broken edge wanders across the agate bands. A dark
                # floor remains between the roots of the calcite points.
                var axis:=Vector2((u-0.47)*2.12,(v-0.472)*2.08)
                var edge:=axis.length()+0.029*sin(22*v+phase)+0.021*sin(26*u+index)
                pit=pocket_depth(edge) if furnished else 1.0-smoothstep(0.57,0.95,edge+0.057*sin(v*23+u*14))
                # A shallow taper at the two margins keeps the hollow
                # inside the ribbed underside as the whorl narrows.
                pit*=smoothstep(0.0,0.16,minf(v,1.0-v))*smoothstep(0.0,0.079,corner)
                var depth:=0.187 if furnished else 0.15+slack*0.43
                p.z-=size*pit*(depth+0.013*cos(v*33.0+u*52.0))
            section.add(p,Vector2(u,v),Vector2(i*STEP,pit),tint)
            section.relic.append(lost)
            section.relic.append(variation)
            section.relic.append(1.0 if water else 0.0)
            section.relic.append(1.0 if hollow else 0.0)
    section.grid(base,across+1)
    previous_gap=crack
    if furnished: fill_pocket(base,span,size,index==0)
    if water:
        water_at=floor_at(base,span*0.51,across*0.48)
        water_size=minf(size,span*STEP*rim[start]*0.79)*0.43
        marks.enhydro=[pose*water_at,pose.basis.z]
    if index==mineral_at or index==9:
        var k:=base+roundi(span*0.54)*(across+1)+roundi(across*(0.19 if hollow else 0.42))
        var normal:=(pose.basis*section.normals[k]).normalized()
        marks["mineral" if index==mineral_at else "sawn"]=[pose*section.points[k],normal]

# Anchor each crystal on a triangle of the actual excavated surface,
# including the inclined walls. u and v here are grid coordinates.
func floor_at(base: int, u: float, v: float) -> Vector3:
    var k:=base+floori(u)*(across+1)+floori(v)
    var x:=fposmod(u,1)
    var y:=fposmod(v,1)
    var p:=section.points
    if x+y<1.0: return p[k]*(1.0-x-y)+p[k+1]*y+p[k+across+1]*x
    return p[k+across+2]*(x+y-1.0)+p[k+1]*(1.0-x)+p[k+across+1]*(1.0-y)

func pocket_depth(edge: float) -> float:
    return 1.0-smoothstep(0.52,0.784,edge)

func fill_pocket(base: int, span: int, width_v: float, large: bool) -> void:
    var center:=floor_at(base,span*0.47,across*0.48)
    var chief:=0.0
    var patch:=Facets.new(pose*center,pose.basis,width_v)
    var floor_outline:=PackedVector3Array()
    for j in 10:
        var uv:=Vector2(0.47,0.472)+Vector2.from_angle(j*TAU/10)*0.216
        var root:=floor_at(base,uv.x*span,acos(1.0-2.0*uv.y)*across/PI)
        floor_outline.append((root-center)/width_v)
    patch.add(floor_outline,Vector3.BACK)
    teeth.append(patch)
    if large:
        large_vug=pose*center
        chief_radius=width_v*0.139
    var gap:=vugs.randf_range(0.0,0.18)
    var sparse:=vugs.randf_range(0.62,1.02)
    var thick:=vugs.randf_range(0.54,1.31)
    for i in roundi((72 if large else 38)*sparse):
        var angle:=i*2.39996+vugs.randf_range(-0.45,0.45)
        var r:=sqrt(vugs.randf_range(gap*gap,0.103))
        if large: r=maxf(0.16,r)
        var uv:=Vector2(0.47,0.472)+Vector2.from_angle(angle)*r
        var root:=floor_at(base,uv.x*span,acos(1.0-2.0*uv.y)*across/PI)
        var axis:=(center-root).normalized()*0.65
        axis+=Vector3(vugs.randf_range(-0.36,0.36),vugs.randf_range(-0.36,0.36),1.06)
        axis+=Vector3(cos(phase),sin(phase),0.0)*0.37
        var radius:=width_v*vugs.randf_range(0.011,0.036)*(1.0 if large else 0.77)
        if i%23==3: radius*=1.62
        var height:=radius*vugs.randf_range(2.7,4.41)*thick
        var n:=(pose.basis*axis).normalized()
        var apex:=spar_point(pose*root,n,radius,height)
        if large and height>chief:
            marks.druzy=[apex,n]
            chief=height

func spar_point(at: Vector3, n: Vector3, r: float, h: float) -> Vector3:
    var a:=n.cross(pose.basis.x).normalized()
    var b:=n.cross(a)
    var shoulder:=PackedVector3Array()
    var foot:=PackedVector3Array()
    var tint:=vugs.randf()
    var spin:=vugs.randf()*TAU
    var tip:=at+n*h+a*r*0.19
    for j in 6:
        var u:=spin+TAU*j/6
        var d:=(a*cos(u)+b*sin(u))*r
        var fraction:=0.23 if j%2==0 else 0.68
        shoulder.append(at+d+n*h*fraction)
        foot.append(at+0.9*d-n*r*1.63)
    for j in 6:
        var k:=(j+1)%6
        var bleach:=vugs.randf_range(0.61,1.0)
        var wall:=Color(tint,bleach,0.16,1)
        var low:=0.23 if j%2==0 else 0.68
        var high:=0.91-low
        spar_face(foot[j],foot[k],shoulder[j],wall,Vector3(-0.48,-0.48,low))
        spar_face(shoulder[j],foot[k],shoulder[k],wall,Vector3(low,-0.48,high))
        spar_face(shoulder[j],shoulder[k],tip,Color(tint,bleach,0.89,1),Vector3(low,high,1))
    return tip

func spar_face(a: Vector3, b: Vector3, c: Vector3, tint: Color, h: Vector3) -> void:
    var n:=(b-a).cross(c-a).normalized()
    crystals.vertex(a,n,tint,Vector2(h.x,0))
    crystals.vertex(c,n,tint,Vector2(h.z,0))
    crystals.vertex(b,n,tint,Vector2(h.y,0))

# The portion that escaped the saw is a raised shell with two ragged
# cross-breaks. Both flanks run back down to the same planar cut.
func broken_coat(mineral: int) -> void:
    var first:=shell.points.size()
    var a:=rng.randi_range(58,111)+roundi(24*age)
    var b:=rng.randi_range(190,258)-roundi(28*age)
    for i in range(a,b+1):
        var t:=i*STEP
        var row:=station(t)
        var rib:=rib_at(t)
        for j in across+1:
            var angle:=PI*j/across
            var x:=cos(angle)
            var z:=sin(angle)
            var v:=0.5-0.5*x
            var p:=outline[i].lerp(outline[i+PER_TURN],v)
            var rag:=fracture(angle,v)
            var distance:=mini(i-a,b-i)
            var slope:=smoothstep(0,5,distance)
            var lift:=smoothstep(0,4,distance)
            var bend:=sweep*(x-0.65*(1.0-x*x))
            var crest:=0.5+0.5*cos(TAU*(rib+bend))
            var h:=1.0+relief*(crest*crest-0.33)+0.019*sin(2*angle+t*8)
            p+=row.basis.z*rag*(1.0-smoothstep(3,17,distance))
            p+=row.basis.x*(0.087*x*z*h)+row.basis.y*(z*h*(1.04*lift-0.053))
            var shade:=(0.48+0.52*smoothstep(-1.0,-0.41,x))*(0.63+0.37*slope)
            shell.add(p,Vector2(rib+bend,angle/TAU),Vector2(t,slope-1.0),Color(shade,crest,1,1))

            if mineral==3 and i==roundi(lerpf(a,b,0.76)) and j==12:
                marks.mineral=[pose*p,pose.basis.z.normalized()]
    shell.grid(first,across+1)
    coat_shadow(a*STEP,b*STEP)

func fracture(angle: float, v: float) -> float:
    var rag:=0.19*sin(4*angle+phase)+0.051*sin(13*angle)+0.14*v
    rag+=wear*(0.065*sin(17*angle+phase)+0.041*cos(8*angle))
    return rag*sin(angle)

# Bake short-range occlusion along the two breaks and on the next whorl.
func coat_shadow(a: float, b: float) -> void:
    for k in section.points.size():
        var t:=section.layer[k].x
        if t>b+TAU+0.45: break
        var inner:=t>TAU
        var p:=section.points[k]
        var phi:=fposmod(-atan2(p.y,p.x),TAU)
        var v:=section.growth[k].y
        var delta:=girth*fracture(acos(1-2*v),v) if not inner else 0.0
        var edge:=minf(phi-a-delta,b+delta-phi)
        var shade:=smoothstep(-0.25,0.061,edge)
        if inner: shade*=1.0-smoothstep(0.0,0.43,v)
        var c:=section.dyes[k]
        c.b=shade
        section.dyes[k]=c

func mouth_and_core() -> void:
    if not opposed: mouth_wall()
    var front:=outline.slice(last,last+PER_TURN+1)
    var back:=front.duplicate()
    for j in range(across-1,0,-1):
        var v:=0.5-0.5*cos(PI*j/across)
        front.append(on_face(last,v))
        back.append(shell.points[last*(across+1)+j])
    shell.plug(front,Vector3.BACK*rim[last]*0.065,Vector3.BACK)
    shell.plug(back,Vector3.FORWARD*rim[last]*0.37,Vector3.FORWARD)

# Bridge matching points on the two lips. At glancing angles a fan from
# a single centre would run across the scalloped outline of the break.
func mouth_wall() -> void:
    const ROWS:=12
    var columns:=across-1
    var first:=shell.points.size()
    for i in ROWS+1:
        var depth:=float(i)/ROWS
        for j in range(1,across):
            var v:=0.5-0.5*cos(PI*j/across)
            var p:=on_face(0,v).lerp(shell.points[j],depth)
            var cup:=sin(PI*v)*sin(PI*depth)
            p.y-=girth*cup*(0.092+0.021*sin(29*v+phase)+0.016*sin(depth*22.0))
            var rim_dist:=minf(minf(v,1-v)*1.46,minf(depth,1-depth))
            shell.add(p,Vector2(v,1.0-rim_dist*1.65),Vector2(0,1.5),Color(0.93-0.19*cup,0,0))
    shell.grid(first,columns,true)
    for end in 2:
        var j:=first+end*(columns-1)
        var tip:=shell.points.size()
        shell.add(shell.points[end*across],Vector2(end,1),Vector2(0,1.5),Color(0.93,0,0))
        shell.normals.append(shell.normals[j+6*columns])
        for i in ROWS:
            var k:=j+i*columns
            shell.faces.append(tip)
            shell.faces.append(k if end==0 else k+columns)
            shell.faces.append(k+columns if end==0 else k)

# A true calcite fan at the bottom of the largest pocket, with smaller
# late druse on the excavated floors. The companion entry point never
# runs the host's recipe, life pass or another companion roll.
func spar_finish(root: Node3D, sd: int, recipe: Dictionary) -> float:
    var mat:=ShaderMaterial.new()
    mat.shader=preload("res://shaders/astra/ammonite_spar.gdshader")
    mat.set_shader_parameter("tide",preload("res://assets/astra/ammonite_tide.png"))
    mat.set_shader_parameter("warm",recipe.mineral==0 or recipe.mineral==2)
    crystals.finish(root,"Dogtooth",mat,"druzy")
    var cap:=Transform3D(Basis(Quaternion(Vector3.UP,pose.basis.z)),large_vug-pose.basis.z*chief_radius*0.09)
    var fan:=Piece.new(Calcite,sd ^ 0x3f254,chief_radius,cap)
    fan.finish(root,"Spar", "druzy")
    var above:=-INF
    for p in fan.batch.positions:
        var height:=(p-large_vug).dot(pose.basis.z)
        if height>above:
            above=height
            marks.druzy=[p,pose.basis.z]
    var sugar:=Batch.new()
    var settings:={density=0.22,scale=1.38,slope=-1.0,front=-0.2,tint=Vector3(0.81,0.93,1.0),bounce=0.37}
    Druzy.new(sd,sugar,teeth,{},settings,_occupied,_exposed)
    if not sugar.positions.is_empty():
        var grains:=Grains.material(PackedVector4Array(),Vector3(0.75,0.71,0.59),settings,{shine=0.0,bounce=0.0})
        grains.set_shader_parameter("stone",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
        grains.set_shader_parameter("relief",load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
        grains.set_shader_parameter("strata",pose.basis.transposed())
        Grains.finish(root,sugar,grains)
    return fan.batch.volume()+sugar.volume()+crystals.volume()

func _occupied(p: Vector3, r: float) -> bool:
    return p.distance_to(large_vug)<chief_radius*0.81+r

func _exposed(_p: Vector3) -> bool:
    # Only open vugs are registered. No grains are laid under a half shell.
    return true

func seal(root: Node3D, mat: ShaderMaterial) -> void:
    var water:=Enhydro.new()
    water.name="Inclusion"
    var hull: Array[Plane]=[]
    for axis: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
        hull.append(Plane(axis,0.96))
        hull.append(Plane(-axis,0.96))
    var tone:=fposmod(phase+offset.x,1.0)
    water.shape(hull,water_size,offset.y,tone,1.0,Basis.IDENTITY)
    water.transform=pose
    water.seal(mat)
    mat.set_shader_parameter("veils",preload("res://assets/astra/ammonite_tide.png"))
    mat.set_shader_parameter("water_at",water_at)
    mat.set_shader_parameter("water_size",water_size)
    root.add_child(water)
