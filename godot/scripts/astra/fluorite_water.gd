## A two-phase inclusion trapped along a growth plane. All distances are
## fractions of the host half-width. The shader and gas use the very same
## clipped prism, in pocket coordinates (+X runs along the fissure).
extends Node3D

const Cell := preload("res://scripts/astra/fluorite_cell.gd")

var glass: ShaderMaterial
var pocket: Basis
var origin: Vector3
var axes: Vector3
var radius: float
var planes := PackedVector4Array()
var offset: Vector3
var velocity := Vector3.ZERO
var previous: Basis
var flow := 0.0

# Use the strike of a face or a {111} cleavage plane. A fissure that
# recedes in depth responds both to roll and to the card's pitch gesture.
func _strike(host: Cell) -> Basis:
    var best := -INF
    var face := Vector3.BACK
    for axis: Vector3 in Cell.AXES + Cell.CROSS:
        var n := (host.basis*axis).normalized()
        if n.z < 0: n = -n
        var score := n.z*0.79+absf(n.x)*0.55+absf(n.y)*0.18
        if score > best:
            best = score
            face = n
    var yaw := (-1.0 if face.x<0 else 1.0)*clampf(absf(atan2(face.x,face.z)),0.47,0.76)
    var tilt := clampf(asin(face.y),-0.44,0.44)
    var slope := (0.019+host.grade*0.024)*(-1.0 if host.tone < 0.5 else 1.0)
    return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-tilt)*Basis(Vector3.BACK,slope)

# Support of the enclosing box, measured along a host-space plane normal.
# Shrink the entire pocket about the host centre, including its displacement.
func _fit(n: Vector3, limit: float) -> float:
    var a := pocket.transposed()*n
    var reach := n.dot(origin)+axes.dot(a.abs())
    return (limit-0.023*n.length())/maxf(reach,0.0001)

func _clearance(host: Cell) -> float:
    var safe := 1.0
    var face := 1.0-Cell.DROP*Cell.STEPS if host.hopper else 1.0
    for axis: Vector3 in Cell.AXES:
        var n := host.basis*axis
        safe = minf(safe,minf(_fit(n,face),_fit(-n,face)))
    for i in 4:
        var n := host.basis*(Cell.CROSS[i] as Vector3)
        safe = minf(safe,minf(_fit(n,host.high_cut[i]),_fit(-n,host.low_cut[i])))
    # A chip takes only the region beyond BOTH planes of its wedge.
    for i in range(0,host.faults.size(),2):
        var a := _fit(host.basis*host.faults[i],host.limits[i])
        var b := _fit(host.basis*host.faults[i+1],host.limits[i+1])
        safe = minf(safe,maxf(a,b))
    return safe

# A deep chip on one corner can leave much of the opposite shoulder
# intact. Compare a few offsets before reducing the whole inclusion.
func _place(host: Cell) -> float:
    var factor := _clearance(host)
    if factor >= 0.85: return factor
    var best := origin
    var score := factor+0.032
    for x: float in [-0.27,-0.10,0.0,0.10,0.27]:
        for y: float in [0.23,0.137,-0.17]:
            for z: float in [0.0,-0.26,0.19]:
                origin = Vector3(x,y,z)
                var fit := _clearance(host)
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

# Called from the worker before the specimen ever enters a scene.
func seal(mat: ShaderMaterial, host: Cell) -> void:
    glass = mat
    pocket = _strike(host)
    var g := host.grade
    var t := host.tone
    var side := -1.0 if host.basis.z.x > 0 else 1.0
    origin = Vector3(side*(0.075+0.098*t),0.211+0.12*g,0.085+0.074*t)
    axes = Vector3(0.876+0.079*t,0.167+0.053*g,0.152+0.056*t)
    var factor := _place(host)
    origin *= factor
    axes *= factor
    # Keep a readable glint on small stair blocks. In the largest case the
    # diameter is still only about one eighth of the length of the pocket.
    radius = clampf(0.042/host.size,(0.083+0.012*g)*factor,0.122*axes.x)
    # Unequal bevels across the wet channel, then four broken end facets.
    for y: float in [-1.0,1.0]:
        for z: float in [-1.0,1.0]:
            _wall(Vector3(0,y,z),1.46+0.11*y*z+0.05*g)
    _wall(Vector3(-1,0.22,0.09),1.084+0.082*t)
    _wall(Vector3(1,0.37,-0.064),1.291-0.084*g)
    var split := -1.0 if t < 0.5 else 1.0
    _wall(Vector3(split,-1.19-0.27*t,0.153),1.25+0.09*g)
    _wall(Vector3(-split,-0.39,-0.124),1.036+0.11*t)
    offset = _ceiling(pocket.transposed()*Vector3.UP)
    glass.set_shader_parameter("cavity",Vector4(axes.x,axes.y,axes.z,radius))
    glass.set_shader_parameter("pocket_basis",pocket)
    glass.set_shader_parameter("pocket_origin",origin)
    glass.set_shader_parameter("wet_planes",planes)
    glass.set_shader_parameter("bubble",offset)

# Erode each wall by one bubble radius. The first four cuts are independent
# of X, so the allowable section and the usable run can be solved in order.
func _contain(p: Vector3) -> Vector3:
    var freedom := axes-Vector3.ONE*radius
    var ratio := maxf(1.0,maxf(absf(p.y)/freedom.y,absf(p.z)/freedom.z))
    for i in 4:
        var w := planes[i]
        ratio = maxf(ratio,(p.y*w.y+p.z*w.z)/(w.w-radius))
    p.y /= ratio
    p.z /= ratio
    p.x = clampf(p.x,-freedom.x,freedom.x)
    for i in range(4,8):
        var w := planes[i]
        var end := (w.w-radius-p.y*w.y-p.z*w.z)/w.x
        p.x = minf(p.x,end) if w.x > 0 else maxf(p.x,end)
    return p

func _ceiling(up: Vector3, surge: float = 0.0) -> Vector3:
    # Shallow camber like a level vial. The tangential force is enough
    # to send the gas from shoulder to shoulder on a small change of tilt.
    var slope := up.x+surge
    var run := slope/sqrt(slope*slope+0.058*0.058)
    var lift := 1.65/maxf(0.58,Vector2(up.y,up.z).length())
    return _contain((axes-Vector3.ONE*radius)*Vector3(run,up.y*lift,up.z*lift))

# Project the new offset through the front face for the reward callout.
# Cell.surface includes all cuts, so the pin also lands on an actual step.
func anchor(host: Cell) -> Array[Vector3]:
    var front := Vector3(-0.14,0.086,1.0)
    var a := 0.0
    var b := 2.5
    for i in 13:
        var t := 0.5*(a+b)
        var v := origin+front*t
        if host.surface(v)[0].distance_squared_to(host.center)>v.length_squared()*host.size*host.size:
            a = t
        else:
            b = t
    return host.surface(origin+front*a)

func _ready() -> void:
    previous = global_transform.basis.orthonormalized()
    offset = _ceiling((previous*pocket).transposed()*Vector3.UP)
    velocity = Vector3.ZERO
    flow = 0.0
    glass.set_shader_parameter("bubble",offset)

func _process(delta: float) -> void:
    if delta <= 0.0: return
    var pose := global_transform.basis.orthonormalized()
    var up := (pose*pocket).transposed()*Vector3.UP
    # Yaw alone does not change gravity. A fast drag briefly entrains
    # the water, while the slow idle sway stays below this threshold.
    var twist := 0.5*(previous.x.cross(pose.x).y+previous.z.cross(pose.z).y)/delta
    previous = pose
    var speed := signf(twist)*clampf((absf(twist)-0.47)*0.081,0.0,0.32)
    # On a steady spin the liquid catches up. When the finger lets go,
    # its residual flow drives a short return across the channel.
    var surge := flow-speed
    flow = lerpf(flow,speed,1.0-exp(-5.3*delta))
    if absf(flow)<0.00022: flow = 0.0
    var target := _ceiling(up,surge)
    if offset == target and velocity == Vector3.ZERO: return
    # Exact underdamped step. No frame-rate-dependent lerp or accumulated
    # time. A hard reversal may reach the end facet before the first crest.
    var drift := offset-target
    var decay := exp(-8.6*delta)
    var c := cos(10.6*delta)
    var s := sin(10.6*delta)/10.6
    var next := target+decay*(drift*c+(velocity+8.6*drift)*s)
    velocity = decay*(velocity*c-(8.6*velocity+(8.6*8.6+10.6*10.6)*drift)*s)
    offset = _contain(next)
    if next.distance_squared_to(offset)>0.000000001:
        var wall := (next-offset).normalized()
        velocity -= 1.19*maxf(0,velocity.dot(wall))*wall
    if offset.distance_squared_to(target)<0.00000001 and velocity.length_squared()<0.000001:
        offset = target
        velocity = Vector3.ZERO
    glass.set_shader_parameter("bubble",offset)
