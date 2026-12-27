## Intersection of break planes. Shared vertices along each fracture
## receive the same displacement, including on the underside.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Stone := preload("res://assets/textures/rock_04/rock_04_diff_1k.jpg")
const Relief := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const Fields := preload("res://assets/astra/fulgurite_flow.png")
static var rock_shader := load("res://shaders/astra/fulgurite_bed.gdshader") as Shader

const MAP := 144
const SPAN := 3.2
const SIZE := MAP*MAP

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var walls: Array[Plane] = []
var piece := Batch.new()
var broad: bool
var scale: Vector3
var tilt: Vector2
var fault: Vector3
var split: Vector3
var dents: Array[Vector3] = []
var contact := PackedFloat32Array()
var soot := PackedFloat32Array()
var groove := PackedFloat32Array()
var frame := Basis.IDENTITY
var top := 0

func _init(sd: int, strike: Stroke) -> void:
    rng.seed = sd ^ 0x170fcba9
    noise.seed = int(rng.randi() & 0x7fffffff)
    noise.fractal_octaves = 3
    noise.frequency = 1.0
    broad = strike.form==Stroke.Form.TRACE
    scale = Vector3(1.34,1.0,1.096) if broad else Vector3(1.15,1.0,0.78)
    match strike.share.kind:
        "compact": scale *= Vector3(0.985,1.0,0.98) if broad else Vector3(0.90,1.0,0.86)
        "medium": if broad: scale *= Vector3(1.077,1.0,1.10)
        "wide": scale *= Vector3(1.175,1.0,1.26) if broad else Vector3(1.227,1.0,1.37)
    if broad: frame = Basis(Vector3.RIGHT,rng.randf_range(-0.67,-0.43))
    tilt = Vector2(rng.randf_range(-0.13,0.13),rng.randf_range(-0.09,0.12))
    var cut := Vector2.from_angle(rng.randf_range(-1.3,1.3))
    var cut2 := cut.rotated(rng.randf_range(0.7,1.96))
    fault = Vector3(cut.x,cut.y,rng.randf_range(-0.51,0.51))
    split = Vector3(cut2.x,cut2.y,rng.randf_range(-0.71,0.71))
    form_planes()
    contact.resize(SIZE)
    soot.resize(SIZE)
    groove.resize(SIZE)
    for bolt in strike.bolts:
        for i in range(1,bolt.knots.size()):
            scorch(bolt.knots[i-1],bolt.knots[i])
    face(0)
    top = piece.positions.size()
    for i in range(1,walls.size()): face(i)

# The real triangles, including the small offsets from weathering. Sand
# splashes near an eroded edge must not rely on the analytic height alone.
func support(p: Vector2) -> float:
    var origin := Vector3(p.x,1.3,p.y)
    for i in range(0,top,3):
        var a := piece.positions[i]
        var b := piece.positions[i+1]
        var c := piece.positions[i+2]
        if p.x<minf(a.x,minf(b.x,c.x)) or p.x>maxf(a.x,maxf(b.x,c.x)): continue
        if p.y<minf(a.z,minf(b.z,c.z)) or p.y>maxf(a.z,maxf(b.z,c.z)): continue
        var hit = Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,a,b,c)
        if hit!=null: return hit.y
    return -INF

func form_planes() -> void:
    walls.append(Plane(Vector3.UP,0.0))
    var count := rng.randi_range(7,11)
    var phase := rng.randf()*TAU
    for i in count:
        var dir := Vector2.from_angle(phase+TAU*(i+rng.randf_range(-0.31,0.31))/count)
        var r := rng.randf_range(0.89,1.06)
        plane(Vector3(dir.x,rng.randf_range(-0.42,0.26),dir.y),r)
        if rng.randf()<0.75:
            var corner := dir.rotated(rng.randf_range(-0.31,0.36))
            plane(Vector3(corner.x,rng.randf_range(0.48,1.42),corner.y),r-rng.randf_range(0.02,0.16))
    var under := rng.randf_range(0.39,0.57) if broad else rng.randf_range(0.56,0.77)
    var lean := Vector2.from_angle(phase)*rng.randf_range(0.09,0.20)
    for i in 8:
        var dir := Vector2.from_angle(phase+TAU*(i+rng.randf_range(-0.31,0.31))/8)
        var slope := dir*rng.randf_range(0.26,0.76)*under+lean
        plane(Vector3(slope.x,-1.0,slope.y),under*rng.randf_range(0.90,1.27))
    for i in 7:
        var loc := Vector2.from_angle(phase+TAU*i/7.0)
        dents.append(Vector3(loc.x,rng.randf_range(-under*0.79,0.04),loc.y))

func plane(n: Vector3, distance: float) -> void:
    walls.append(Plane(n.normalized(),distance/n.length()))

func clip(poly: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var out := PackedVector3Array()
    var a := poly[-1]
    var da := limit.distance_to(a)
    for b in poly:
        var db := limit.distance_to(b)
        if (da>0.0)!=(db>0.0):
            out.append(a.lerp(b,da/(da-db)))
        if db<=0.0: out.append(b)
        da = db
        a = b
    return out

func height(x: float, z: float) -> float:
    var p := Vector2(x,z)
    var rise := noise.get_noise_2dv(p*3.2)
    var s := fault.x*x+fault.y*z+fault.z+0.071*rise
    return tilt.dot(p)+0.047*rise+0.013*noise.get_noise_2dv(p*9.06)+0.035*smoothstep(-0.09,0.092,s)

func shape(p: Vector3) -> Vector3:
    var h := p.y
    var a := noise.get_noise_3dv(p*3.77)
    var b := noise.get_noise_3dv(p*13.39)
    var under := smoothstep(0.0,0.35,-h)
    var bite := 0.0
    for d in dents:
        var shift := p-d
        var distance := absf(shift.x)+absf(shift.y*0.57)+absf(shift.z*0.94)
        bite = maxf(bite,0.208-0.64*distance)
    var crack := absf(p.x*split.x+p.z*split.y+0.5*p.y+split.z+0.052*a)
    var shelf := absf(p.y+0.19+0.087*p.x+0.045*p.z+0.047*a)
    var notch := maxf(0.0,0.061-shelf)
    var erode := 0.038*a+0.017*b-bite*0.79-maxf(0.0,0.047-crack)-notch*0.81
    p.x *= scale.x*(1.0+erode)
    p.z *= scale.z*(1.0+erode)
    p.y += height(p.x,p.z)+under*(a*0.075+b*0.036+0.47*bite)
    if broad and h>-0.28:
        var col := clampi(floori((p.x/SPAN+0.5)*MAP),0,MAP-1)
        var row := clampi(floori((p.z/SPAN+0.5)*MAP),0,MAP-1)
        p.y -= groove[row*MAP+col]*smoothstep(-0.28,-0.01,h)
    return p

func facet(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, shade: float) -> void:
    var verts := PackedVector3Array()
    var cuts := 13
    for row in cuts+1:
        var end := verts.size()
        for col in cuts-row+1:
            var p := a+(b-a)*float(row)/cuts+(c-a)*float(col)/cuts
            var cur := verts.size()
            verts.append(shape(p))
            if row==0: continue
            var prev := cur-(cuts-row+2)
            emit(verts[prev],verts[prev+1],verts[cur],normal,shade)
            if cur>end: emit(verts[cur-1],verts[prev],verts[cur],normal,shade)

func emit(a: Vector3, b: Vector3, c: Vector3, original: Vector3, light: float) -> void:
    var normal := (b-a).cross(c-a)
    if normal.length_squared()<1e-14: return
    # Keep the winding of the unwarped polygon. Reversing individual
    # triangles when a ledge folds underneath leaves pinholes on its rim.
    normal = (-normal.normalized()).lerp(original,0.47).normalized()
    var coat := Color(light,maxf(original.y,0.0),maxf(-original.y,0.0),1.0)
    piece.vertex(a,normal,coat)
    piece.vertex(b,normal,coat)
    piece.vertex(c,normal,coat)

func face(i: int) -> void:
    var n := walls[i].normal
    var a := n*walls[i].d
    var x := (Vector3.RIGHT if absf(n.y)>0.65 else Vector3.UP).cross(n).normalized()*4.0
    var z := n.cross(x)
    var poly := PackedVector3Array([a+x+z,a-x+z,a-x-z,a+x-z])
    for j in walls.size():
        if j==i: continue
        poly = clip(poly,walls[j])
        if poly.size()<3: return
    var middle := Vector3.ZERO
    for p in poly: middle += p
    middle /= poly.size()
    var light := rng.randf_range(0.68,1.0)
    n = (n/scale).normalized()
    for j in poly.size(): facet(middle,poly[j-1],poly[j],n,light)

# An orthographic contact print of the hot paths on the local slab.
# Red stores the contact shadow. Green is a wider reduction halo.
func scorch(a: Vector4, b: Vector4) -> void:
    var ra := maxf(a.w,0.008)
    var rb := maxf(b.w,0.008)
    var p := Vector2(a.x,-a.y if broad else a.z)
    var q := Vector2(b.x,-b.y if broad else b.z)
    var ha := a.z if broad else a.y
    var hb := b.z if broad else b.y
    if not broad and minf(ha,hb)>maxf(ra,rb)*1.5+0.15: return
    var margin := maxf(ra,rb)*1.82+0.12
    var lo := (p.min(q)-Vector2.ONE*margin)/SPAN+Vector2.ONE*0.5
    var hi := (p.max(q)+Vector2.ONE*margin)/SPAN+Vector2.ONE*0.5
    var d := q-p
    var m := 1.0/maxf(0.0001,d.length_squared())
    for y in range(maxi(0,floori(lo.y*MAP)),mini(MAP,ceili(hi.y*MAP))):
        for x in range(maxi(0,floori(lo.x*MAP)),mini(MAP,ceili(hi.x*MAP))):
            var delta := ((Vector2(x,y)+Vector2(0.5,0.5))/MAP-Vector2.ONE*0.5)*SPAN-p
            var t := clampf(delta.dot(d)*m,0.0,1.0)
            var h := lerpf(ha,hb,t)
            var r := lerpf(ra,rb,t)
            var gap := (delta-d*t).length()-r*0.73
            var high := maxf(0.0,h-r)
            var index := y*MAP+x
            var occlusion := 1.0-smoothstep(-0.018,r*0.51+0.038,gap+high*0.59)
            var stain := 1.0-smoothstep(-0.011,r*1.19+0.063,gap+high*0.71)
            groove[index] = maxf(groove[index],(0.24*r+0.012)*stain*stain)
            contact[index] = maxf(contact[index],occlusion)
            soot[index] = maxf(soot[index],stain)

func finish(parent: Node3D, strike: Stroke) -> void:
    var img := Image.create_empty(MAP,MAP,false,Image.FORMAT_RG8)
    for y in MAP:
        for x in MAP:
            var i := y*MAP+x
            img.set_pixel(x,y,Color(contact[i],soot[i],0.0))
    var mat := ShaderMaterial.new()
    mat.shader = rock_shader
    mat.set_shader_parameter("stone",Stone)
    mat.set_shader_parameter("relief",Relief)
    mat.set_shader_parameter("fields",Fields)
    mat.set_shader_parameter("imprint",ImageTexture.create_from_image(img))
    mat.set_shader_parameter("fault",fault)
    mat.set_shader_parameter("split",split)
    mat.set_shader_parameter("tilt",tilt)
    mat.set_shader_parameter("phase",strike.phase)
    mat.set_shader_parameter("lithology",strike.rock)
    piece.finish(parent,"Impact",mat,"base")
    if broad: (parent.get_node("Impact") as MeshInstance3D).basis = Basis(Vector3.RIGHT,PI*0.5)
