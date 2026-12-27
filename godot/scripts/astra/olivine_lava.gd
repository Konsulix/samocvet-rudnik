## A closed, split crust around a fragment of the mantle. Its upper
## envelope is rasterised once on the worker for crystal roots, shading
## the joint and tracing refracted views of the bed.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Plan := preload("res://scripts/astra/olivine_plan.gd")
const GRIT := preload("res://assets/textures/rock_04/rock_04_diff_1k.jpg")
const FAULTS := preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg")
static var _basalt: Shader = load("res://shaders/astra/olivine_lava.gdshader")
const RES := 128
const GRID := 43

var slab := Batch.new()
var size: Vector3
var axes: Basis
var skin: int
var breaks := PackedVector3Array()
var weather := PackedFloat32Array()
var noise := FastNoiseLite.new()
var lift: float
var scar: Vector3
var step_axis: Vector3
var yaw: float
var variant: float
var strata: Vector3
var surface := PackedFloat32Array()
var contact := PackedByteArray()
var height_map: ImageTexture
var bomb := false
var split_dir: Vector2

func _init(plan: Plan, span: Vector3, basis: Basis) -> void:
    # Give a wide bed real planting room on the front and back edges.
    # Preserve the sloping fracture, its height and the parent crystal.
    var width := 1.0
    var depth := 1.0
    match plan.share.kind:
        "compact":
            width=0.88
            depth=0.89
        "wide":
            width=1.19
            depth=1.36
    if plan.badges.has("sprout"):
        width=maxf(width,1.23)
        depth=maxf(depth,1.45)
    size=span*Vector3(width,1.0,depth)
    axes=basis
    skin=plan.host
    bomb=plan.form==Plan.Form.BOMB
    var r := plan.stream(0xefcce8)
    noise.seed=r.randi()
    noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency=1.0
    noise.fractal_octaves=3
    lift=r.randf_range(0.067,0.139)
    scar=Vector3(plan.hand*r.randf_range(0.43,1.0),r.randf_range(-0.54,0.67),r.randf_range(-0.63,0.65))
    step_axis=Vector3(r.randf_range(-0.65,0.65),1,r.randf_range(-0.85,0.85))
    yaw=r.randf_range(-0.45,0.45)
    variant=r.randf()
    strata=Vector3(r.randf(),r.randf(),r.randf())
    split_dir=Vector2.from_angle(0.84+3.99*strata.z)
    _break(Vector3(r.randf_range(-0.16,0.16),1,r.randf_range(-0.16,0.18)),0.89,0.05)
    _break(Vector3(r.randf_range(-0.82,0.71),-1,r.randf_range(-0.59,0.72)),0.96,0.87)
    var count := r.randi_range(7,10)
    for i in count:
        var a := TAU*(i+r.randf_range(-0.28,0.28))/count+yaw
        var n := Vector3(cos(a),r.randf_range(-0.48,0.34),sin(a))
        var d := r.randf_range(0.78,1.04)
        _break(n,d,0.08 if r.randf()<0.47 else r.randf_range(0.63,1.0))
        n.y=r.randf_range(-1.72,-0.43)
        _break(n,r.randf_range(0.66,1.10),r.randf_range(0.03,1.0))
        n.y=r.randf_range(0.56,1.82)
        _break(n,r.randf_range(0.82,1.11),r.randf_range(0.12,0.64))
    surface.resize(RES*RES)
    surface.fill(-10.0)
    contact.resize(surface.size())
    for axis: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
        _wall(axis)
        _wall(-axis)
    _smooth()

func _break(n: Vector3, d: float, old: float) -> void:
    breaks.append(n.normalized()/d)
    weather.append(old)

func _wall(axis: Vector3) -> void:
    var u := Vector3(axis.z,axis.x,axis.y)
    var v := axis.cross(u)
    var points := PackedVector3Array()
    var colors := PackedColorArray()
    var line := GRID+1
    for j in line:
        for i in line:
            var dir := (axis*GRID+u*(2*i-GRID)+v*(2*j-GRID)).normalized()
            var limit := 0.0
            var crust := 0.0
            for k in breaks.size():
                var t := breaks[k].dot(dir)
                if t>limit:
                    limit=t
                    crust=weather[k]
            var q := dir/(lerpf(limit,1.0,0.38) if bomb else limit)
            var band := noise.get_noise_3dv(q*2.7)
            var grit := noise.get_noise_3dv(q*10.8)
            var large := noise.get_noise_3dv(q*1.1+strata*7.0)
            var line_a := q.dot(scar)+0.13*band
            var line_b := q.dot(step_axis)*1.71+0.12*band+variant
            var split := smoothstep(-0.065,0.018,line_a+0.32)-smoothstep(0.20,0.29,line_a)
            var gash := absf(fposmod(line_b+large*0.22,1.19)-0.58)
            var seam := smoothstep(0.112,0.019,gash)*0.056
            var rough := 0.39+0.65*crust
            var relief := 0.081*large+band*0.044+grit*0.029*rough-seam+lift*(split-0.48)
            var p := q*(1.0+relief)
            p.x+=0.23*p.y*yaw+0.021*band
            p.z+=0.06*p.y+0.023*large
            p.y+=0.014*grit+0.031*band-0.90
            if bomb:
                # The back remains convex. Pull the broken face inwards,
                # leaving the old skin as a ragged, discontinuous lip.
                var radial := Vector2(q.x+0.063*large,q.z-0.074*band).length()
                var bowl := 1.0-smoothstep(0.38,0.94,radial+0.048*band)
                var rim := smoothstep(0.52,0.87,radial+0.11*large)
                var front := smoothstep(-0.19,0.39,q.y)
                var along := Vector2(q.x,q.z).dot(split_dir)
                var torn := smoothstep(0.29,0.70,along+0.19*band)
                var ridge := 0.39+0.38*large-0.18*along
                p.y+=front*(0.12+rim*ridge-bowl*1.04+0.16*band-1.10*torn)
                var chip := smoothstep(0.64,1.06,along+0.14*grit)
                p.x-=split_dir.x*chip*0.16
                p.z-=split_dir.y*chip*0.16
                crust=clampf(0.91*rim+0.41*crust+0.20*band-0.61*torn,0.0,1.0)
            points.append(p*size)
            colors.append(Color(clampf(crust+0.25*band,0.0,1.0),0.50+large*0.47,
                    0.50+grit*0.42,clampf(0.49+relief*2.5,0.0,1.0)))
    for j in GRID:
        for i in GRID:
            var a := i+j*line
            var b := a+1
            var c := a+line
            var d := c+1
            if points[a].distance_squared_to(points[d])<points[c].distance_squared_to(points[b]):
                _tri(points,colors,a,b,d)
                _tri(points,colors,a,d,c)
            else:
                _tri(points,colors,a,b,c)
                _tri(points,colors,c,b,d)

func _tri(points: PackedVector3Array, colors: PackedColorArray, i: int, j: int, k: int) -> void:
    var a := points[i]
    var b := points[j]
    var c := points[k]
    var n := (b-a).cross(c-a).normalized()
    if n.y>0.0001: _raster(a/size,b/size,c/size)
    n=axes*n
    slab.vertex(axes*a,n,colors[i])
    slab.vertex(axes*c,n,colors[k])
    slab.vertex(axes*b,n,colors[j])

# One accumulator across all six charts keeps the eroded edges continuous.
func _smooth() -> void:
    var mean := {}
    var pts := slab.positions
    for i in pts.size():
        var p := pts[i]
        mean[p]=mean.get(p,Vector3.ZERO)+slab.normals[i]
    for i in pts.size():
        var m: Vector3=mean[pts[i]].normalized()
        var n := slab.normals[i]
        slab.normals[i]=n.lerp(m,0.70*smoothstep(0.16,0.85,m.dot(n))).normalized()

static func _tex(p: Vector3) -> Vector2:
    return (Vector2(p.x,p.z)/2.96+Vector2(0.5,0.5))*RES-Vector2(0.5,0.5)

func _raster(a: Vector3, b: Vector3, c: Vector3) -> void:
    var p := _tex(a)
    var q := _tex(b)
    var r := _tex(c)
    var u := q-p
    var v := r-p
    var det := u.cross(v)
    if absf(det)<0.00001: return
    var first := (p.min(q).min(r)).ceil().max(Vector2.ZERO)
    var last := (p.max(q).max(r)).floor().min(Vector2(RES-1,RES-1))
    for y in range(int(first.y),int(last.y)+1):
        for x in range(int(first.x),int(last.x)+1):
            var w := Vector2(x,y)-p
            var f := w.cross(v)/det
            var g := u.cross(w)/det
            if f< -0.0001 or g< -0.0001 or f+g>1.0001: continue
            var ix := x+y*RES
            surface[ix]=maxf(surface[ix],a.y+f*(b.y-a.y)+g*(c.y-a.y))

func bake() -> void:
    var pixels := PackedByteArray()
    pixels.resize(surface.size()*2)
    for i in surface.size():
        pixels[2*i]=clampi(roundi(193.0+surface[i]*79.0),0,255)
        pixels[2*i+1]=contact[i]
    var img := Image.create_from_data(RES,RES,false,Image.FORMAT_RG8,pixels)
    height_map=ImageTexture.create_from_image(img)

func height(x: float,z: float) -> float:
    var pos := _tex(Vector3(x,0,z)/size).round()
    return size.y*surface[clampi(int(pos.x),0,RES-1)+clampi(int(pos.y),0,RES-1)*RES]

# Snap the small roots to a real point on the rasterised triangle.
func root_at(x: float,z: float) -> Vector3:
    var uv := _tex(Vector3(x,0,z)/size).round()
    var q := ((uv+Vector2(0.5,0.5))/RES-Vector2(0.5,0.5))*2.96
    return Vector3(q.x*size.x,height(x,z),q.y*size.z)

func shade(p: Vector3, radius: float) -> void:
    var uv := _tex(p/size)
    var rad := Vector2(1.0/size.x,1.0/size.z)*(radius*RES/2.96)
    var first := (uv-2.1*rad).floor().max(Vector2.ZERO)
    var last := (uv+2.1*rad).ceil().min(Vector2(RES-1,RES-1))
    for y in range(int(first.y),int(last.y)+1):
        for x in range(int(first.x),int(last.x)+1):
            var i := y*RES+x
            var dist := ((Vector2(x,y)-uv)/rad).length_squared()
            dist+=pow((surface[i]*size.y-p.y)/(1.31*radius),2.0)
            var shadow := roundi(194.0*(1.0-smoothstep(0.17,4.0,dist)))
            contact[i]=maxi(contact[i],shadow)

func attach(material: ShaderMaterial) -> void:
    material.set_shader_parameter("bed_inv",axes.transposed())
    material.set_shader_parameter("bed_size",size)
    material.set_shader_parameter("bed_top",height_map)
    material.set_shader_parameter("bed_seed",strata)
    material.set_shader_parameter("host",skin)
    material.set_shader_parameter("grit_map",GRIT)
    material.set_shader_parameter("cleft_map",FAULTS)

func material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=_basalt
    attach(mat)
    return mat
