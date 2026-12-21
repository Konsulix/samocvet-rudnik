## A broken alpine seam. One tilted surface is used for planting young
## points, contact shadows, and the relief field sampled through the quartz.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const DIFF := "res://assets/textures/rock_04/rock_04_diff_1k.jpg"
const RELIEF := "res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"
const ANGLES := 112
const TOP := 20
const WALL := 17
const SOLE := 14
const PIXELS := 128
const MAG := 256.0

var _scan := load(DIFF) as Texture2D
var asset_quartz_crag := load("res://shaders/astra/quartz_crag.gdshader") as Shader
var _relief := load(RELIEF) as Texture2D
var asset_inclusions := load("res://assets/astra/inclusions.png") as Texture2D
var rng := RandomNumberGenerator.new()
var coarse := FastNoiseLite.new()
var grit := FastNoiseLite.new()
var slab := Batch.new()
var extent: Vector2
var dip: Vector2
var depth: float
var planes := PackedVector4Array()
var ridge: Vector2
var drift: Vector2
var parting: Vector4
var fissure: Vector4
var phase: float
var kind: int
var pigment: Vector3
var clay: Vector3
var vein: Vector3
var top := TriangleMesh.new()
var hub: Vector3
var rim := PackedVector2Array()
var cap_size := 0
var footprint := PackedVector4Array()
var relief_map: ImageTexture

func _init(seed_v: int, size: float, amount: String) -> void:
    rng.seed = seed_v ^ 0x321f4749
    var extra := Vector2(1.0,1.0)
    if amount == "medium": extra = Vector2(1.24,1.39)
    elif amount == "wide": extra = Vector2(1.60,1.86)
    extent = extra*Vector2(size,size*_f(0.61,0.74))
    depth = size*_f(0.50,0.69)
    dip = Vector2(_f(-0.15,0.15),_f(-0.34,-0.18))
    phase = _f(0,6.28)
    coarse.seed = rng.randi()
    coarse.frequency = 1.94
    coarse.fractal_octaves = 2
    grit.seed = rng.randi()
    grit.frequency = 8.86
    grit.fractal_octaves = 2
    ridge = Vector2.from_angle(phase)
    drift = Vector2(_f(-0.19,0.19),_f(-0.11,0.075))
    parting = Vector4(dip.x+_f(-0.26,0.19),-1,dip.y+_f(-0.21,0.20),-depth*_f(0.21,0.70))
    var slope := _f(0.40,1.7)*(-1 if rng.randf()<0.5 else 1)
    var n := Vector3(slope,1.0,_f(-0.83,0.87)).normalized()
    fissure = Vector4(n.x,n.y,n.z,_f(-0.37,0.44))
    var count := rng.randi_range(7,11)
    var start := _f(-0.38,0.38)
    for i in count:
        var dir := Vector2.from_angle(start+TAU*(i+_f(-0.30,0.30))/count)
        planes.append(Vector4(dir.x,dir.y,_f(0.82,1.05),_f(-0.29,0.12)))
    var geometry_state := rng.state
    rng.seed = seed_v ^ 0x484791fe
    _palette()
    rng.state = geometry_state
    _shell()

func _palette() -> void:
    var tone := rng.randf()
    var u := rng.randf()
    if tone<0.39: # chloritic greenschist
        kind = 0
        pigment = Vector3(0.033,0.089,0.083).lerp(Vector3(0.066,0.107,0.076),u)
        clay = Vector3(0.155,0.148,0.085)
        vein = Vector3(0.32,0.34,0.27)
    elif tone<0.73: # iron-brown gneiss
        kind = 1
        pigment = Vector3(0.105,0.049,0.031).lerp(Vector3(0.18,0.091,0.041),u)
        clay = Vector3(0.24,0.128,0.065)
        vein = Vector3(0.45,0.30,0.18)
    else: # blue slate
        kind = 2
        pigment = Vector3(0.039,0.052,0.082).lerp(Vector3(0.066,0.099,0.123),u)
        clay = Vector3(0.12,0.089,0.068)
        vein = Vector3(0.32,0.32,0.33)
    pigment *= _f(0.46,0.74)
    clay *= 0.41 if kind!=1 else 0.32
    vein *= 0.61

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func height(q: Vector2) -> float:
    var swell := coarse.get_noise_2dv(q)
    var s := ridge.dot(q)+0.047*swell
    var lip := 0.063*smoothstep(-0.10,-0.032,s)-0.038
    var cleavage := maxf(-0.078,minf(0.053,0.19*s-0.037))
    return q.dot(dip)+lip-cleavage+0.061*swell+0.023*grit.get_noise_2dv(q)

# Intersect an irregular sheaf of inclined fractures with each horizontal
# slice. The leading edge of one plane can disappear halfway down a wall.
func _split(dir: Vector2, t: float) -> Vector2:
    var r := 1.17
    for p in planes:
        var d := p.x*dir.x+p.y*dir.y
        if d*r>p.z+p.w*t: r = (p.z+p.w*t)/d
    return dir*r*extent

func _heel(q: Vector2) -> float:
    var a := q.dot(ridge)
    var b := q.dot(ridge.orthogonal())
    var h := maxf(-depth-0.085+0.22*b,0.52*absf(a+0.31*b)-depth-0.18)
    h = maxf(h,0.63*absf(b-0.11*a)-0.23-depth)
    h += 0.067*coarse.get_noise_2d(a+4.0,b)+0.032*grit.get_noise_2d(a,b-2.7)
    return q.dot(dip)+minf(h,-0.30)

func _vertex(dir: Vector2, row: float) -> Vector3:
    var t := clampf((row-TOP)/WALL,0,1)
    var r := minf(1.0,minf(row/TOP,(TOP+WALL+SOLE-row)/SOLE))
    var scale2 := 1.0-0.14*smoothstep(0.63,1.0,t)
    var q := _split(dir,t)*(r*scale2)+drift*t
    var y := lerpf(height(q),_heel(q),t)
    var site := Vector3(q.x,y,q.y)
    var a := coarse.get_noise_3dv(site)
    var b := grit.get_noise_3dv(site)
    var p := Vector4(site.x,site.y,site.z,1.0)
    var crack := absf(p.dot(parting)+0.051*a+0.018*b)
    var cut := absf(p.dot(fissure)+0.033*a)
    var joint := (1.0-smoothstep(0.0,0.057,crack))*(0.068+0.046*a)
    joint += 0.034*(1.0-smoothstep(0.0,0.033,cut))
    # The fresh cut stays planar for most of its height. Damage collects
    # at the exposed lip and at the bedding joint, leaving quiet faces.
    var wear := 0.36+0.62*(1.0-smoothstep(0.0,0.43,t))
    var rough := (0.059*a+0.031*b)*wear-0.73*joint
    var edge := smoothstep(0.68,1.0,r)
    q += dir*(edge*rough)
    y += edge*(0.013*b+0.021*a)-0.36*joint*(1.0-t)
    return Vector3(q.x,y,q.y)

func _band(prev: PackedVector3Array, ring: PackedVector3Array) -> void:
    var i := 0
    var j := 0
    while i<ring.size() or j<prev.size():
        var a := ring[i-1]
        var b := prev[j-1]
        var c: Vector3
        if (2*i+1)*prev.size() <= (2*j+1)*ring.size():
            c = ring[i]
            i += 1
        else:
            c = prev[j]
            j += 1
        slab.triangle(a,b,c,(b-a).cross(c-a),Color.WHITE)

func _shell() -> void:
    var prev := PackedVector3Array()
    for j in TOP+WALL+SOLE+1:
        var ring := PackedVector3Array()
        var t := minf(1.0,minf(float(j)/TOP,float(TOP+WALL+SOLE-j)/SOLE))
        var count := maxi(1,roundi(t*ANGLES))
        for i in count:
            var turn := (i+0.29*(j%2)+_f(-0.15,0.15))/count
            var row := j+(_f(-0.22,0.22) if count>1 and j!=TOP and j!=TOP+WALL else 0.0)
            ring.append(_vertex(Vector2.from_angle(turn*TAU),row))
        if j==0: hub = ring[0]
        if not prev.is_empty(): _band(prev,ring)
        prev = ring
        if j==TOP:
            for p in ring: rim.append(Vector2(p.x,p.z))
        if j == TOP+1:
            cap_size = slab.positions.size()
            var cap := slab.positions.duplicate()
            for k in cap.size(): cap[k] *= MAG
            top.create_from_faces(cap)
    # Continuous texture projection, creased lighting normals. Measure
    # concavity on the actual mesh to darken the recessed flakes.
    var normals := {}
    var tangents := {}
    for i in slab.positions.size():
        var p := slab.positions[i]
        var b := slab.positions[i-2 if i%3==2 else i+1]
        normals[p] = normals.get(p,Vector3.ZERO)+slab.normals[i]
        var edge := (b-p).normalized()
        tangents[p] = tangents.get(p,Vector4.ZERO)+Vector4(edge.x,edge.y,edge.z,1.0)
    for i in slab.positions.size():
        var p := slab.positions[i]
        var n := slab.normals[i]
        var mean: Vector3 = normals[p].normalized()
        var v: Vector4 = tangents[p]
        var ridge_light := clampf(0.52-2.0*mean.dot(Vector3(v.x,v.y,v.z))/v.w,0.0,1.0)
        slab.tints[i] = Color(absf(mean.x),absf(mean.y),absf(mean.z),ridge_light)
        slab.normals[i] = n.lerp(mean,0.75*smoothstep(0.36,0.89,n.dot(mean))).normalized()

# Anchor even a tiny crystal to an actual triangle instead of relying on
# interpolated noise at the same XZ. A miss means the edge broke off.
func pin(q: Vector2) -> Vector3:
    # Both arms of a Japan twin start exactly at the vertex shared by
    # the first ring. A ray can round outside every incident triangle.
    if q==Vector2.ZERO: return hub
    var start := Vector3(q.x,1.25,q.y)
    var hit := top.intersect_segment(start*MAG,(start-Vector3.UP*2.5)*MAG)
    if hit.is_empty(): return Vector3.INF
    return hit.position/MAG

func shadow(site: Vector3, radius: float, factor := 0.87) -> void:
    footprint.append(Vector4(site.x,site.z,maxf(radius,0.025),factor))

# Project the same upper triangles used by pin() onto the profile grid.
# Subtract the tilted reference plane before interpolating, then keep
# the highest sample where fractured edges overlap. Zero denotes air.
func _rasterize(data: PackedByteArray, zoom: Vector2, offset: Vector2) -> void:
    var last := Vector2i.ONE*(PIXELS-1)
    for i in range(0,cap_size,3):
        var pa := slab.positions[i]
        var pb := slab.positions[i+1]
        var pc := slab.positions[i+2]
        var a := Vector2(pa.x,pa.z)*zoom+offset
        var b := Vector2(pb.x,pb.z)*zoom+offset
        var c := Vector2(pc.x,pc.z)*zoom+offset
        var low := Vector2i(a.min(b).min(c).ceil()).max(Vector2i.ZERO)
        var high := Vector2i(a.max(b).max(c).floor()).min(last)
        if high.x<low.x or high.y<low.y: continue
        b -= a
        c -= a
        var det := b.cross(c)
        if absf(det)<0.000001: continue
        var inv := 1.0/det
        var u := Vector2(c.y,-c.x)*inv
        var v := Vector2(-b.y,b.x)*inv
        var ha := pa.y-dip.dot(Vector2(pa.x,pa.z))
        var hb := pb.y-dip.dot(Vector2(pb.x,pb.z))-ha
        var hc := pc.y-dip.dot(Vector2(pc.x,pc.z))-ha
        for y in range(low.y,high.y+1):
            var q := Vector2(low.x,y)-a
            var s := u.dot(q)
            var t := v.dot(q)
            var at := 2*(y*PIXELS+low.x)
            for x in range(low.x,high.x+1):
                if s>=0 and t>=0 and s+t<=1:
                    var elevation := (ha+hb*s+hc*t)*1.75+0.5
                    data[at] = maxi(data[at],clampi(roundi(elevation*255.0),1,255))
                s += u.x
                t += v.x
                at += 2

func profile() -> Image:
    var data := PackedByteArray()
    data.resize(PIXELS*PIXELS*2)
    var zoom := Vector2(PIXELS,PIXELS)/(2.52*extent)
    var offset := Vector2.ONE*(0.5*PIXELS-0.5)
    _rasterize(data,zoom,offset)
    for mark in footprint:
        var center := Vector2(mark.x,mark.y)*zoom+offset
        var span := mark.z*zoom
        var low := Vector2i((center-span).floor()).max(Vector2i.ZERO)
        var high := Vector2i((center+span).ceil()).min(Vector2i.ONE*(PIXELS-1))
        for y in range(low.y,high.y+1):
            for x in range(low.x,high.x+1):
                var d := ((Vector2(x,y)-center)/span).length_squared()
                if d>=1.0: continue
                var at := 2*(y*PIXELS+x)+1
                data[at] = roundi(lerpf(data[at],255,mark.w*(1.0-d)*(1.0-d)))
    return Image.create_from_data(PIXELS,PIXELS,false,Image.FORMAT_RG8,data)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone",_scan)
    mat.set_shader_parameter("profile",relief_map)
    var rock := mat.shader==asset_quartz_crag
    mat.set_shader_parameter("shelf" if rock else "bed",Vector4(extent.x,extent.y,dip.x,dip.y))
    mat.set_shader_parameter("shift" if rock else "phase",phase)
    mat.set_shader_parameter("rock_color",pigment)
    mat.set_shader_parameter("weathered",clay)

func finish(parent: Node3D, image: Image, oxide := {}) -> void:
    relief_map = ImageTexture.create_from_image(image)
    var mat := ShaderMaterial.new()
    mat.shader = asset_quartz_crag
    Inclusions.iron(mat,oxide)
    bind(mat)
    mat.set_shader_parameter("relief",_relief)
    mat.set_shader_parameter("layers",asset_inclusions)
    mat.set_shader_parameter("parting",parting)
    mat.set_shader_parameter("fissure",fissure)
    mat.set_shader_parameter("vein",vein)
    slab.finish(parent,"Lode",mat,"base")
    parent.set_meta("rock_mineral",["greenschist","gneiss","slate"][kind])
