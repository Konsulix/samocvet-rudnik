## A sawn pallasite. A power diagram gives the grains unequal territories.
## Each cell owns a metal collar and a solid, melted olivine window. Outer
## edges of neighbouring cells coincide, including the distortion field.
extends RefCounted

const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const GROWTH := preload("res://assets/astra/olivine_growth.png")
const GRIT := preload("res://assets/textures/rock_04/rock_04_diff_1k.jpg")
static var _alloy: Shader=load("res://shaders/astra/olivine_iron.gdshader")
static var _window: Shader=load("res://shaders/astra/olivine_pallasite.gdshader")
const RES := 512
const SPAN := 3.64
var atlas_span := SPAN

var iron := Batch.new()
var glass := Batch.new()
var plan: Plan
var frame: Basis
var depth: float
var rim: PackedVector2Array
var seeds := PackedVector3Array()
var field := FastNoiseLite.new()
var r: RandomNumberGenerator
var atlas := PackedByteArray()
var largest := 0.0
var pin := []
var metal_pin := []
var _wall_volume := 0.0
var _metric := Vector2.ONE

# The metal owns the common wall, so the two glass caps alone would
# miss its contribution to the signed tetrahedra used for card mass.
func glass_volume() -> float:
    return glass.volume()+absf(_wall_volume)

func _init(recipe: Plan) -> void:
    plan=recipe
    r=plan.stream(0xc9f11)
    frame=Basis(Vector3.BACK,plan.hand*r.randf_range(0.23,1.18))
    frame*=Basis(Vector3.UP,plan.hand*r.randf_range(0.12,0.45))
    frame*=Basis(Vector3.RIGHT,r.randf_range(-0.15,0.11))
    field.seed=r.randi()
    field.frequency=1.0
    field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    field.fractal_octaves=3
    depth=r.randf_range(0.097,0.167)
    atlas.resize(RES*RES*2*4)
    glass.frame=frame
    glass.rotation=frame.get_rotation_quaternion()
    _outline()
    _nuclei()
    if plan.damage:
        # Keep the scored cut in the saw plane. The same clipped
        # polygon drives the web, caps, fresh rim and back-face atlas.
        var edge := plan.stream(0x7d025b)
        var n := Vector2(edge.randf_range(-0.74,0.74),1.0).normalized()
        var crown := -INF
        for p in rim: crown=maxf(crown,n.dot(p))
        var loss := [0.0,0.089,0.29,0.59]
        rim=_clip(rim,n,crown*(1.0-float(loss[plan.damage])))
    _mosaic()

func _mosaic() -> void:
    for i in seeds.size():
        var cell := _territory(i)
        if cell.size()>=3: _melt(cell,i)

# Sutherland–Hodgman in the saw plane. The cutting normal need not be unit.
static func _clip(loop: PackedVector2Array, n: Vector2, d: float) -> PackedVector2Array:
    var result := PackedVector2Array()
    if loop.is_empty(): return result
    var a := loop[-1]
    var da := a.dot(n)-d
    for b in loop:
        var db := b.dot(n)-d
        if (da>0.0)!=(db>0.0): result.append(a.lerp(b,da/(da-db)))
        if db<=0.0: result.append(b)
        a=b
        da=db
    return result

func _outline() -> void:
    var w := r.randf_range(1.13,1.43)
    var h := r.randf_range(0.79,1.06)
    rim=PackedVector2Array([Vector2(-w,-h),Vector2(w,-h),Vector2(w,h),Vector2(-w,h)])
    for i in 12:
        var n := Vector2.from_angle((i+r.randf_range(-0.29,0.29))*TAU/12.0)
        rim=_clip(rim,n/Vector2(w,h),r.randf_range(0.80,1.09))
    var corner := Vector2.from_angle(r.randf()*TAU)
    rim=_clip(rim,corner/Vector2(w,h),r.randf_range(0.58,0.86))

func _nuclei() -> void:
    # A continuous range of grain ratios, from one dominant window to
    # a chain of almost equal cells stretched along the flow of metal.
    var scatter := plan.stream(0x951c72)
    var ratio := scatter.randf()
    _metric.x=scatter.randf_range(0.58,1.18)
    var axis := Vector2.from_angle(scatter.randf_range(-0.78,0.78))*plan.hand
    var a := Vector2(r.randf_range(-0.37,0.41),r.randf_range(-0.28,0.27))
    var s := r.randf_range(0.27,0.49)*(1.0-0.26*ratio)
    var t := lerpf(0.095,0.43,ratio)
    a=a.lerp(-0.43*axis,0.16+0.72*ratio)
    var b := a+axis*(s+t)*scatter.randf_range(0.89,1.32)
    if not Geometry2D.is_point_in_polygon(b,rim): b=b.lerp(Vector2.ZERO,0.36)
    seeds.append(Vector3(a.x,a.y,s))
    seeds.append(Vector3(b.x,b.y,t))
    var count := r.randi_range(39,81)
    for k in 1300:
        if seeds.size()>=count: break
        var p := Vector2(r.randf_range(-1.43,1.43),r.randf_range(-1.06,1.06))
        if not Geometry2D.is_point_in_polygon(p,rim): continue
        var radius := r.randf_range(0.12,0.30)*clampf(1.04-0.0025*k,0.29,1.0)
        var free := true
        for other in seeds:
            var delta := p-Vector2(other.x,other.y)
            if delta.dot(delta*_metric)<0.92*pow(radius+other.z,2):
                free=false
                break
        if free: seeds.append(Vector3(p.x,p.y,radius))

func _territory(i: int) -> PackedVector2Array:
    var cell := rim
    var a := seeds[i]
    var u := Vector2(a.x,a.y)
    for j in seeds.size():
        if j==i: continue
        var b := seeds[j]
        var v := Vector2(b.x,b.y)
        var boundary := (v.dot(v*_metric)-u.dot(u*_metric)+a.z*a.z-b.z*b.z)*0.5
        cell=_clip(cell,(v-u)*_metric,boundary)
        if cell.is_empty(): break
    return cell

func _warp(p: Vector2) -> Vector2:
    var a := field.get_noise_2dv(p*1.63+Vector2(12,2))
    var b := field.get_noise_2dv(p*1.87+Vector2(2,17))
    return p+Vector2(a,b)*0.091+Vector2(p.y*p.y*0.13,p.x*p.x*0.13*plan.hand)

func _on_border(a: Vector2,b: Vector2) -> bool:
    for i in rim.size():
        var edge := (rim[i]-rim[i-1]).normalized()
        if absf((a-rim[i]).cross(edge))<0.00004 and absf((b-rim[i]).cross(edge))<0.00004: return true
    return false

func _melt(cell: PackedVector2Array, id: int) -> void:
    # Clipping an adjacent cell must not re-roll this grain's colour.
    r=plan.stream(0x319c7+7919*id)
    var centre := Vector2.ZERO
    var area := 0.0
    for j in cell.size():
        centre+=cell[j]
        area+=cell[j-1].cross(cell[j])
    centre/=cell.size()
    var rad := sqrt(absf(area)/(2.0*PI))
    var inset := r.randf_range(0.028,0.144)+0.007/maxf(rad,0.05)
    if r.randf()<0.18 and id>0: inset+=r.randf_range(0.12,0.33)
    var clear := rad>0.036 and (id==0 or r.randf()>0.08)
    var boundary := PackedVector2Array()
    var inner := PackedVector2Array()
    var middle := _warp(centre)
    var rounding := r.randf_range(0.07,0.24)
    for i in cell.size():
        var a := cell[i-1]
        var b := cell[i]
        var outer := _on_border(a,b)
        if outer and (metal_pin.is_empty() or (a+b).y>0.19):
            var point := _warp((a+b)*0.5)
            metal_pin=[frame*Vector3(point.x,point.y,depth),frame.z]
        for j in 4:
            var u := float(j)*0.25
            var p := a.lerp(b,u)
            var outer_p := _warp(p)
            boundary.append(outer_p)
            if outer: _edge(outer_p,_warp(a.lerp(b,u+0.25)))
            # The melt takes the sharp corners first. Keep common boundary
            # vertices fixed so each web meets its neighbour on both sides.
            var f := inset+r.randf_range(-0.028,0.036)
            if outer: f+=0.12
            var q := p
            if j==0:
                q=p.lerp((cell[i-2]+b)*0.5,rounding)
            var hole := _warp(q.lerp(centre,clampf(f,0.048,0.74)))
            inner.append(hole if clear else middle)
    var base := r.randf()
    var thick := r.randf_range(0.003,0.053)
    if id==0 or rad>0.32: thick=r.randf_range(0.063,0.133)
    var crown := minf(thick,rad*0.42)
    var tilt := Vector2.from_angle(r.randf()*TAU)*minf(0.16,crown/maxf(rad,0.05)*0.49)
    var shade := Color(0.15+base*0.48 if id==0 else base,r.randf(),plan.wear,0.0)
    if clear and rad>largest:
        largest=rad
        pin=[frame*Vector3(middle.x,middle.y,depth+crown),frame.z]
    glass.height=float(id+1)
    for i in boundary.size():
        var a := boundary[i-1]
        var b := boundary[i]
        var c := inner[i]
        var d := inner[i-1]
        for sign_z: float in [-1.0,1.0]:
            _web(a,b,c,d,sign_z,base)
        if not clear: continue
        _pane(middle,d,c,crown,tilt,shade,1.0)
        _pane(middle,d,c,crown*0.57,-tilt*0.51,shade,-1.0)
        _seal(d,c,base,shade)

func _point(p: Vector2, z: float) -> Vector3:
    return Vector3(p.x,p.y,z)

func _metal(a: Vector3,b: Vector3,c: Vector3,n: Vector3,shade: Color) -> void:
    iron.triangle(frame*a,frame*b,frame*c,frame*n,shade)

func _web(a: Vector2,b: Vector2,c: Vector2,d: Vector2,s: float,key: float) -> void:
    var h := depth*s
    var n := Vector3.BACK*s
    var patina := Color(key,0,0,0)
    var u := a.lerp(d,0.81)
    var v := b.lerp(c,0.81)
    _metal(_point(a,h),_point(b,h),_point(v,h),n,patina)
    _metal(_point(v,h),_point(u,h),_point(a,h),n,patina)
    patina.b=1.0
    var rim_z := h*0.946
    _metal(_point(u,h),_point(v,h),_point(c,rim_z),n,patina)
    _metal(_point(c,rim_z),_point(d,rim_z),_point(u,h),n,patina)

func _edge(a: Vector2,b: Vector2) -> void:
    var n := Vector3(b.y-a.y,a.x-b.x,0)
    var a1 := _point(a,-depth)
    var b1 := _point(b,-depth)
    for j in range(1,8):
        var t := j/7.0
        var f := sin(PI*t)
        var z := lerpf(-depth,depth,t)
        var da := field.get_noise_3dv(_point(a,z)*11.9)
        var db := field.get_noise_3dv(_point(b,z)*11.9)
        var a2 := _point(a*(1.0+f*(0.051+0.073*da)),z)
        var b2 := _point(b*(1.0+f*(0.051+0.073*db)),z)
        var shade := Color(0.5+0.25*(da+db),1,0,0)
        _metal(a1,b1,b2,n,shade)
        _metal(b2,a2,a1,n,shade)
        a1=a2
        b1=b2

func _pane(m: Vector2,a: Vector2,b: Vector2,h: float,tilt: Vector2,shade: Color,s: float) -> void:
    var f := 0.16+0.27*shade.g
    var normal := Vector3.BACK*s
    var c := b.lerp(m,f+0.19*field.get_noise_2dv(b*3.1))
    var d := a.lerp(m,f+0.19*field.get_noise_2dv(a*3.1))
    var upper := s*(depth+h)
    var ca := _point(d,upper+tilt.dot(d-m))
    var cb := _point(c,upper+tilt.dot(c-m))
    var lower := depth*0.946*s
    _facet(_point(m,upper),ca,cb,normal,shade,m)
    shade.a=0.56
    _facet(_point(a,lower),_point(b,lower),cb,normal,shade,m)
    _facet(cb,ca,_point(a,lower),normal,shade,m)

func _seal(a: Vector2,b: Vector2,key: float,shade: Color) -> void:
    var n := Vector3(b.y-a.y,a.x-b.x,0)
    var a1 := _point(a,-depth*0.946)
    var b1 := _point(b,-depth*0.946)
    var a2 := _point(a,depth*0.946)
    var b2 := _point(b,depth*0.946)
    _wall_volume+=a1.dot(b1.cross(b2)+b2.cross(a2))/6.0
    # A shared interface. The outer wall is visible from within the
    # stone through the exit calculation; only its metal side is drawn.
    var inside := Color(key,1,1,shade.g)
    _metal(a1,b1,b2,-n,inside)
    _metal(b2,a2,a1,-n,inside)

# While emitting each cap, record both sides in a single RGBA8 texture.
# R = cell number, G = elevation, BA = projected outward unit normal.
# A ray can identify the far facet and intersect its plane from either side.
func _facet(a: Vector3,b: Vector3,c: Vector3,outward: Vector3,shade: Color,centre: Vector2) -> void:
    glass.local_tri(a,b,c,outward,shade,centre)
    var m := (Vector2(a.x,a.y)/atlas_span+Vector2(0.5,0.5))*RES-Vector2(0.5,0.5)
    var u := Vector2(b.x-a.x,b.y-a.y)*RES/atlas_span
    var v := Vector2(c.x-a.x,c.y-a.y)*RES/atlas_span
    var det := u.cross(v)
    if absf(det)<0.00001: return
    var first_row := 0 if outward.z>0 else RES
    var n := (b-a).cross(c-a).normalized()
    if n.dot(outward)<0: n= -n
    var projection := Vector2(n.x,n.y)/(1.0+absf(n.z))
    var ex := roundi(127.5+127.5*projection.x)
    var ey := roundi(127.5+127.5*projection.y)
    var id := int(glass.height)
    var first := (m+u.min(v).min(Vector2.ZERO)).ceil().max(Vector2.ZERO)
    var last := (m+u.max(v).max(Vector2.ZERO)).floor().min(Vector2(RES-1,RES-1))
    for j in range(int(first.y),int(last.y)+1):
        for i in range(int(first.x),int(last.x)+1):
            var w := Vector2(i,j)-m
            var f := w.cross(v)/det
            var g := u.cross(w)/det
            if f<0.0 or g<0.0 or f+g>1.0: continue
            var index := 4*((j+first_row)*RES+i)
            atlas[index]=id
            atlas[index+1]=clampi(roundi(637.5*absf(a.z+(b.z-a.z)*f+(c.z-a.z)*g)),0,255)
            atlas[index+2]=ex
            atlas[index+3]=ey

func finish(root: Node3D) -> void:
    var metal := ShaderMaterial.new()
    metal.shader=_alloy
    metal.set_shader_parameter("grit_map",GRIT)
    metal.set_shader_parameter("iron_inv",frame.transposed())
    metal.set_shader_parameter("phase",plan.tint)
    iron.finish(root,"StarIron",metal,"base")
    var img := Image.create_from_data(RES,RES*2,false,Image.FORMAT_RGBA8,atlas)
    var gem := ShaderMaterial.new()
    gem.shader=_window
    gem.set_shader_parameter("growth",GROWTH)
    gem.set_shader_parameter("cells",ImageTexture.create_from_image(img))
    gem.set_shader_parameter("span",atlas_span)
    gem.set_shader_parameter("depth",depth)
    gem.set_shader_parameter("dye",Plan.DYE[plan.palette])
    glass.finish(root,"Windows",gem,"crystal")
