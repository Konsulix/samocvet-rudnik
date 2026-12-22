## A continuous metal batch. UV.x measures the distance across a facet,
## UV.y the finish. Vertex colour holds weathering, access to the sky,
## distance along the growing branch and local wear from the pick.
extends "res://scripts/astra/batch.gd"

const Poly := preload("res://scripts/astra/alex_poly.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const ETCH := preload("res://assets/astra/gold_etch.png")
const AXES := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const VIEW := Vector3(0,0.2079117,0.9781476)
enum Finish { FACET, EDGE, STEM, LEAF, PEBBLE, WINDOW, CUT, RIND, RIBBON }

var rng := RandomNumberGenerator.new()
var phase: float
var rough: float
var stain: float
var focus := Vector3.ZERO
var tip := Vector3.ZERO
var foot := Vector3.ZERO
var abrasion := Vector3.ZERO
var section: ImageTexture
var hinge := INF
var intact := AABB()
var tide := Vector2.ZERO

func _init(sd: int) -> void:
    rng.seed = sd ^ 0x7f179a
    phase = _f(0,6.28)
    rough = _f(0.13,0.84) if rng.randf()>0.05 else _f(0.01,0.12)
    stain = _f(0.23,0.77)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func tri(a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3,
        shade: Color,kind: int,blend := 0.0,depth := Vector3.ZERO) -> void:
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-18: return
    var flip := n.dot(na+nb+nc)<0.0
    if blend>0.0:
        n = n.normalized()*(-1 if flip else 1)
        na = na.lerp(n,blend).normalized()
        nb = nb.lerp(n,blend).normalized()
        nc = nc.lerp(n,blend).normalized()
    vertex(a,na,shade,Vector2(depth.x,kind))
    if flip:
        vertex(c,nc,shade,Vector2(depth.z,kind))
        vertex(b,nb,shade,Vector2(depth.y,kind))
    else:
        vertex(b,nb,shade,Vector2(depth.y,kind))
        vertex(c,nc,shade,Vector2(depth.z,kind))

func band(prev: PackedVector3Array,row: PackedVector3Array,old: PackedVector3Array,
        fresh: PackedVector3Array,col: Color,kind: int,flat: float,from := 0.0,to := 0.0) -> void:
    for j in row.size():
        tri(prev[j-1],prev[j],row[j],old[j-1],old[j],fresh[j],col,kind,flat,Vector3(from,from,to))
        tri(row[j],row[j-1],prev[j-1],fresh[j],fresh[j-1],old[j-1],col,kind,flat,Vector3(to,to,from))

# A short run of truncated crystals is considerably cheaper than repeated
# polyhedral cuts. The eight {111} sectors and six {100} caps meet exactly.
func bud(p: Vector3,axes: Basis,r: Vector3,cut: float,t: float,dark := 0.41) -> void:
    var lens := axes.scaled_local(r)
    var col := Color(clampf(dark+_f(-0.15,0.15),0,1),_f(0.83,1.0),t,0)
    var uv := Vector2(0,Finish.FACET)
    var delta := PackedVector3Array()
    var dirs := PackedVector3Array()
    for i in 6:
        var dir: Vector3 = AXES[i%3]*(1 if i<3 else -1)
        dirs.append(axes*dir)
        delta.append(lens*dir*_f(0.86,1.16))
    for ix in [0,3]:
        for iy in [1,4]:
            for iz in [2,5]:
                var x := delta[ix]
                var y := delta[iy]
                var z := delta[iz]
                var a := p+x.lerp(y,cut)
                var b := p+y.lerp(x,cut)
                var c := p+y.lerp(z,cut)
                var d := p+z.lerp(y,cut)
                var e := p+z.lerp(x,cut)
                var f := p+x.lerp(z,cut)
                var out := x+y+z
                triangle(a,b,c,out,col,uv)
                triangle(c,d,e,out,col,uv)
                triangle(e,f,a,out,col,uv)
                triangle(a,c,e,out,col,uv)
    for i in 6:
        var x := delta[i]
        var j := (i+1)%3
        var k := (i+2)%3
        var a := p+x.lerp(delta[j],cut)
        var b := p+x.lerp(delta[k],cut)
        var c := p+x.lerp(delta[j+3],cut)
        var d := p+x.lerp(delta[k+3],cut)
        triangle(a,b,c,dirs[i],col,uv)
        triangle(c,d,a,dirs[i],col,uv)

# Broad crystals retain real arrises and shallow growth terraces. The
# bevel is part of the shell, so its highlights survive a side view.
func crystal(p: Vector3,axes: Basis,r: Vector3,degree: float,t: float,steps := 0,
        twin_cut := 0.0) -> void:
    var start := positions.size()
    var poly := Poly.new()
    var turn := _f(-0.052,0.052)*rough
    for i in 8:
        var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        poly.cut(n+Vector3(turn,-turn,0),degree+_f(-0.067,0.057))
    if rng.randf()<0.58:
        var corner := Vector3(_f(-1,1),1,_f(-1,1)).normalized()
        poly.cut(corner,poly.support(corner)*_f(0.82,0.97))
    var lens := axes.scaled_local(r)
    var norm := lens.inverse().transposed()
    var origin_v := p
    if twin_cut>0:
        poly.cut(Vector3.ONE,twin_cut)
        p-=lens*Vector3.ONE*(twin_cut/3.)
    var dark := _f(0.21,0.62)
    for i in poly.faces.size():
        if twin_cut>0 and i==poly.faces.size()-1: continue
        var ring := poly.faces[i]
        if ring.size()<3: continue
        var n := (norm*poly.planes[i].normal).normalized()
        var mid := Poly.mean(ring)
        var depth := ring[0].distance_to(mid)
        var bevel := clampf((0.028+0.044*rough)/maxf(0.2,depth),0.025,0.166)
        var row := PackedVector3Array()
        var normals_at := PackedVector3Array()
        for v in ring:
            row.append(p+lens*v)
            normals_at.append(n.lerp((norm*v).normalized(),0.45).normalized())
        var inside := PackedVector3Array()
        var regular := PackedVector3Array()
        var lift := r[r.min_axis_index()]*(0.012+rough*0.022)
        var center := p+lens*mid
        for v in row:
            inside.append(v.lerp(center,bevel)+n*lift)
            regular.append(n)
        var color := Color(dark,_f(0.86,1.0),t,0)
        band(row,inside,normals_at,regular,Color(dark*0.48,1,t,0),Finish.EDGE,0.56)
        var reach := 1.0
        var count := steps if depth>0.51 and (n.z>0 or rng.randf()<0.45) else 0
        var shift := lens*(ring[rng.randi_range(0,ring.size()-1)]-mid)*_f(0.02,0.28)
        for k in count:
            var size := reach-_f(0.30,0.94)/maxi(1,count)
            var outer := PackedVector3Array()
            var inner := PackedVector3Array()
            var shoulder := PackedVector3Array()
            var dz := _f(0.57,1.28)*lift
            for v in inside:
                var spot := (v-center-n*lift)*(size/reach)+center+n*lift+shift*(1-size)*0.39
                outer.append(spot)
                inner.append(spot+n*dz)
                shoulder.append((spot-center).slide(n).normalized())
            band(inside,outer,regular,regular,color,Finish.FACET,0.16,reach,size)
            band(outer,inner,shoulder,shoulder,Color(dark*0.63,0.87,t,0),Finish.EDGE,0.92)
            reach=size
            lift+=dz
            inside=inner
        var heart := Poly.mean(inside)+n*lift*_f(-0.17,0.11)*rough
        for j in inside.size():
            tri(heart,inside[j-1],inside[j],n,n,n,color,Finish.FACET,0.61,Vector3(0,reach,reach))
    if twin_cut>0:
        _reflect(start,origin_v,(norm*Vector3.ONE).normalized())

# Reuse the actual cut rim. The shared plane is internal, so it gets
# neither a cap nor a second bevel facing the other half of the twin.
func _reflect(start: int,p: Vector3,n: Vector3) -> void:
    for i in range(start,positions.size(),3):
        for j in [0,2,1]:
            var k: int = i+j
            var point := positions[k]
            var d := (point-p).dot(n)
            if absf(d)>0.000002: point-=n*2.*d
            var tint := tints[k]
            tint.r=clampf(tint.r+0.082,0,1)
            vertex(point,normals[k].bounce(n),tint,coords[k])

# Parallel transport avoids a sudden reversal where the wire turns
# through the viewing axis. The section flattens into a ribbon at kinks.
func strand(path: PackedVector3Array,sizes: PackedFloat32Array,front: Vector3,
        flatten: float,turn: float,sides: int,age: float,t0: float,t1: float) -> void:
    if path.size()<2: return
    var row := PackedVector3Array()
    var ns := PackedVector3Array()
    var prev_dir := (path[1]-path[0]).normalized()
    if absf(prev_dir.dot(front))>0.94: front=Vector3.RIGHT if absf(prev_dir.x)<0.8 else Vector3.UP
    var u := prev_dir.cross(front).normalized()
    var roll := _f(0,TAU)
    var col := Color(age,0.9,t0,0)
    for i in path.size():
        var f := float(i)/(path.size()-1)
        var axis := (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
        u = Quaternion(prev_dir,axis)*u
        u = u.slide(axis).normalized()
        prev_dir=axis
        var a := u.rotated(axis,turn*f+0.19*sin(f*7.7+roll))
        var b := axis.cross(a)
        var old := row
        var before := ns
        row=PackedVector3Array()
        ns=PackedVector3Array()
        var h := sizes[i]
        var width := flatten*(0.92+0.12*sin(roll+10.0*f))
        col.b = lerpf(t0,t1,f)
        for j in sides:
            var angle := TAU*j/sides
            var dent := 1.0+0.062*sin(angle*3.0+roll+7.6*f)+_f(-0.034,0.034)
            row.append(path[i]+h*dent*(a*cos(angle)+b*(width*sin(angle))))
            ns.append((a*cos(angle)+b*(sin(angle)/width)).normalized())
        if i>0:
            band(old,row,before,ns,col,Finish.STEM,0.51,0.0,0.0)
        if i==0 or i==path.size()-1:
            var d := axis*(-1 if i==0 else 1)
            for j in sides:
                triangle(path[i],row[j-1],row[j],d,col,Vector2(0,Finish.EDGE))

# Deform a whole connected specimen by a single map. Shared vertices
# still meet. The foot stays embedded and the older break survives below.
func wear(integ: int,sign_v: float,loose: bool) -> void:
    if integ>=88: return
    var k := (0.12 if integ>=70 else (0.53 if integ>=50 else 0.94))+(87-integ)*0.001
    var mark := focus.lerp(tip,0.31)
    var direction := Vector3(sign_v*0.67,0.53,0.63).normalized()
    var limit := -INF
    intact=AABB(positions[0],Vector3.ZERO)
    for q in positions:
        limit=maxf(limit,q.dot(direction))
        intact=intact.expand(q)
    var plane := limit-k*0.237
    for j in range(0,positions.size(),3):
        var old := (positions[j+2]-positions[j]).cross(positions[j+1]-positions[j]).normalized()
        for i in range(j,j+3):
            var p := positions[i]
            var free := 1.0 if loose else smoothstep(0.0,0.48,p.y)
            var d := maxf(0,p.dot(direction)-plane)
            var fall := maxf(0.0,p.y-mark.y*0.71)
            var edge := 1.0-smoothstep(0.04,0.24,absf(p.x-mark.x+sign_v*0.31*(p.y-mark.y)))
            var scuff := maxf(smoothstep(0.0,0.16,d),edge*smoothstep(-0.15,0.45,p.z)*k)
            var c := tints[i]
            c.a = free*scuff*0.77
            tints[i] = c
            if is_finite(hinge):
                # All the points of a long hollow edge and its small
                # attached buds must undergo exactly the same shear.
                p+=Vector3(sign_v*0.36,-0.23,-0.16)*k*maxf(0,p.y-hinge)
            else:
                p-=free*direction*(0.64*d+0.027*scuff)
            if not loose and not is_finite(hinge):
                p.x+=sign_v*k*0.41*fall*fall*free
                p.z-=0.18*fall*fall*k*free
                p.y-=0.24*k*fall*fall*free
            positions[i]=p
        var bent := (positions[j+2]-positions[j]).cross(positions[j+1]-positions[j]).normalized()
        if bent.length_squared()<0.99 or old.length_squared()<0.99: continue
        var change := Quaternion(old,bent)
        for i in range(j,j+3): normals[i]=(change*normals[i]).normalized()

# Solve for the area of a deposit, not its diameter. Interpolate the same
# vertex distance in the shader. Below the middle vertex it cuts off a
# similar triangle, above it only the far corner is still bare.
func film_radius(center: Vector3,fraction: float) -> float:
    if fraction<=0: return 0
    if fraction>=1: return 8
    var rows := PackedVector4Array()
    var total := 0.0
    var low := 0.0
    var high := 0.0
    var anisotropy := Vector3(1.0,1.14,0.84)
    for i in range(0,positions.size(),3):
        var a := positions[i]
        var b := positions[i+1]
        var c := positions[i+2]
        var area := (a-b).cross(c-b).length()
        var distances := Vector3(((a-center)*anisotropy).length(),((b-center)*anisotropy).length(),
            ((c-center)*anisotropy).length())
        var lo := distances[distances.min_axis_index()]
        var hi := distances[distances.max_axis_index()]
        rows.append(Vector4(lo,distances.x+distances.y+distances.z-lo-hi,hi,area))
        total+=area
        high=maxf(high,hi)
    var target := total*fraction
    var base := 0.0
    var mid := 0.0
    for _i in 18:
        mid=(low+high)*0.5
        var sum := base
        for d in rows:
            if d.z<=mid:
                sum+=d.w
            elif d.x<mid:
                if d.y>=mid: sum+=d.w*(mid-d.x)*(mid-d.x)/((d.y-d.x)*(d.z-d.x))
                else: sum+=d.w*(1.0-(d.z-mid)*(d.z-mid)/((d.z-d.y)*(d.z-d.x)))
        if absf(sum-target)<0.0007*total: break
        if sum<target: low=mid
        else: high=mid
        var next := PackedVector4Array()
        for d in rows:
            if d.z<=low: base+=d.w
            elif d.x<high: next.append(d)
        rows=next
    return mid

# A single height range for the moving oxide front and its callout.
func shoreline() -> Vector3:
    var low := INF
    var high := -INF
    for p in positions:
        low=minf(low,p.y)
        high=maxf(high,p.y)
    tide=Vector2(low,1.0/maxf(0.01,high-low))
    var near := foot.lerp(focus,0.65)
    near.y=low+0.398/tide.y
    return near

func upload(parent: Node3D,field: Field,pick: Dictionary,center: Vector3,integ: int) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/nativecu.gdshader")
    field.bind(mat)
    mat.set_shader_parameter("etch",ETCH)
    if section: mat.set_shader_parameter("section",section)
    var wear_k := 0.0 if integ>=88 else (0.28 if integ>=70 else (0.59 if integ>=50 else 0.95))
    mat.set_shader_parameter("surface",Vector4(rough,stain,phase,wear_k))
    if wear_k>0: mat.set_shader_parameter("abrasion",abrasion)
    mat.set_shader_parameter("variety",["","nativecu_bloom","nativecu_liver"].find(pick.variety))
    mat.set_shader_parameter("magic",["","nativecu_tide","nativecu_forge","nativecu_mirage"].find(pick.magic))
    mat.set_shader_parameter("irid_area",pick.film)
    var radius := film_radius(center,pick.film)
    mat.set_shader_parameter("deposition",Vector4(center.x,center.y,center.z,radius))
    if not film.is_empty(): film.resize(positions.size())
    finish(parent,"Copper",mat,"crystal")
    if pick.magic=="nativecu_tide": mat.set_shader_parameter("tide",tide)
