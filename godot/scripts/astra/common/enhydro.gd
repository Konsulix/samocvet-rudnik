## A negative crystal aligned to the growth axes. All lengths are
## fractions of the host radius. The shader and gas share paired walls.
extends Node3D

enum Shape { CUBE, RHOMBIC_DODECAHEDRON }
const AXES := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]

var glass: ShaderMaterial
var pocket: Basis
var origin: Vector3
var axes: Vector3
var radius: float
var planes := PackedVector4Array()
var channel: Array[Plane] = []
var corners: PackedVector3Array
var offset: Vector3
var last_up := Vector3.ZERO

var optics: Vector3

# Estimate transmission through one radius of the host. A weathered
# surface and a long, highly absorbing chord can each hide the gas.
static func eligible(roll: float, style: Dictionary, wear: float, density: Vector3) -> bool:
    if roll >= style.chance or wear > style.max_wear: return false
    var light := 0.0
    for i in 3:
        light += pow(2.0,-density[i])
    return light/3.0 >= style.min_light

# Support of the enclosing box, measured along a host-space plane normal.
# Shrink the entire pocket about the host centre, including its displacement.
func _fit(n: Vector3, limit: float) -> float:
    var a := pocket.transposed()*n
    var reach := n.dot(origin)+axes.dot(a.abs())
    return (limit-0.023*n.length())/maxf(reach,0.0001)

# Planes are centred on the crystal, in specimen axes and divided by
# its radius. Pairs in wedges cut only the intersection of two half-spaces.
func _clearance(bounds: Array[Plane], wedges: Array[Plane]) -> float:
    var safe := 1.0
    for side in bounds:
        safe = minf(safe,_fit(side.normal,side.d))
    for i in range(0,wedges.size(),2):
        var a := _fit(wedges[i].normal,wedges[i].d)
        var b := _fit(wedges[i+1].normal,wedges[i+1].d)
        safe = minf(safe,maxf(a,b))
    return safe

# A deep chip on one corner can leave much of the opposite shoulder
# intact. Compare a few offsets before reducing the whole inclusion.
func _place(bounds: Array[Plane], wedges: Array[Plane]) -> float:
    var factor := _clearance(bounds,wedges)
    if factor >= 0.85: return factor
    var best := origin
    var score := factor+0.032
    for x: float in [-0.27,-0.10,0.0,0.10,0.27]:
        for y: float in [0.23,0.137,-0.17]:
            for z: float in [0.0,-0.26,0.19]:
                origin = Vector3(x,y,z)
                var fit := _clearance(bounds,wedges)
                var merit := fit+0.068*y-0.017*absf(z)
                if merit > score:
                    score = merit
                    best = origin
                    factor = fit
    origin = best
    return factor

# One normal represents both faces of a slab. Inset each wall by
# exactly the gas radius before computing the buoyancy contact points.
func _slab(axis: Vector3) -> void:
    var n := axis.normalized()
    var reach := axes.x/axis.length()
    planes.append(Vector4(n.x,n.y,n.z,reach))
    channel.append(Plane(n,reach-radius))
    channel.append(Plane(-n,reach-radius))

func shape(bounds: Array[Plane], frame: Basis, style: Dictionary, g: float, t: float,
        side: float, wedges: Array[Plane] = []) -> void:
    pocket = frame
    origin = Vector3(side*(0.075+0.098*t),0.145+0.085*g,style.depth)
    axes = Vector3.ONE*style.scale*(0.94+0.12*t)
    var factor := _place(bounds,wedges)
    origin *= factor
    axes *= factor
    radius = axes.x*style.gas
    optics = Vector3(style.ior/1.333,style.strength,style.blur)
    for i in 3:
        if style.shape == Shape.CUBE:
            _slab(AXES[i])
        else:
            _slab(AXES[i]+AXES[(i+1)%3])
            _slab(AXES[i]-AXES[(i+1)%3])
    corners = Geometry3D.compute_convex_mesh_points(channel)
    offset = _ceiling(pocket.transposed()*Vector3.UP)

func seal(mat: ShaderMaterial) -> void:
    glass = mat
    glass.set_shader_parameter("cavity",Vector4(axes.x,axes.y,axes.z,radius))
    glass.set_shader_parameter("pocket_origin",pocket.transposed()*origin)
    glass.set_shader_parameter("water_optics",optics)
    glass.set_shader_parameter("slabs",planes.size())
    var packed := planes.duplicate()
    packed.resize(6)
    glass.set_shader_parameter("wet_planes",packed)
    glass.set_shader_parameter("bubble",offset)

func _contain(p: Vector3) -> Vector3:
    # First slide along the touched wall. At an acute tip a second wall
    # can force the gas back through the first, so bound the final point
    # along a segment from the origin, which is always in the channel.
    for face in channel:
        var penetration := face.distance_to(p)
        if penetration > 0.0: p -= face.normal*penetration
    var ratio := 1.0
    for face in channel:
        ratio = maxf(ratio,face.normal.dot(p)/face.d)
    return p/ratio

func _ceiling(up: Vector3) -> Vector3:
    # Average only the nearly level contact points. This acts like the
    # shallow camber of a level and keeps the motion continuous where
    # neighbouring facets trade places as the highest part of the roof.
    var rise := up.normalized()
    var high := -INF
    for point in corners:
        high = maxf(high,point.dot(rise))
    var sum := Vector3.ZERO
    var weight := 0.0
    var width := 0.112*axes.x
    for point in corners:
        var share := exp((point.dot(rise)-high)/width)
        sum += point*share
        weight += share
    var crown := sum/weight
    # Restore contact in the buoyancy direction without leaving the
    # sloping roof, including the thin wedge exposed after an inversion.
    var lift := INF
    for face in channel:
        var slope := face.normal.dot(rise)
        if slope > 0.00001:
            lift = minf(lift,-face.distance_to(crown)/slope)
    return _contain(crown+rise*lift)

# Project the centre onto the actual surface, including any cuts or steps.
func anchor(surface: Callable, center: Vector3, size: float) -> Array:
    var front := Vector3(0,0.21,1)
    var a := 0.0
    var b := 2.5
    for i in 13:
        var t := 0.5*(a+b)
        var v := origin+front*t
        if surface.call(v)[0].distance_squared_to(center)>v.length_squared()*size*size:
            a = t
        else:
            b = t
    return surface.call(origin+front*a)

func _ready() -> void:
    last_up = (global_transform.basis.orthonormalized()*pocket).transposed()*Vector3.UP
    offset = _ceiling(last_up)
    glass.set_shader_parameter("bubble",offset)

func _process(delta: float) -> void:
    if delta<=0.0: return
    var up := (global_transform.basis.orthonormalized()*pocket).transposed()*Vector3.UP
    # Pure yaw leaves gravity unchanged. Ignore roundoff from parent scale.
    if up.distance_squared_to(last_up)>1e-10:
        last_up = up
    var target := _ceiling(last_up)
    if offset == target: return
    # Viscous limit: drag balances buoyancy. The exact exponential step
    # stays inside the convex channel, including during an abrupt reversal.
    offset = offset.lerp(target,1.0-exp(-4.65*delta))
    if offset.distance_squared_to(target)<1e-8:
        offset = target
    glass.set_shader_parameter("bubble",offset)
