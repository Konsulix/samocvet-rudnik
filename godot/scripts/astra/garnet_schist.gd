## A broken, folded piece of schist. All construction coordinates on the
## upper bed are in the same frame used by the refracted rays.
extends RefCounted

const Inclusions := preload("res://scripts/astra/common/inclusions.gd")

const Batch := preload("res://scripts/astra/batch.gd")
const SEGMENTS := 72
const RINGS := 21

var frame: Basis
var growth_span: Vector2
var width: float
var depth: float
var thickness: float
var phase: float
var strike: float
var pale: float
var marble: float
var block: float
var limonite := {}
var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var rock := Batch.new()
var rim := PackedVector3Array()
var lip_ring := PackedVector3Array()
var top_count := 0

func _init(seed_v: int, slope: Basis, size: Vector3, margin := Vector2(1.27,1.43), frame_only := false) -> void:
    rng.seed = seed_v ^ 0x7d352ce6
    frame = slope
    # Keep the original bed coordinates for every crystal and the fold
    # beneath it. Only the broken perimeter moves outwards.
    growth_span = Vector2(size.x,size.z)
    width = size.x*margin.x
    thickness = size.y
    depth = size.z*margin.y
    phase = rng.randf_range(0.0,6.28)
    strike = rng.randf_range(-0.25,0.25)
    pale = rng.randf()
    marble = smoothstep(0.65,0.93,pale)
    block = 0.46*marble + 0.54*smoothstep(-0.74,0.82,sin(phase*1.76))
    thickness *= 0.90+0.54*block
    relief.seed = rng.randi_range(-10000000,10000000)
    relief.frequency = rng.randf_range(2.5,4.6)
    relief.fractal_octaves = 4
    relief.fractal_gain = 0.55
    if not frame_only: _carve()

func elevation(x: float, z: float) -> float:
    return (0.088+0.061*block)*relief.get_noise_2d(x,z) + 0.036*sin(5.3*x+3.1*z+phase) \
        + 0.054*cos(3.2*z-1.6*x+phase) - 0.085*pow(x/growth_span.x,2.0) - 0.035*pow(z/growth_span.y,2.0)

func point(x: float, z: float) -> Vector3:
    var p := Vector2(x,z)*growth_span
    return frame*Vector3(p.x,elevation(p.x,p.y),p.y)

func _make_outline() -> void:
    # Broken edges with very different lengths, subdivided for smaller chips.
    var corners := PackedVector2Array()
    for i in 12:
        var a := TAU*(i+rng.randf_range(-0.33,0.33))/12.0
        var v := Vector2.from_angle(a)*rng.randf_range(0.83,1.08)
        var shear := v.rotated(phase)
        var edge := maxf(absf(shear.x),absf(shear.y))
        v *= lerpf(1.0,clampf(0.90/edge,0.95,1.16),block)
        corners.append(v*Vector2(width,depth))
    for j in corners.size():
        for k in 6:
            var u := corners[j-1].lerp(corners[j],k/6.0)
            var r := rng.randf_range(0.958,1.037)
            rim.append(Vector3(u.x*r,0,u.y*r))

func _facet(a: Vector3, b: Vector3, c: Vector3, shade: Color) -> void:
    # Follow the winding of the whole shell, even on an undercut lip.
    rock.triangle(a,b,c,(b-a).cross(c-a),shade)

func _join(prev: PackedVector3Array, ring: PackedVector3Array, value: float) -> void:
    for j in SEGMENTS:
        var shade := Color(clampf(value+rng.randf_range(-0.14,0.14),0.03,1.0),rng.randf(),0.0)
        if rng.randf()<0.5:
            _facet(prev[j-1],prev[j],ring[j],shade)
            _facet(ring[j],ring[j-1],prev[j-1],shade)
        else:
            _facet(prev[j-1],prev[j],ring[j-1],shade)
            _facet(ring[j],ring[j-1],prev[j],shade)

func _carve() -> void:
    _make_outline()
    var prev := PackedVector3Array()
    prev.resize(SEGMENTS)
    prev.fill(point(0,0))
    for i in range(1,RINGS+1):
        var ring := PackedVector3Array()
        for j in SEGMENTS:
            var fraction := (i+rng.randf_range(-0.31,0.31))/RINGS
            var p := rim[j]*fraction
            p.y = elevation(p.x,p.z) + rng.randf_range(-0.013,0.013)
            ring.append(frame*p)
        _join(prev,ring,0.65)
        prev = ring
    lip_ring = prev
    top_count = rock.positions.size()
    var drift := Vector3(rng.randf_range(-0.37,0.37),0,rng.randf_range(-0.19,0.15))
    var ridge := rng.randf_range(0.13,0.51)
    var skew := rng.randf_range(-0.31,0.31)
    var layers := rng.randi_range(13,20)-roundi(5.0*block)
    for k in range(1,layers+1):
        var t := k/float(layers)
        var toe := smoothstep(0.69,1.0,t)
        var r := 1.0-0.35*pow(t,1.9+block*1.1) + 0.05*sin(PI*t) + rng.randf_range(-0.043,0.038)
        var ring := PackedVector3Array()
        for j in SEGMENTS:
            var edge := rim[j]
            var warp := relief.get_noise_3d(edge.x*0.68,edge.z,t*0.72)
            var cleft := maxf(0.0,cos(phase+2.6*edge.x+2.9*edge.z+0.67*t))
            var w := r + 0.122*warp + rng.randf_range(-0.031,0.031)
            w -= (0.06+0.28*block)*cleft*cleft*sin(PI*t)
            var p := edge*maxf(0.31,w) + drift*(t*t)
            var down := t*thickness*(0.83+skew*edge.x+0.13*edge.z)
            var fold := ridge * (0.32*warp+strike*edge.x)*sin(PI*t)
            p.y = lerpf((1.0-t)*elevation(edge.x,edge.z)-down+fold,_sole(p,drift,skew),toe)
            p.y += rng.randf_range(-0.015,0.015)
            ring.append(frame*p)
        _join(prev,ring,0.54-0.32*t)
        prev = ring
    _bottom(prev,drift,skew)

# Across the underside, folds follow the fractured bed in XZ instead
# of repeating the same irregularities on every concentric outline.
func _sole(p: Vector3, drift: Vector3, skew: float) -> float:
    var u := (p.x-drift.x)/width
    var v := (p.z-drift.z)/depth
    var reach := u*u+v*v
    var split := relief.get_noise_2d(0.97*p.x+phase,1.26*p.z)
    var cleft := absf(sin(p.x*4.7+p.z*2.35+0.62*split+phase))
    return -thickness*(1.024-0.41*reach+0.39*skew*u+0.081*v)+0.116*split-0.048*cleft

# Triangulate a jittered disc, then map its perimeter to the exact
# irregular rim. Every side edge is shared and the interior has no pole.
func _bottom(prev: PackedVector3Array, drift: Vector3, skew: float) -> void:
    var disc := PackedVector2Array()
    var points := prev.duplicate()
    var inv := frame.transposed()
    for j in SEGMENTS:
        disc.append(Vector2.from_angle(j*TAU/SEGMENTS))
    for x in range(-13,14):
        for z in range(-13,14):
            var q := Vector2(x+rng.randf_range(-0.42,0.42),z+rng.randf_range(-0.42,0.42))/13.0
            var r := q.length()
            if r>0.947:
                continue
            var u := fposmod(q.angle(),TAU)*SEGMENTS/TAU
            var j := floori(u)
            var edge := inv*prev[j].lerp(prev[(j+1)%SEGMENTS],u-j)
            var p := drift.lerp(edge,r)
            p.y = _sole(p,drift,skew)+rng.randf_range(-0.017,0.017)
            disc.append(q)
            points.append(frame*p)
    var triangles := Geometry2D.triangulate_delaunay(disc)
    for j in range(0,triangles.size(),3):
        var a := triangles[j]
        var b := triangles[j+1]
        var c := triangles[j+2]
        var tone := Color(rng.randf_range(0.19,0.41),0,0)
        if (disc[b]-disc[a]).cross(disc[c]-disc[a])>0.0:
            _facet(points[a],points[b],points[c],tone)
        else:
            _facet(points[a],points[c],points[b],tone)

func bind(mat: ShaderMaterial, centers: PackedVector4Array) -> void:
    Inclusions.iron(mat,limonite)
    mat.set_shader_parameter("stone",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("cores",centers)
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("shelf",Vector4(width,depth,strike,pale))
    mat.set_shader_parameter("phase",phase)

# Rasterise the exposed surface on the worker. Zero denotes the silhouette
# exterior. A ray can meet the bed on either leg of an internal reflection.
func profile() -> ImageTexture:
    const SIDE := 96
    var heights := PackedByteArray()
    heights.resize(SIDE*SIDE)
    var scale := Vector3(SIDE/(width*2.52),425.0,SIDE/(depth*2.52))
    var shift := Vector3(47.5,145.0,47.5)
    var inverse := frame.transposed()
    var verts := rock.positions
    for k in range(0,top_count,3):
        var a := (inverse*verts[k])*scale+shift
        var b := (inverse*verts[k+1])*scale+shift
        var c := (inverse*verts[k+2])*scale+shift
        var low := a.min(b).min(c).ceil()
        var high := a.max(b).max(c).floor()
        b -= a
        c -= a
        var area := b.x*c.z-b.z*c.x
        if absf(area)<0.00001:
            continue
        b /= area
        c /= area
        for z in range(maxi(0,int(low.z)),mini(SIDE,int(high.z)+1)):
            for x in range(maxi(0,int(low.x)),mini(SIDE,int(high.x)+1)):
                var u := (x-a.x)*c.z-(z-a.z)*c.x
                var v := (z-a.z)*b.x-(x-a.x)*b.z
                if u>=-0.0001 and v>=-0.0001 and u+v<=1.0001:
                    var i := z*SIDE+x
                    var h := a.y+area*(b.y*u+c.y*v)
                    heights[i] = clampi(roundi(h),maxi(1,heights[i]),255)
    return ImageTexture.create_from_image(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_R8,heights))

func finish(parent: Node3D, centers: PackedVector4Array) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/garnet_schist.gdshader")
    bind(mat,centers)
    rock.finish(parent,"Schist",mat,"base")
    parent.set_meta("rock_mineral","marble" if marble>=0.5 else "schist")
