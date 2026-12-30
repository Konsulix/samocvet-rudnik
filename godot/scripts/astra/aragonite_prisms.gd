## Cyclic triples and their progressively finer offshoots. Coordinates in
## CUSTOM0 are local to one crystal, measured in its own basal radii.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const MAX_CAST := 20
const AP := 0.866025403784
const TWIN := 0
const SPAR := 1
const LANCE := 2
const HAIR := 3

var glass := Batch.new()
var ends := PackedInt32Array()
var facets: Array[Facets] = []
var collect_faces := false
var rng := RandomNumberGenerator.new()
var damage := 0.0
var grade := 0
var structural := false
var fracture := false
var reach := 0.0
var milk := 0.0
var centres := PackedVector4Array()
var poles := PackedVector4Array()
var points := PackedVector2Array()
var pigment: Color
var texture_id: Vector2
var habit: Vector2
var double_ended := false

func _init(sd: int, integ := 100) -> void:
    rng.seed = sd ^ 0x4ca49c67
    # Match the mesh and shader precision. Worker and main-thread pow()
    # can differ in the last bit of the double on some CPUs.
    grade=0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    var scuff := 0.22*pow(rng.randf(),0.55)
    damage = PackedFloat32Array([scuff+[0.0,0.30,0.58,0.78][grade]])[0]
    # One solution feeds the entire find. A small late generation still
    # inherits a water-clear parent even at the edge of a spray.
    milk = smoothstep(0.14,0.97,rng.randf())*0.91
    for i in 6:
        points.append(Vector2.from_angle(PI*(i-0.5)/3.0))

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

static func basis(axis: Vector3, spin: float) -> Basis:
    var along := axis.normalized()
    var right := along.cross(Vector3.BACK if absf(along.z)<0.96 else Vector3.UP).normalized()
    right = right.rotated(along,spin)
    return Basis(right,along,right.cross(along))

func _triangle(a: Vector3, b: Vector3, c: Vector3, outside: Vector3) -> void:
    if not double_ended:
        _emit(a,b,c,outside)
        return
    # Mirror one rim about the shared waist. Skip both interior caps,
    # keeping a single closed crystal and one optical axis end to end.
    if a.y==0 and b.y==0 and c.y==0: return
    var joint := 0.48*glass.height
    var first := Vector3(1,1.04,1)
    var last := Vector3(1,-0.96,1)
    _emit(a*first+joint*Vector3.UP,b*first+joint*Vector3.UP,c*first+joint*Vector3.UP,outside*first)
    _emit(a*last+joint*Vector3.UP,b*last+joint*Vector3.UP,c*last+joint*Vector3.UP,outside*last)

func _emit(a: Vector3, b: Vector3, c: Vector3, outside: Vector3) -> void:
    var before := glass.positions.size()
    glass.local_tri(a,b,c,outside,pigment,texture_id)
    if glass.positions.size()!=before:
        glass.film.append(habit)
        glass.film.append(habit)
        glass.film.append(habit)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3) -> void:
    _triangle(a,b,c,normal)
    _triangle(a,c,d,normal)

func _seam(a: Vector3,b: Vector3,c: Vector3) -> void:
    _triangle(a,b,c,(b-a).cross(c-a))

static func _pt(p: Vector2,y: float,r: float) -> Vector3:
    return Vector3(p.x*r,y,p.y*r)

# A and B have the same polar coordinates along all longitudinal ribs.
# Top plates meet along three genuine vertical steps, not painted lines.
func _triple(h: float, top: float, bite: float) -> void:
    var rim := PackedVector2Array()
    var chips := PackedFloat32Array()
    var starts := PackedInt32Array()
    var splits := PackedFloat32Array()
    var sizes := PackedFloat32Array()
    var flaw := rng.randi_range(0,5)
    var cut := _r(0.07,0.50)*damage
    var slope := Vector2.from_angle(rng.randf()*TAU)*_r(0.04,0.205)
    if grade>0: cut=maxf(cut,minf(0.18*h,grade*0.153))
    if fracture: slope=Vector2(0.46,-0.29)
    for i in 6:
        splits.append(_r(0.30,0.72))
        sizes.append(_r(0.969,1.027))
    for i in 6:
        var a := points[i]*sizes[i]
        var b := points[(i+1)%6]*sizes[(i+1)%6]
        var t := splits[i]
        if i%2==0:
            starts.append(rim.size())
            var groove := _r(0.021,0.086)
            rim.append(a.lerp(b,t)*(1.0-groove))
            rim.append(a.lerp(b,t+groove*_r(0.32,0.95)))
            chips.append(0.0)
            chips.append(0.0)
        elif rng.randf()<0.72:
            rim.append(a.lerp(b,t)*_r(0.978,1.021))
            chips.append(0.0)
        var width := _r(0.013,0.061)+(0.041*grade if i==flaw else 0.0)
        rim.append(a.lerp(b,1.0-width))
        var c := points[(i+2)%6]*sizes[(i+2)%6]
        rim.append(b.lerp(c,width*_r(0.4,1.2)))
        var nick := cut if i==flaw else _r(0.0,0.034)*damage
        chips.append(nick)
        chips.append(nick*_r(0.5,1.1))
        if i%2==1:
            var j := (i+1)%6
            rim.append(b.lerp(c,splits[j]-_r(0.024,0.086)))
            chips.append(0.0)
    starts.append(rim.size())
    var terrace := PackedFloat32Array([0.0,-_r(0.027,0.125),-_r(0.139,0.27)])
    var common := PackedVector3Array()
    var lip := PackedVector3Array()
    for i in rim.size():
        var p := rim[i]
        var drop := bite+chips[i]*0.89+0.29
        var width := top*0.987 if i in starts else lerpf(1.0,top,1.0-drop/h)
        common.append(_pt(p,h-drop+slope.dot(p),width))
        lip.append(_pt(p,h+slope.dot(p),top*maxf(0.44,1.0-bite*0.74-chips[i]*0.78)))
    for i in rim.size():
        var j := (i+1)%rim.size()
        var a := _pt(rim[i],0.0,1.0)
        var b := _pt(rim[j],0.0,1.0)
        var normal := _pt(rim[i]+rim[j],0.0,1.0)
        _triangle(a,b,Vector3.ZERO,Vector3.DOWN)
        _face(a,common[i],common[j],b,normal)
    for s in 3:
        var centre := Vector3.UP*(h+terrace[s])
        var offset := Vector3.UP*terrace[s]
        var last_outer: Vector3
        for k in range(starts[s],starts[s+1]):
            var i := k%rim.size()
            var j := (i+1)%rim.size()
            var normal := _pt(rim[i]+rim[j],0.0,1.0)
            var outer_a := _pt(rim[i],lip[i].y+terrace[s]-bite-chips[i]*0.86,top)
            var outer_b := _pt(rim[j],lip[j].y+terrace[s]-bite-chips[j]*0.86,top)
            _face(common[i],outer_a,outer_b,common[j],normal)
            _face(outer_a,lip[i]+offset,lip[j]+offset,outer_b,normal+Vector3.UP)
            _triangle(lip[i]+offset,centre,lip[j]+offset,Vector3.UP)
            last_outer=outer_b
        var j := starts[s+1]%rim.size()
        var next := terrace[(s+1)%3]
        var next_outer := _pt(rim[j],lip[j].y+next-bite-chips[j]*0.86,top)
        var next_centre := Vector3.UP*(h+next)
        var next_lip := lip[j]+Vector3.UP*next
        var edge := lip[j]+offset
        _seam(common[j],last_outer,next_outer)
        _seam(last_outer,edge,next_lip)
        _seam(last_outer,next_lip,next_outer)
        if s==2:
            var middle := Vector3.UP*(h+terrace[1])
            _seam(edge,centre,middle)
            _seam(edge,middle,next_centre)
        else:
            _seam(edge,centre,next_centre)
        _seam(edge,next_centre,next_lip)

# Secondary prisms have narrow wedges or a flat broken end. Needles use
# only the broad planes and an acute, off-centre termination.
func _simple(h: float, top: float, crown: float, kind: int) -> void:
    var ring := PackedVector3Array()
    var lip := PackedVector3Array()
    var blunt := kind==SPAR
    var bevel := _r(0.69,0.95) if blunt else _r(0.045,0.25)
    var tilt := Vector2.from_angle(_r(0.0,TAU))*_r(0.026,0.22)
    var skew := Vector2.from_angle(_r(0.0,TAU))*_r(0.0,0.21)
    if fracture:
        tilt=Vector2(0.46,-0.29)
        bevel=0.73
    for i in 6:
        var p := points[i]
        var drop := _r(0.67,1.28)*crown
        var chip := (rng.randf()*damage*0.16 if blunt and rng.randf()<0.38 else 0.0)
        ring.append(_pt(p,h-drop-chip+p.dot(tilt),top))
        lip.append(_pt(p*(bevel-chip)+skew*(1.0-bevel),h+p.dot(tilt)*bevel,top))
    for i in 6:
        var a := _pt(points[i-1],0.0,1.0)
        var b := _pt(points[i],0.0,1.0)
        var outward := a+b
        _triangle(a,b,Vector3.ZERO,Vector3.DOWN)
        _face(a,ring[i-1],ring[i],b,outward)
        if kind==HAIR and not fracture:
            _triangle(ring[i-1],ring[i],_pt(skew,h,top),outward+Vector3.UP*0.5)
        else:
            # A sloping fracture can tip a bevel past the radial normal.
            # Both rings have the same winding, including at the short edge.
            _seam(ring[i-1],lip[i-1],lip[i])
            _seam(ring[i-1],lip[i],ring[i])
            _triangle(lip[i-1],lip[i],_pt(skew*(1.0-bevel),h,top),Vector3.UP)

func grow(foot: Vector3, axis: Vector3, length: float, radius: float, spin: float,
        kind: int, age := 0.0, taper := -1.0, both := false) -> void:
    double_ended=both
    glass.frame = basis(axis,spin)
    glass.rotation = glass.frame.get_rotation_quaternion()
    glass.scale = radius
    glass.origin = foot
    # Keep every draw and every root in the same place across conditions.
    # The denser wrist of a penetration twin must still carry its children.
    var risk := fposmod(absf(spin)*3.791+length*0.73+radius*7.51,1.0)
    var major := glass.positions.is_empty() or (kind==TWIN and radius>=0.26)
    var free := not structural and length>1.92*radius
    var loss := 0.0
    if free and grade==1: loss=0.006+0.009*risk
    if free and grade==2: loss=0.031+0.052*risk+(0.053 if major else 0.0)
    if free and grade==3: loss=0.16+0.27*risk+(0.085 if major else 0.0)
    var minimum := (1.61 if kind==TWIN else 1.16)*radius*(2.0 if both else 1.0)
    reach=clampf(length*(1.0-loss),minf(length,minimum),length)
    if both and major:
        foot+=axis*0.5*(length-reach)
        glass.origin=foot
    fracture=free and (grade==3 or (grade==2 and (major or risk>0.71))) and reach>1.60*radius
    glass.height = reach/radius
    var tip := taper
    if tip<0.0:
        tip = _r(0.77,1.09) if kind<=SPAR else _r(0.36,0.83)
    var crown := minf(0.34*glass.height,_r(0.056,0.206) if kind<=SPAR else _r(1.6,4.4))
    if fracture:
        crown=0.094+0.095*risk
        if kind>=LANCE:
            var retained := reach/length
            tip=lerpf(1.0,tip,retained)*lerpf(0.75,1.0,smoothstep(0.04,0.28,loss))
    var id := -1
    var solid := kind<=SPAR and radius>=0.094
    if (solid or (kind==LANCE and radius>=0.066)) and centres.size()<MAX_CAST:
        id = centres.size()
        var along := glass.frame.y
        centres.append(Vector4(foot.x,foot.y,foot.z,radius if solid else radius*0.74))
        poles.append(Vector4(along.x,along.y,along.z,reach))
    texture_id = Vector2(radius,id)
    habit = Vector2(-tip if fracture else tip,-crown if both else crown)
    var fog := clampf(milk+_r(-0.105,0.14)+0.082*age,0.0,1.0)
    pigment = Color(fog,rng.randf(),age,1.0)
    var half_height := 0.50*glass.height if both else glass.height
    var first := glass.positions.size()
    if kind==TWIN:
        _triple(half_height,tip,crown)
    else:
        _simple(half_height,tip,crown,kind)
    if collect_faces and radius>=0.098 and facets.size()<24: _exposed(first)
    ends.append(glass.positions.size())

# Use triangles from the actual stepped terminations and cleavage faces.
# A druse on a damaged specimen cannot grow on its missing corner.
func _exposed(first: int) -> void:
    var gem := Facets.new(glass.origin,glass.frame,glass.scale)
    var unspin := glass.frame.transposed()
    for i in range(first,glass.positions.size(),3):
        var n := glass.normals[i]
        if n.z+0.215*n.y<0.04 or n.y< -0.42: continue
        var a := glass.positions[i]
        var b := glass.positions[i+1]
        var c := glass.positions[i+2]
        if (b-a).cross(c-a).length_squared()<0.000002: continue
        var tri := PackedVector3Array()
        for point: Vector3 in [a,b,c]:
            tri.append(unspin*(point-glass.origin)/glass.scale)
        gem.add(tri,unspin*n)
    if gem.intact: facets.append(gem)

# Median depth of the two inclusion bands on this shaft. The shader
# adds a small common shift and warps their edges with the cloud field.
func oxide_level() -> float:
    return 0.64+0.244*(pigment.g-0.42)

# Reserve short cylinders along a fibrous core. Their shadow reaches the
# needles and twin plates that emerge from it on both sides.
func shade_link(a: Vector3,b: Vector3,r: float) -> void:
    if centres.size()>=MAX_CAST: return
    var d := (b-a).normalized()
    var start := a-d*0.49*r
    centres.append(Vector4(start.x,start.y,start.z,r))
    poles.append(Vector4(d.x,d.y,d.z,a.distance_to(b)+r))

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("n_cores",centres.size())
    var core := centres.duplicate()
    var pole := poles.duplicate()
    core.resize(MAX_CAST)
    pole.resize(MAX_CAST)
    mat.set_shader_parameter("cores",core)
    mat.set_shader_parameter("poles",pole)
    mat.set_shader_parameter("wear",damage)

func finish(root: Node3D, mat: ShaderMaterial) -> void:
    bind(mat)
    glass.finish(root,"AragoniteCrystals",mat,"crystal")
