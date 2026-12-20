## A piece of a jointed vein, or the inward-growing wall of a split nodule.
## The two use the same local datum. y is depth, xz lies in the growth face.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SEGMENTS := 156
const WALL := 24
const HEEL := 17
const TEXELS := 160
const STONE := "res://assets/textures/%s/%s_%s_1k.jpg"
const FIELDS := "res://assets/astra/amethyst2_fields.png"

var geode: bool
var rock_kind: String
var size: Vector2
var thickness: float
var basis: Basis
var mouth: float
var phase: float
var hollow: float
var shear: Vector2
var joint: Vector4
var parting: Vector4
var cuts := PackedVector4Array()
var broad := FastNoiseLite.new()
var grit := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var local := PackedVector3Array()
var diffuse := PackedVector3Array()
var cavity := PackedFloat32Array()
var params := PackedVector2Array()
var tris := PackedInt32Array()
var roots := PackedVector4Array()
var material: ShaderMaterial
var mesh := Batch.new()
var growth_face := TriangleMesh.new()
var outer_wall := TriangleMesh.new()
var top_end := 0
var profile: ImageTexture
var flags: Vector4
var area: Vector2
var rock_map: String

func _init(seed_v: int, kind: String, share: String, nodule: bool) -> void:
    geode = nodule
    rock_kind = kind
    rng.seed = seed_v ^ 0x43d826c1
    broad.seed = rng.randi()
    broad.frequency = 2.27
    broad.fractal_octaves = 3
    grit.seed = rng.randi()
    grit.frequency = 10.1
    grit.fractal_octaves = 3
    phase = _f(-3.13,3.13)
    flags = Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf())
    shear = Vector2(_f(-0.25,0.25),_f(-0.17,0.17))
    if geode:
        size = Vector2(_f(0.94,1.14),_f(1.05,1.37))
        thickness = _f(0.84,1.07)
        hollow = thickness*_f(0.59,0.76)
        thickness *= 1.084
        mouth = {"compact":0.897,"medium":0.811,"wide":0.731}[share]
        basis = Basis(Vector3.BACK,_f(-0.48,0.48))*Basis(Vector3.RIGHT,_f(0.90,1.18))
        basis = Basis(Vector3.UP,_f(0.19,0.48)*(-1 if flags.w<0.5 else 1))*basis
    else:
        size = Vector2(_f(0.946,1.07),_f(0.619,0.779))
        thickness = _f(0.476,0.65)
        basis = Basis(Vector3.BACK,_f(-0.213,0.213))*Basis(Vector3.RIGHT,_f(0.096,0.274))
        basis *= Basis(Vector3.UP,_f(-0.39,0.39))
        if share=="compact": size *= Vector2(0.912,0.934)
        if share=="medium":
            size *= Vector2(1.144,1.216)
            thickness += 0.051
        if share=="wide":
            size *= Vector2(1.38,1.51)
            thickness += 0.118
    area = 2.82*size
    var number := rng.randi_range(7,11)
    for i in number:
        var n := Vector2.from_angle(phase+TAU*(i+_f(-0.23,0.23))/number)
        cuts.append(Vector4(n.x,n.y,_f(0.813,1.081),_f(-0.10,0.38)))
    var dip := Vector3(_f(0.39,1.0)*(-1 if rng.randf()<0.5 else 1),_f(0.34,1.0),_f(-0.6,0.6)).normalized()
    joint = Vector4(dip.x,dip.y,dip.z,_f(-0.25,0.43))
    parting = Vector4(_f(-0.29,0.29),1.0,_f(-0.26,0.26),thickness*_f(0.25,0.67))
    rock_map = "marble_cliff_05" if rock_kind=="quartzite" else "rock_face_03"

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

# A geode has a lobed outline. A quarried fragment is bounded by several
# oblique fracture planes. Neither has a circular foot or a flat underside.
func _radius(axis: Vector2, drop: float) -> float:
    if geode:
        var a := axis.angle()
        var pinch := 0.088*sin(3.0*a+phase)+0.061*sin(2.0*a+2.7*phase)
        pinch += 0.026*sin(7.0*a-phase)+0.017*sin(11.0*a+phase)
        pinch -= (0.067+0.189*flags.z)*pow(maxf(0.0,cos(a-phase)),18.0)
        return (1.0+pinch)*sqrt(maxf(0.13,1.0-0.864*pow(drop,2.89)))
    var scale := 1.15
    for plane in cuts:
        var d := axis.x*plane.x + axis.y*plane.y
        var bevel := 0.33+0.29*plane.x-0.21*plane.y
        var distance := plane.z - (0.32*drop+0.68*maxf(0.0,drop-bevel))*plane.w
        if d*scale>distance:
            scale = distance/d
    var strike := axis.dot(Vector2(cos(phase),sin(phase)))
    scale -= (0.073+0.12*flags.z)*pow(maxf(0.0,strike),24.0)
    return scale - maxf(0.0,drop-0.67)*(0.34+0.23*flags.x)

func _floor(xz: Vector2, fraction: float) -> float:
    var hills := broad.get_noise_2d(xz.x,xz.y)
    var grains := grit.get_noise_2d(xz.x,xz.y)
    if geode:
        var section := fraction/mouth
        var bed := -hollow*pow(maxf(0.0,1.0-section*section),0.625)
        var skirt := smoothstep(0.89,1.06,section)
        var broken := smoothstep(0.963,1.024,fraction)
        return bed + (0.081*hills+0.042*grains)*(1.0-0.86*skirt+0.91*broken) + xz.y*0.036
    var fault := joint.x*xz.x+joint.z*xz.y+joint.w+0.026*hills+0.009*grains
    var split := smoothstep(-0.039,0.036,fault)-0.50
    var edge := smoothstep(0.68,1.0,fraction)
    var normal := Vector2.from_angle(phase)
    var a := xz.dot(normal)
    var b := xz.dot(normal.orthogonal())
    var cut := maxf(0.0,maxf(absf(a)-0.60,0.34*a-b-0.48))
    var crest := maxf(0.0,0.12-0.37*absf(b-0.43*a-0.32))
    var noise := (0.047+0.028*edge)*hills+0.018*grains
    return noise + 0.113*split - 0.19*cut + crest - 0.016*maxf(0.0,1.0-absf(fault)*26.0)

func on_ledge(xz: Vector2, margin: float) -> Vector2:
    var q := xz/size
    var r := _radius(q.normalized(),0.0)
    var stop := maxf(0.16,r-margin/size.y)
    return q.limit_length(stop)*size

# Locate the final, piecewise-linear surface. A narrow joint can be deeper
# than a young point is tall, so evaluating the noise a second time can
# leave a bud hovering between sample sites.
func prepare() -> void:
    top_end = _stone()
    var vertices := mesh.positions.slice(0,top_end)
    var transform := Transform3D.IDENTITY.scaled(Vector3.ONE*16.0)
    growth_face.create_from_faces(transform*vertices)
    if geode:
        outer_wall.create_from_faces(transform*mesh.positions.slice(top_end))

func at(xz: Vector2) -> Vector3:
    var start := basis*Vector3(xz.x,0.47,xz.y)
    var hit := growth_face.intersect_segment(start*16.0,(start-basis.y*1.72)*16.0)
    if not hit.is_empty():
        return hit.position/16.0
    # In a very sharp indentation the polygon through sampled rim points
    # can retreat a little from the analytic outline.
    start = basis*Vector3(xz.x*0.94,0.47,xz.y*0.94)
    hit = growth_face.intersect_segment(start*16.0,(start-basis.y*1.72)*16.0)
    if not hit.is_empty(): return hit.position/16.0
    return basis*Vector3(0,_floor(Vector2.ZERO,0.0),0)

func polar(phi: float, fraction: float) -> Vector3:
    var axis := Vector2.from_angle(phi)
    var xz := size * axis * (_radius(axis,0.0)*fraction)
    return at(xz)

func _skin(axis: Vector2, r: float, t: float, under: float) -> Vector3:
    var rim := axis*size*_radius(axis,0.0)
    var xz := rim*r
    if t<=0.0:
        return Vector3(xz.x,_floor(xz,r),xz.y)
    var base := axis*size*_radius(axis,t)
    xz = (base+shear*t*(0.185 if geode else 1.0))*(1.0-under)
    var cap := _floor(rim,1.0)
    var height := cap*(1.0-t)
    var back := -thickness + 0.076*broad.get_noise_2d(xz.x-0.52,xz.y+2.1)
    if geode:
        back -= 0.111*under
    else:
        var fault := xz.dot(Vector2.from_angle(phase+0.36))
        back += 0.27*maxf(0.0,absf(fault)-0.40)+0.27*xz.dot(shear)
        back += 0.31*maxf(0.0,-0.46-xz.y-0.26*xz.x)
        back -= 0.126*under
        back = minf(back,cap-0.63*thickness-0.046)
        # One large fresh fracture, cut across the weathered outer skin.
        var diagonal := axis.dot(Vector2.from_angle(phase+2.17))
        var scoop := maxf(0.0,diagonal-0.34)
        xz -= axis*scoop*minf(t,1.0-t)*0.41*(1.0-under)
    height += back*t
    var p := Vector4(xz.x,height,xz.y,1)
    var grain := grit.get_noise_3d(xz.x,height,xz.y)
    var warp := broad.get_noise_3d(xz.x,height,xz.y)
    var step := p.dot(parting)+warp*0.041+grain*0.013
    var seam := p.dot(joint)+warp*0.032+grain*0.017
    var slot := maxf(0.0,1.0-absf(step)*16.0)
    var rift := maxf(0.0,1.0-absf(seam)*23.0)
    var wear := smoothstep(0.0,0.17,t)
    var relief := 0.021*grain+0.039*warp-0.051*rift-(0.028+0.049*flags.y)*slot
    relief += (smoothstep(-0.02,0.015,step)-0.5)*0.073
    xz += axis*(1.0-under)*relief*wear
    height += (0.014*grain-0.023*slot)*wear - 0.56*relief*under
    return Vector3(xz.x,height,xz.y)

func _tri(a: int, b: int, c: int) -> void:
    var x := local[a]
    var u := local[b]-x
    var v := local[c]-x
    var w := u.cross(v)
    if w.length_squared()<1e-16: return
    var n := w.normalized()
    diffuse[a] += n
    diffuse[b] += n
    diffuse[c] += n
    var s := u.normalized()
    var t := v.normalized()
    var l := (v-u).normalized()
    edges[a] += s+t
    edges[b] += l-s
    edges[c] -= l+t
    degree[a] += 2
    degree[b] += 2
    degree[c] += 2
    tris.append(a)
    tris.append(c)
    tris.append(b)

var edges := PackedVector3Array()
var degree := PackedInt32Array()

# Link unequal-size rings from their angular midpoints. Both poles collapse
# to a single vertex. This keeps the geode closed at the back as well.
func _zip(first: int, m: int, second: int, n: int) -> void:
    var i := 0
    var j := 0
    while i<m or j<n:
        var a := first+(i+m-1)%m
        var c := second+(j+n-1)%n
        if (2*i+1)*n <= (2*j+1)*m:
            _tri(a,first+i,c)
            i += 1
        else:
            _tri(a,second+j,c)
            j += 1

func _stone() -> int:
    var top := 42 if geode else 29
    var prev := 0
    var surface_end := 0
    for row in top+WALL+HEEL+1:
        var pole := row==0 or row==top+WALL+HEEL
        var t := clampf(float(row-top)/WALL,0,1)
        var bottom := maxf(0.0,float(row-top-WALL)/HEEL)
        var span := minf(1.0,float(row)/top)*(1.0-bottom)
        var count := 1 if pole else maxi(6,roundi(SEGMENTS*sqrt(span)))
        var start := local.size()
        for i in count:
            var a := TAU*(i+0.33*(row%2)+_f(-0.15,0.15))/count
            var r := minf(1.0,float(row)/top)
            var k := t
            var heel := bottom
            if row>0 and row<top: r += _f(-0.21,0.21)/top
            if t>0.0 and t<1.0: k += _f(-0.27,0.27)/WALL
            if bottom>0.0 and bottom<1.0: heel += _f(-0.24,0.24)/HEEL
            if geode and row<=top:
                # Allocate extra rows at the transition onto the agate lip.
                var inside := 31.0/top
                r = mouth*(r/inside) if row<=31 else mouth+(1.0-mouth)*(r-inside)/(1.0-inside)
                if row==31: r = mouth
            local.append(_skin(Vector2.from_angle(a),r,k,heel))
            params.append(Vector2(r,k+heel))
        diffuse.resize(local.size())
        edges.resize(local.size())
        degree.resize(local.size())
        if row>0: _zip(prev,start-prev,start,count)
        if row==top: surface_end = tris.size()
        prev = start
    _emit_surface()
    return surface_end

func _emit_surface() -> void:
    for i in local.size():
        diffuse[i] = diffuse[i].normalized()
        cavity.append(clampf(0.50-2.2*diffuse[i].dot(edges[i])/maxi(degree[i],1),0,1))
    for j in range(0,tris.size(),3):
        var a := local[tris[j]]
        var plane := (local[tris[j+2]]-a).cross(local[tris[j+1]]-a).normalized()
        for k in range(j,j+3):
            var i := tris[k]
            var d := diffuse[i]
            var blend := 0.83*smoothstep(0.38,0.90,d.dot(plane))
            var normal := plane.lerp(d,blend).normalized()
            var weights := d.abs()
            mesh.vertex(basis*local[i],basis*normal,Color(weights.x,weights.y,weights.z,cavity[i]),params[i])

# The glass and the stone share a compact height / occlusion texture.
# Register contact circles in the same frame as the actual triangles.
func contact(world: Vector3, radius: float, amount: float) -> void:
    var p := basis.transposed()*world
    roots.append(Vector4(p.x,p.z,radius,amount))

func _profile(end: int) -> void:
    var data := PackedByteArray()
    data.resize(TEXELS*TEXELS*2)
    var scale := Vector2.ONE*TEXELS/area
    var offset := Vector2.ONE*(0.5*TEXELS-0.5)
    var last := Vector2i.ONE*(TEXELS-1)
    for j in range(0,end,3):
        var a := local[tris[j]]
        var b := local[tris[j+1]]
        var c := local[tris[j+2]]
        var x := Vector2(a.x,a.z)*scale+offset
        var y := Vector2(b.x,b.z)*scale+offset
        var z := Vector2(c.x,c.z)*scale+offset
        var low := Vector2i(x.min(y).min(z).ceil()).max(Vector2i.ZERO)
        var high := Vector2i(x.max(y).max(z).floor()).min(last)
        var u := y-x
        var v := z-x
        var det := u.cross(v)
        if absf(det)<1e-8: continue
        for row in range(low.y,high.y+1):
            for col in range(low.x,high.x+1):
                var p := Vector2(col,row)-x
                var s := p.cross(v)/det
                var t := u.cross(p)/det
                if s < -0.0001 or t < -0.0001 or s+t > 1.0001: continue
                var h := a.y+s*(b.y-a.y)+t*(c.y-a.y)
                data[2*(row*TEXELS+col)] = clampi(roundi(192.0+192.0*h),1,255)
    for disk in roots:
        var center := Vector2(disk.x,disk.y)*scale+offset
        var span := disk.z*scale
        var low := Vector2i((center-span).floor()).max(Vector2i.ZERO)
        var high := Vector2i((center+span).ceil()).min(last)
        for y in range(low.y,high.y+1):
            for x in range(low.x,high.x+1):
                var d := 1.0-((Vector2(x,y)-center)/span).length_squared()
                if d<=0.0: continue
                var n := 2*(y*TEXELS+x)+1
                data[n] = roundi(lerpf(data[n],255.0,minf(1.0,d*d*disk.w)))
    profile = ImageTexture.create_from_image(Image.create_from_data(TEXELS,TEXELS,false,Image.FORMAT_RG8,data))

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("fields",load(FIELDS))
    mat.set_shader_parameter("slab",basis.transposed())
    if profile: mat.set_shader_parameter("profile",profile)
    mat.set_shader_parameter("bed_extent",area)
    mat.set_shader_parameter("stone",load(STONE%[rock_map,rock_map,"diff"]))
    mat.set_shader_parameter("kind",["quartzite","basalt","rhyolite"].find(rock_kind))
    mat.set_shader_parameter("mouth",mouth)
    mat.set_shader_parameter("phase",phase)

# Rasterise once, after the surveyed fibre clusters have marked their roots.
func finish_profile(glass: ShaderMaterial) -> void:
    _profile(top_end)
    material.set_shader_parameter("profile",profile)
    glass.set_shader_parameter("profile",profile)

func build(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/amethyst2_bed.gdshader")
    bind(mat)
    mat.set_shader_parameter("relief",load(STONE%[rock_map,rock_map,"nor_gl"]))
    mat.set_shader_parameter("joint",joint)
    mat.set_shader_parameter("parting",parting)
    mat.set_shader_parameter("flags",flags)
    material = mat
    mesh.finish(parent,"Lode",mat,"base")
