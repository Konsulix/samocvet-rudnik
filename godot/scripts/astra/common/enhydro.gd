## A two-phase inclusion along a growth plane or crystal axis. Distances are
## fractions of the host half-width. The shader and gas use the very same
## clipped prism, in pocket coordinates (+X runs along the fissure).
extends Node3D

const AXES := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]

var glass: ShaderMaterial
var pocket: Basis
var axial: bool
var transverse_only := false
var origin: Vector3
var axes: Vector3
var radius: float
var satellites := PackedVector4Array()
var water_color := Vector3(0.45,0.83,1.0)
var planes := PackedVector4Array()
var channel: Array[Plane] = []
var corners: PackedVector3Array
var offset: Vector3
var last_frame: Basis
var last_up: Vector3
var rest: Vector3
var velocity := Vector3.ZERO

# Estimate transmission through one radius of the host. A weathered
# surface and a long, highly absorbing chord can each hide the gas.
static func eligible(roll: float, style: Dictionary, wear: float, density: Vector3) -> bool:
    if roll >= style.chance or wear > style.max_wear: return false
    var light := 0.0
    for i in 3:
        light += pow(2.0,-density[i])
    return light/3.0 >= style.min_light

# Use the strike of a face or a {111} cleavage plane. A fissure that
# recedes in depth responds both to roll and to the card's pitch gesture.
func _strike(bounds: Array[Plane], slope: float, depth: float) -> Basis:
    var best := -INF
    var face := Vector3.BACK
    for plane in bounds:
        var n := plane.normal.normalized()
        if n.z < 0: n = -n
        var score := n.z*0.79+absf(n.x)*0.55+absf(n.y)*0.18
        if score > best:
            best = score
            face = n
    if transverse_only:
        depth = clampf(absf(atan2(face.x,face.z)),0.47,0.76)
    var yaw := (-1.0 if face.x<0 else 1.0)*depth
    if transverse_only:
        return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-clampf(asin(face.y),-0.44,0.44))*Basis(Vector3.BACK,slope)
    var tilt := clampf(asin(face.y),-0.32,0.32)
    return Basis(Vector3.BACK,slope)*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-tilt)

# Support of the enclosing box, measured along a host-space plane normal.
# Shrink the entire pocket about the host centre, including its displacement.
func _fit(n: Vector3, limit: float, center: Vector3, extent: Vector3) -> float:
    var a := pocket.transposed()*n
    var reach := n.dot(center)+extent.dot(a.abs())
    return (limit-0.023*n.length())/maxf(reach,0.0001)

# Planes are centred on the crystal, in specimen axes and divided by
# its radius. Pairs in wedges cut only the intersection of two half-spaces.
func _clearance(bounds: Array[Plane], wedges: Array[Plane], center: Vector3, extent: Vector3) -> float:
    var safe := 1.0
    for side in bounds:
        safe = minf(safe,_fit(side.normal,side.d,center,extent))
    for i in range(0,wedges.size(),2):
        var a := _fit(wedges[i].normal,wedges[i].d,center,extent)
        var b := _fit(wedges[i+1].normal,wedges[i+1].d,center,extent)
        safe = minf(safe,maxf(a,b))
    return safe

# A deep chip on one corner can leave much of the opposite shoulder
# intact. Compare a few offsets before reducing the whole inclusion.
func _place(bounds: Array[Plane], wedges: Array[Plane]) -> float:
    var factor := _clearance(bounds,wedges,origin,axes)
    if factor >= 0.85: return factor
    var best := origin
    var score := factor+0.032
    for x: float in [-0.27,-0.10,0.0,0.10,0.27]:
        for y: float in [0.23,0.137,-0.17]:
            for z: float in [0.0,-0.26,0.19]:
                origin = Vector3(x,y,z)
                var fit := _clearance(bounds,wedges,origin,axes)
                var merit := fit+0.068*y-0.017*absf(z)
                if merit > score:
                    score = merit
                    best = origin
                    factor = fit
    origin = best
    return factor

func _wall(raw: Vector3, depth: float) -> void:
    var n := raw/axes
    planes.append(Vector4(n.x,n.y,n.z,depth)/n.length())

# Smaller remnants of the same growth seam. A shared frame and uniform
# scale give each bubble the same normalised path, including on inversion.
func _seam(rng: RandomNumberGenerator, bounds: Array[Plane], wedges: Array[Plane]) -> void:
    var draw := rng.randf()
    if draw>=0.18: return
    var across := -1.0 if rng.randf()<0.5 else 1.0
    var along := rng.randf_range(-0.49,0.49)
    var ratio := rng.randf_range(0.32,0.54)
    for i in (2 if draw<0.05 else 1):
        # Separate from the main box in Y and the previous one in X.
        var shift := axes*Vector3(along,across*(1.22+ratio),rng.randf_range(-0.47,0.47))
        if _clearance(bounds,wedges,origin+pocket*shift,axes*ratio)<1.0:
            if i>0: break
            across *= -1.0
            shift.y *= -1.0
            if _clearance(bounds,wedges,origin+pocket*shift,axes*ratio)<1.0: break
        satellites.append(Vector4(shift.x,shift.y,shift.z,ratio))
        along += (-1.0 if along>0 else 1.0)*(1.61*ratio+0.12)
        ratio *= rng.randf_range(0.43,0.60)

# Called from the worker before the specimen ever enters a scene.
func shape(bounds: Array[Plane], size: float, g: float, t: float, side: float, host: Variant = null,
        wedges: Array[Plane] = []) -> void:
    # Older callers supplied the optional wedge list as argument six.
    if host is Array:
        wedges = host
        host = null
    # Tone is a per-crystal draw in every host. Keep the stream independent
    # of wear, face count and the caller's subsequent growth draws.
    var rng := RandomNumberGenerator.new()
    var tone := int(t*16777216.0)
    # Roll orientation separately so existing transverse pockets keep their shape.
    rng.seed = tone
    # Quartz supplies no local axis. Preserve its shallow fissure and slow drift.
    transverse_only = host == null
    axial = not transverse_only and rng.randf() < 1.0/3.0
    if axial:
        # Map pocket X into a cone about the host's local Y, even on tilted prisms.
        var azimuth := rng.randf_range(0.0,TAU)
        var tilt := rng.randf_range(0.0,deg_to_rad(20.0))
        pocket = host*Basis(Vector3.UP,azimuth)*Basis(Vector3.BACK,PI/2.0-tilt)
    rng.seed = tone ^ 0x19a27c1
    var habit := rng.randf()
    var slope := rng.randf_range(-1.16,1.16)
    var height := rng.randf_range(-0.49,0.73)
    var depth := rng.randf_range(0.38,0.79)
    # A steeper vein needs some recession to respond to forward tilts.
    if transverse_only:
        slope = (0.019+g*0.024)*(-1.0 if t < 0.5 else 1.0)
    if not axial:
        pocket = _strike(bounds,slope,maxf(depth,absf(slope)*0.51))
    origin = Vector3(side*rng.randf_range(-0.22,0.22),height,rng.randf_range(-0.16,0.31))
    var length := rng.randf_range(0.78,0.99)
    var breadth := rng.randf_range(0.19,0.24)
    var thickness := rng.randf_range(0.19,0.25)
    if habit>=0.82: # Pear-shaped void with a narrow, healed tail.
        breadth *= 1.65
        thickness *= 1.23
    elif habit>=0.59: # Tabular lens.
        breadth *= 1.38
        thickness *= 0.84
    elif habit>=0.34: # Short, broad negative crystal.
        length *= 0.68
        breadth *= 1.72
        thickness *= 1.39
    axes = Vector3(length,breadth,thickness)
    if transverse_only:
        habit = 0.0
        origin = Vector3(side*(0.075+0.098*t),0.211+0.12*g,0.085+0.074*t)
        axes = Vector3(0.876+0.079*t,0.167+0.053*g,0.152+0.056*t)
    var factor := _place(bounds,wedges)
    origin *= factor
    axes *= factor
    # Resolve the critical-angle annulus even on the smaller crystals.
    var narrow := minf(axes.y,axes.z)
    radius = maxf(narrow*rng.randf_range(0.44,0.63),minf(0.042/size,0.59*narrow))
    if transverse_only:
        radius = 0.81*clampf(0.055/size,(0.114+0.009*g)*factor,0.148*axes.x)
    else:
        _seam(rng,bounds,wedges)
        var tint := rng.randf()
        if tint<0.06: water_color = Vector3(0.34,0.96,0.77)
        elif tint<0.10: water_color = Vector3(0.99,0.78,0.55)
    # Unequal bevels across the wet channel. The last four planes cut
    # the ends in profile, in exactly the same way for optics and gas.
    for y: float in [-1.0,1.0]:
        for z: float in [-1.0,1.0]:
            _wall(Vector3(0,y,z),1.46+0.11*y*z+0.05*g)
    var split := -1.0 if t < 0.5 else 1.0
    if habit>=0.82:
        for y: float in [-1.0,1.0]:
            _wall(Vector3(split*0.83,y,0.11*y),0.95+0.09*y)
            _wall(Vector3(-split,0.58*y,-0.16),1.16)
    elif habit>=0.59:
        for x: float in [-1.0,1.0]:
            for y: float in [-1.0,1.0]:
                _wall(Vector3(x,y,0.14*x*y),1.19+0.08*x*split+0.05*y)
    else:
        _wall(Vector3(-1,0.22,0.09),1.084+0.082*t)
        _wall(Vector3(1,0.37,-0.064),1.291-0.084*g)
        _wall(Vector3(split,-1.47-0.26*t,0.33),1.39+0.093*g)
        _wall(Vector3(-split,-0.67,-0.24),1.065+0.11*t)
    _channel()
    offset = _ceiling(pocket.transposed()*Vector3.UP)

func seal(mat: ShaderMaterial) -> void:
    glass = mat
    glass.set_shader_parameter("cavity",Vector4(axes.x,axes.y,axes.z,radius))
    glass.set_shader_parameter("pocket_basis",pocket)
    glass.set_shader_parameter("pocket_origin",origin)
    glass.set_shader_parameter("wet_planes",planes)
    glass.set_shader_parameter("water_color",water_color)
    glass.set_shader_parameter("satellite_count",satellites.size())
    if not satellites.is_empty():
        var packed := satellites.duplicate()
        packed.resize(2)
        glass.set_shader_parameter("satellites",packed)
    glass.set_shader_parameter("bubble",offset)

# The centre can occupy the intersection of all fourteen half-spaces,
# each inset by one gas radius. Precompute its corners once on the worker.
func _channel() -> void:
    for axis: Vector3 in AXES:
        var reach := axes.dot(axis)-radius
        channel.append(Plane(axis,reach))
        channel.append(Plane(-axis,reach))
    for w in planes:
        channel.append(Plane(Vector3(w.x,w.y,w.z),w.w-radius))
    corners = Geometry3D.compute_convex_mesh_points(channel)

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
    var width := 0.14*axes.x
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
    last_frame = global_transform.basis.orthonormalized()*pocket
    last_up = last_frame.transposed()*Vector3.UP
    rest = _ceiling(last_up)
    offset = rest
    glass.set_shader_parameter("bubble",offset)

# Turn speed pulls gas away from the high end even when yaw leaves gravity
# unchanged. Near level, let the direction of the turn pick the end instead.
func _surge(turn: Vector3) -> Vector3:
    var speed := turn.length()
    if speed < 0.0001: return rest
    var axis := turn/speed
    var room := axes-Vector3.ONE*radius
    var along := -signf(rest.x) if absf(rest.x)>0.3*room.x else -axis.y
    var flow := room*Vector3(along,axis.y-axis.z,-axis.x-0.5*axis.y)
    # On a crosswise pocket, pitch and roll already move the high end.
    # Preserve that travel while still letting yaw drive the full length.
    flow.x = lerpf(rest.x,flow.x,maxf(absf(axis.y),absf(last_up.x)))
    return rest.lerp(flow,1.0-exp(-0.49*speed))

func _process(delta: float) -> void:
    if delta<=0.0: return
    var frame := global_transform.basis.orthonormalized()*pocket
    var up := frame.transposed()*Vector3.UP
    # Twice the vector part is 2*sin(angle/2) about the turn axis. This
    # stays precise on slow sways and avoids an Euler wrap at +/-180°.
    var q := (frame*last_frame.transposed()).get_rotation_quaternion()
    last_frame = frame
    var turn := Vector3(q.x,q.y,q.z)*((-2.0 if q.w<0 else 2.0)/delta)
    if up.distance_squared_to(last_up)>1e-10:
        last_up = up
        rest = _ceiling(up)
    if transverse_only:
        if offset == rest: return
        offset = offset.lerp(rest,1.0-exp(-4.1*delta))
        if offset.distance_squared_to(rest)<1e-8: offset = rest
        glass.set_shader_parameter("bubble",offset)
        return
    var target := _surge(turn)
    if offset == target and velocity == Vector3.ZERO: return

    # Exact damped spring step for a fixed target over this frame.
    const DRAG := 5.5
    const FREQ := 9.5
    var decay := exp(-DRAG*delta)
    var c := decay*cos(FREQ*delta)
    var s := decay*sin(FREQ*delta)/FREQ
    var gap := offset-target
    var trial := target+gap*(c+DRAG*s)+velocity*s
    velocity = velocity*(c-DRAG*s)-gap*((FREQ*FREQ+DRAG*DRAG)*s)
    offset = _contain(trial)
    # Lose most of the normal speed on contact, keeping the lateral glide.
    var hit := trial-offset
    if hit.length_squared()>1e-12 and velocity.dot(hit)>0.0:
        velocity -= 1.28*velocity.project(hit)
    if target == rest and offset.distance_squared_to(rest)<1e-9 and velocity.length_squared()<1e-7:
        offset = target
        velocity = Vector3.ZERO
    glass.set_shader_parameter("bubble",offset)
    glass.set_shader_parameter("gas_squash",1.0+0.16*minf(1.0,velocity.length()/(4.0*axes.x)))
