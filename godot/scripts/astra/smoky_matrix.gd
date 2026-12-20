## A torn block of country rock. All fracture triangles share their displaced
## edge vertices, from the sloping ledge down to the last splinter of the keel.
extends RefCounted

const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const MARBLE := "res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"
const RELIEF := "res://assets/textures/marble_cliff_05/marble_cliff_05_nor_gl_1k.jpg"
const GRANITE := "res://assets/textures/rock_04/rock_04_diff_1k.jpg"
const MAP_SIZE := 192
const SPAN := 2.50

var batch := Batch.new()
var rng := RandomNumberGenerator.new()
var plan: Layout
var rough := FastNoiseLite.new()
var points := PackedVector3Array()
var depths := PackedFloat32Array()
var actual := PackedVector3Array()
var cracks := PackedFloat32Array()
var splits := {}
var facets := PackedInt32Array()
var freshness := PackedFloat32Array()
var contact := PackedByteArray()
var lip := PackedVector3Array()

func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _point(p: Vector2,depth: float) -> int:
    var v := Vector3(p.x,-plan.thickness*depth,p.y)
    points.append(v)
    depths.append(depth)
    var ridge := rough.get_noise_3dv(v)
    var cross := rough.get_noise_3dv(1.48*v+Vector3(23,1.3,-4.7))
    var slip := rough.get_noise_3dv(3.21*v+Vector3(0,0,9.3))
    var grain := rough.get_noise_3dv(v*6.92)
    var shift := Vector2(0.043*cross+0.007*slip,0.037*ridge-0.006*slip)
    var waviness := 0.054*ridge + 0.017*cross + 0.016*slip + 0.004*grain
    var lip := smoothstep(0.0,0.4,depth)
    var q := p+shift*(0.62+lip*0.5)
    var y := plan.top(q)+v.y + waviness*(0.64+0.34*lip)
    actual.append(Vector3(q.x,y,q.y))
    cracks.append(clampf(0.58+0.36*slip+0.28*grain+0.28*ridge,0.0,1.0))
    return points.size()-1

func _split(a: int,b: int) -> int:
    var key := Vector2i(mini(a,b),maxi(a,b))
    if splits.has(key): return splits[key]
    var p := (points[a]+points[b])*0.5
    var index := _point(Vector2(p.x,p.z),(depths[a]+depths[b])*0.5)
    splits[key] = index
    return index

func _divide(a: int,b: int,c: int,level: int,new_break: float) -> void:
    if level>0:
        var ab := _split(a,b)
        var bc := _split(b,c)
        var ca := _split(c,a)
        _divide(a,ab,ca,level-1,new_break)
        _divide(ab,b,bc,level-1,new_break)
        _divide(ca,bc,c,level-1,new_break)
        _divide(ab,bc,ca,level-1,new_break)
        return
    facets.append(a)
    facets.append(b)
    facets.append(c)
    freshness.append(new_break)

func _quad(a: int,b: int,c: int,d: int,fresh: float) -> void:
    if rng.randf()<0.5:
        _divide(a,b,c,4,fresh)
        _divide(a,c,d,4,fresh)
    else:
        _divide(a,b,d,4,fresh)
        _divide(b,c,d,4,fresh)

## Keep the thin, broken lip over the feet of outlying juveniles. A long
## chord between two points on a compact rim can otherwise shear a root.
## Only the affected sector of the rock moves. The growth stays in place.
func _brace(ring: PackedInt32Array,margin: float) -> void:
    var expansion := PackedFloat32Array()
    expansion.resize(ring.size())
    expansion.fill(1.0)
    for k in ring.size():
        var a := points[ring[k-1]]
        var b := points[ring[k]]
        var outward := Vector2(b.z-a.z,a.x-b.x).normalized()
        var reach := Vector2(a.x,a.z).dot(outward)
        if reach<0.24: continue
        var need := reach
        for cut in plan.prisms:
            if cut.crown.w>0.5: continue
            var root := Vector2(cut.origin.x,cut.origin.z)
            need = maxf(need,root.dot(outward)+cut.radius*margin+0.026)
        var factor := minf(1.25,need/reach)
        expansion[k-1] = maxf(expansion[k-1],factor)
        expansion[k] = maxf(expansion[k],factor)
    for k in ring.size():
        if expansion[k]<=1.0: continue
        var v := points[ring[k]]
        ring[k] = _point(Vector2(v.x,v.z)*expansion[k],depths[ring[k]])

# Follow the displaced edges of the top shelf, including the four levels
# of subdivision already produced by _quad. Never approximate it by an ellipse.
func _lip(a: int,b: int,level: int) -> void:
    if level==0:
        lip.append(actual[a])
        return
    var mid: int = splits[Vector2i(mini(a,b),maxi(a,b))]
    _lip(a,mid,level-1)
    _lip(mid,b,level-1)

func _block() -> void:
    var count := rng.randi_range(8,12)
    var shelves: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array(),
            PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
    var rotation := _range(-0.45,0.45)
    var slip := Vector2(_range(-0.24,0.24),_range(-0.16,0.16))
    var exponent := _range(0.67,1.04)
    var drop := Vector2(_range(-0.24,0.24),_range(-0.22,0.22))
    var peak := _point(slip*0.26,0.0)
    var keel := _point(1.47*slip,_range(1.04,1.41))
    for k in count:
        var a := TAU*(k+_range(-0.206,0.206))/count+rotation
        var unit := Vector2(cos(a),sin(a))
        var outline := Vector2(pow(absf(unit.x),exponent)*signf(unit.x),
                pow(absf(unit.y),exponent)*signf(unit.y))
        var p := outline*plan.size*_range(0.918,1.075)
        var tilt := unit.dot(drop)
        var jag := _range(0.57,1.05)
        shelves[0].append(_point(p*_range(0.39,0.66),0))
        shelves[1].append(_point(p,_range(-0.048,0.10)))
        shelves[2].append(_point(p*_range(0.87,1.075)+slip*0.28,_range(0.14,0.37)+0.29*tilt))
        shelves[3].append(_point(p*jag+slip*0.76,_range(0.59,0.91)+tilt))
        shelves[4].append(_point(p*jag*_range(0.32,0.86)+slip,_range(0.94,1.15)+tilt))
    _brace(shelves[1],0.87)
    _brace(shelves[2],1.00)
    for k in count:
        # Clockwise when seen from outside. Preserve the parent winding on
        # tiny overhangs, where an outward radial test would flip triangles.
        _divide(peak,shelves[0][k-1],shelves[0][k],4,0.0)
        for level in 4:
            var u := shelves[level]
            var v := shelves[level+1]
            var fresh := 0.0
            if level==1: fresh = _range(0.04,0.61)
            if level>1: fresh = _range(0.33,1.0)
            _quad(u[k-1],v[k-1],v[k],u[k],fresh)
        _divide(keel,shelves[4][k],shelves[4][k-1],4,_range(0.29,0.85))
        _lip(shelves[1][k-1],shelves[1][k],4)

func _assemble() -> void:
    for k in freshness.size():
        var i := facets[k*3]
        var j := facets[k*3+1]
        var l := facets[k*3+2]
        var normal := (actual[l]-actual[i]).cross(actual[j]-actual[i])
        if normal.length_squared()<1e-18: continue
        normal = normal.normalized()
        for v in [i,j,l]:
            batch.vertex(actual[v],normal,Color(clampf(1.0-depths[v]*0.69,0,1),
                    freshness[k],cracks[v]),Vector2(depths[v],0))

# An R8 imprint of the growths. Mark the elliptical intersection of a
# tilted prism and the shelf, including the small second generation. The
# same map guides the broken grains that collect in those crevices.
func _stamp(center: Vector2,axis: Vector2,radius: float,weight: float) -> void:
    var across := MAP_SIZE/SPAN
    var p := (center+axis*radius*0.17+Vector2(0.13,-0.08)*radius)*across+Vector2.ONE*(MAP_SIZE-1)*0.5
    var size := maxf(0.72,radius*across)
    var stretch := minf(0.67,axis.length_squared())
    var extent := size*(1.97+1.63*stretch)
    var from_x := maxi(0,floori(p.x-extent))
    var to_x := mini(MAP_SIZE,ceili(p.x+extent))
    var from_y := maxi(0,floori(p.y-extent))
    var to_y := mini(MAP_SIZE,ceili(p.y+extent))
    var d := axis.normalized()
    var scale2 := 1.0/(size*size)
    for y in range(from_y,to_y):
        for x in range(from_x,to_x):
            var q := Vector2(x,y)-p
            var lean := q.dot(d)
            var dist := (q.length_squared()-lean*lean*stretch)*scale2
            if dist>3.64: continue
            var i := y*MAP_SIZE+x
            var amount := 1.0-smoothstep(0.39,3.64,dist)
            var shadow := roundi(weight*amount*amount*255.0)
            contact[i] = maxi(contact[i],shadow)

func _contact_field() -> void:
    contact.resize(MAP_SIZE*MAP_SIZE)
    for cut in plan.prisms:
        if cut.crown.w>0.5: continue
        var q := Vector2(cut.origin.x,cut.origin.z)
        var d := Vector2(cut.frame.y.x,cut.frame.y.z)
        var rate := maxf(0.29,cut.frame.y.y-plan.slope.dot(d))
        var t := clampf((plan.top(q)-cut.origin.y)/rate,0.0,cut.height*cut.radius)
        _stamp(q+t*d,d,cut.radius,1.0)
    if plan.guest!=Layout.Guest.NONE:
        _stamp(plan.visitor,Vector2(0,0.39),0.212,0.97)

func _chip(p: Vector3,n: Vector3,size: float,angle: float,aged: float) -> void:
    # A short angular fragment with one clean, tilted cleavage face. Its
    # lower apex is buried in the exact source triangle, not a height guess.
    var u := Vector3(cos(angle),0,sin(angle))
    var v := n.cross(u).normalized()
    u = v.cross(n)
    var flat := _range(0.34,0.91)
    var height := _range(0.27,0.91)
    var center := p+n*size*height*0.62
    var skew := _range(-0.49,0.43)*height
    var cap := PackedVector3Array()
    var rim := PackedVector3Array()
    var sides := rng.randi_range(4,6)
    var k := _range(-0.5,0.5)
    for j in sides:
        var theta := (j+_range(-0.14,0.14))*TAU/sides+k
        var edge := u*cos(theta)+v*sin(theta)*flat
        rim.append(p+edge*size*_range(0.82,1.25)-n*size*0.24)
        cap.append(center+(edge+n*skew*cos(theta))*size*_range(0.6,0.98))
    var shade := Color(0.97,aged,_range(0.27,0.89))
    var light := _range(0.26,0.93)
    for j in sides:
        var side := (rim[j]+rim[j-1])*0.5-p+n*size*0.24
        batch.triangle(p-n*size,rim[j-1],rim[j],-n,shade,Vector2(0.035,0.13))
        batch.triangle(rim[j-1],rim[j],cap[j-1],side,shade,Vector2(0,0.21))
        batch.triangle(cap[j-1],rim[j],cap[j],side,shade,Vector2(0,0.21))
        batch.triangle(cap[j-1],cap[j],center,n,shade,Vector2(0,light))

func _scree() -> void:
    var strata := _range(-PI,PI)
    var fraction := _range(0.59,1.14)
    for k in freshness.size():
        var i := facets[k*3]
        if depths[i]>0.12 or rng.randf()>0.44: continue
        var a := actual[i]
        var b := actual[facets[k*3+1]]
        var c := actual[facets[k*3+2]]
        var n := (c-a).cross(b-a).normalized()
        if n.y<0.56: continue
        var p := (a+b+c)/3.0
        var q := Vector2(p.x,p.z)
        var cell := Vector2i((q/SPAN+Vector2.ONE*0.5)*MAP_SIZE)
        if mini(cell.x,cell.y)<0 or maxi(cell.x,cell.y)>=MAP_SIZE: continue
        var ink := contact[cell.x+cell.y*MAP_SIZE]/255.0
        if ink>0.97: continue
        var pocket := smoothstep(0.018,0.48,ink)
        var weather := rough.get_noise_2dv(q*1.52+Vector2(3.2,-4.73))
        var breakage := smoothstep(0.13,0.69,weather)
        var edge := 1.0-smoothstep(0.63,0.98,(q/plan.size).length())
        var chance := (0.014+0.29*pocket+0.46*breakage)*fraction*edge
        if rng.randf()>=chance: continue
        var chip_size := _range(0.013,0.045)*(1.0+0.32*breakage)
        var turn := strata+_range(-0.54,0.54)+0.64*weather
        _chip(p,n,chip_size,turn,clampf(0.43+0.42*weather+_range(-0.19,0.19),0,1))
        _stamp(q,Vector2.ZERO,chip_size,0.54)

func make(seed_v: int,layout: Layout) -> void:
    plan = layout
    rng.seed = seed_v ^ 0x6451d6b7
    rough.seed = rng.randi_range(1,2100000000)
    rough.noise_type = FastNoiseLite.TYPE_SIMPLEX
    rough.fractal_octaves = 2
    rough.frequency = _range(2.48,3.54)
    _block()
    _assemble()
    _contact_field()
    _scree()

func shadow(point: Vector3,radius: float,factor: float) -> void:
    _stamp(Vector2(point.x,point.z),Vector2.ZERO,radius,factor)

func material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/smoky_matrix.gdshader")
    mat.set_shader_parameter("bedrock",load(MARBLE))
    mat.set_shader_parameter("relief",load(RELIEF))
    mat.set_shader_parameter("granite",load(GRANITE))
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("lithology",plan.rock)
    mat.set_shader_parameter("span",SPAN)
    return mat

func finish_shadows(mat: ShaderMaterial) -> void:
    var mask := Image.create_from_data(MAP_SIZE,MAP_SIZE,false,Image.FORMAT_R8,contact)
    mask.generate_mipmaps()
    mat.set_shader_parameter("contact_map",ImageTexture.create_from_image(mask))
