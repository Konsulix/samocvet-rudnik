## Orthorhombic peridot. Each pair of parallel planes has an analytical
## counterpart in olivine_ray.gdshaderinc. The unit box is stretched into
## the habit only after clipping, so zonation follows the same growth.
extends RefCounted

const Solid := preload("res://scripts/astra/olivine_solid.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const MAJOR := 8
const MAX_GEMS := 64 # Matches the uniform arrays in olivine_bed.gdshaderinc.
const VIEW := Vector3(0,0.154,0.988)

var solid := Solid.new()
var centre: Vector3
var axes: Basis
var size: Vector3
var pitch: Vector4
var stops: Vector4
var cuts := PackedVector4Array()
var wounds := PackedVector4Array()
var crest: int
var surface: float
var fleck: float
var age: float
var width: float

func _init(sd: int, pos: Vector3, basis: Basis, radii: Vector3, wear: float,
        style := 0, allow_chips := true) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = sd
    centre=pos
    axes=basis
    size=radii
    age=clampf(wear*r.randf_range(0.7,1.3),0.015,0.96)
    surface=r.randf()
    fleck=r.randf()
    width=r.randf_range(0.010,0.026)*(0.6+age)
    # A thin table over paired shoulders, with a second steeper run
    # crossing the corners. The chisel habit has a long, narrow ridge.
    var sx := r.randf_range(0.47,0.78)
    var sz := r.randf_range(0.32,0.57)
    var ridge := r.randf_range(0.13,0.53)
    var end := r.randf_range(0.32,0.69)
    if style==1:
        ridge=r.randf_range(0.02,0.13)
        sx=r.randf_range(0.62,0.86)
    elif style==2:
        sx*=0.68
        ridge=r.randf_range(0.43,0.76)
        end=r.randf_range(0.49,0.77)
    var side := r.randf_range(1.40,1.72)
    var tx := 1.0+ridge*sx
    var tz := 1.0+end*sz
    pitch=Vector4(sx,sz,sx*r.randf_range(0.62,0.85),sz*r.randf_range(0.66,0.90))
    var summit := 1.0+(ridge*pitch.z+end*pitch.w)*r.randf_range(0.59,0.90)
    stops=Vector4(side,tx,tz,summit)
    for i: float in [-1.0,1.0]:
        for j: float in [-1.0,1.0]:
            solid.slice(Vector3(i,0,j),side)
            solid.slice(Vector3(i*sx,j,0),tx)
            solid.slice(Vector3(0,j,i*sz),tz)
            solid.slice(Vector3(i*pitch.z,1,j*pitch.w),summit)
            solid.slice(Vector3(i*pitch.z,-1,j*pitch.w),summit)
    # One growth sector outpaces its opposite in the melt. An oblique
    # secondary face truncates one shoulder instead of mirroring all
    # eight edges. It is an old, lustrous face, not fresh damage.
    if allow_chips and size.y>0.62 and size.x>0.30:
        var skew := RandomNumberGenerator.new()
        skew.seed=sd ^ 0x85e2a
        var sign_x := -1.0 if skew.randf()<0.5 else 1.0
        var side_n := Vector3(sign_x,skew.randf_range(0.19,0.77),skew.randf_range(-0.15,0.53)).normalized()
        cleave(side_n,solid.support(side_n)-skew.randf_range(0.13,0.36))
    crest=solid.faces.size()
    if allow_chips:
        for i in 2-cuts.size():
            if r.randf()>0.33+age*0.71: break
            var n := Vector3(r.randf_range(-1,1),r.randf_range(-1,1),r.randf_range(-0.54,0.75)).normalized()
            var d := solid.support(n)-r.randf_range(0.04,0.24)*(0.42+age)
            cleave(n,d)

func cleave(n: Vector3, d: float) -> void:
    solid.slice(n,d)
    cuts.append(Vector4(n.x,n.y,n.z,d))

# A second stream governs the missing material. Old terminations and
# the sites of daughter crystals are identical in all four conditions.
func weather(r: RandomNumberGenerator, damage: int, side: float, limit: float) -> void:
    if damage==0: return
    var hand := -1.0 if r.randf()<0.5 else 1.0
    var a := Vector3(hand*r.randf_range(0.55,0.87),side,r.randf_range(0.45,0.91)).normalized()
    var b := Vector3(-hand*r.randf_range(0.71,1.22),side*0.68,r.randf_range(0.23,0.71)).normalized()
    var c := Vector3(hand*r.randf_range(0.12,0.42),side,r.randf_range(0.21,0.44)).normalized()
    var loss := [0.0,0.13,0.49,0.64]
    _break(a,maxf(limit,solid.support(a)-float(loss[damage])))
    var lip := solid.support(b)-0.084*damage
    if damage==3: lip=minf(lip,0.53+0.14*surface)
    _break(b,maxf(limit,lip))
    if damage==3: _break(c,maxf(limit,r.randf_range(0.08,0.25)))
    age=minf(1.0,age+0.094*damage)
    width+=0.008*damage

func _break(n: Vector3,d: float) -> void:
    solid.slice(n,d)
    wounds.append(Vector4(n.x,n.y,n.z,d))

func world(p: Vector3) -> Vector3:
    return centre+axes*(p*size)

func to_unit(p: Vector3) -> Vector3:
    return (axes.transposed()*(p-centre))/size

func pin(at := Vector3.ZERO) -> Array:
    var sight := axes.transposed()*VIEW/size
    var t := solid.entry(at+sight*4.0,-sight)
    if not is_finite(t):
        # The old tip can be entirely missing. Project the intended
        # callout towards the nearest surviving part of the crystal.
        var centre := Solid.mean(solid.faces[solid.faces.find_custom(func(poly): return not poly.is_empty())])
        at=centre.lerp(at,0.32)
        t=solid.entry(at+sight*4.0,-sight)
        if not is_finite(t): return [world(centre),VIEW.normalized()]
    var sample := at+sight*(4.0-t)
    var face := VIEW
    var nearest := INF
    for plane in solid.planes:
        var d := absf(plane.distance_to(sample))
        if d<nearest:
            nearest=d
            face=(axes*(plane.normal/size)).normalized()
    return [world(sample),face]

func emit(dst: Batch, id: int, bevels := true) -> void:
    dst.origin=centre
    dst.frame=axes
    dst.rotation=axes.get_rotation_quaternion()
    dst.scale=1.0
    dst.height=float(id)
    var uv := Vector2(id,fleck)
    for i in solid.faces.size():
        var loop := solid.faces[i]
        if loop.size()<3: continue
        var n := (solid.planes[i].normal/size).normalized()
        var chip := i>=crest
        var color := Color(surface,age,float(chip),0)
        if not bevels:
            # At the scale of a grain the shared arris is subpixel.
            for j in range(2,loop.size()):
                dst.local_tri(loop[0]*size,loop[j-1]*size,loop[j]*size,n,color,uv)
            continue
        var bevel := Color(surface,age,float(chip),1)
        var inner := PackedVector3Array()
        var mid := Solid.mean(loop)*size
        # Both faces meeting at an edge share the outer line exactly.
        # The inset ring carries a thin, differently pitched return.
        var k := width*(1.34 if chip else 1.0)
        for v in loop: inner.append((v*size).lerp(mid,k))
        # Film coverage is radial in each face fan, starting at its centre.
        for j in loop.size():
            dst.local_tri(mid,inner[j-1],inner[j],n,color,uv)
        for j in loop.size():
            var a := loop[j-1]*size*(1.0-width*0.215)
            var b := loop[j]*size*(1.0-width*0.215)
            dst.local_tri(a,b,inner[j],n,bevel,uv)
            dst.local_tri(a,inner[j],inner[j-1],n,bevel,uv)
