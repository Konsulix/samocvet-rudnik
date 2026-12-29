## A tabular crystal in units of its half-width. The positive Y end has
## a long oblique face and a shorter counter-face. +Z is perfect cleavage.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
var foot: Vector3
var frame: Basis
var radius: float
var high: float
var depth: float
var rake: float
var slip: float
var frost: float
var damage: float
var kind := 0
var stage := 0
var seed_v: int
var basement: Array[Plane] = []

func _init(where: Vector3, basis: Basis, width: float, length: float, thick: float,
        lean: float, rng: RandomNumberGenerator, haze: float, age: float) -> void:
    foot = where
    frame = basis.orthonormalized()
    radius = width * 0.5
    high = length / radius
    depth = thick
    rake = lean
    seed_v = rng.randi()
    slip = roundf(rng.randf()*255.0)/255.0
    frost = clampf(haze + rng.randf_range(-0.15,0.17),0.015,0.99)
    damage = age * rng.randf_range(0.48,1.22)

func site(x: float, y: float, z: float) -> Vector3:
    return foot + frame * Vector3(x, y * high, z * depth) * radius

func pin(x: float, y: float) -> Array:
    var p := Vector3(x, y * high, depth)
    p.y = minf(p.y,high-absf(rake)+rake*x-depth*0.76-0.06)
    return [foot + frame * p * radius,frame.z]

func plant(bed: Basis, size: Vector2) -> void:
    # Subsurface taper. No great slab should protrude from a thin side
    # of the host when a nearly horizontal sword is seen from below.
    basement.append(Plane(-bed.y,0.118))
    for i in 6:
        var angle := i*TAU/6.0
        var side := Vector3(cos(angle)/size.x,0.0,sin(angle)/size.y)
        var n := bed*(0.52*side-Vector3.UP)
        basement.append(Plane(n.normalized(),0.381/n.length()))

# Clip a polygon against one other half-space. Constructing every face
# this way also handles a very thin plate with a missing corner.
static func facet(planes: Array[Plane], k: int, extent: float) -> PackedVector3Array:
    var face := planes[k]
    var center := face.normal*face.d
    var u := face.normal.cross(Vector3.UP if absf(face.normal.y)<0.85 else Vector3.RIGHT).normalized()*extent
    var v := face.normal.cross(u)
    var poly := PackedVector3Array([center-u-v,center+u-v,center+u+v,center-u+v])
    for j in planes.size():
        if j==k: continue
        var cut := planes[j]
        var next := PackedVector3Array()
        var a := poly[-1]
        var da := cut.distance_to(a)
        for b in poly:
            var db := cut.distance_to(b)
            if (da>0.0)!=(db>0.0):
                next.append(a.lerp(b,da/(da-db)))
            if db<=0.0: next.append(b)
            a=b
            da=db
        if next.size()<3: return PackedVector3Array()
        poly=next
    return poly

static func cut(x: float, y: float, z: float, limit: float) -> Plane:
    var n := Vector3(x,y,z)
    return Plane(n.normalized(), limit/n.length())

func shape() -> Array[Plane]:
    var hand := signf(rake)
    var a := absf(rake)
    var b := hand*(1.9+0.7*a)
    var roof := high-a
    var hip := high+absf(b)*0.63
    if kind==2:
        b = hand*(0.39+a*0.68)
        hip = high-absf(b)*0.52
    var base := 0.38 + a*0.37
    var planes: Array[Plane] = [
        Plane(Vector3.RIGHT,1.0),Plane(Vector3.LEFT,1.0),
        Plane(Vector3.BACK,depth),Plane(Vector3.FORWARD,depth),
        cut(-rake,1,0,roof),cut(b,1,0,hip),
        cut(0.54*rake,-1,0,base),cut(-1.85*hand,-1,0,1.42)]
    if kind==3:
        planes[6] = cut(rake,-1,0,0.0)
        planes[7] = cut(-b,-1,0,absf(b)*0.63+a)
        # Opposing shoulders spalled before the last transparent growth.
        var lost := minf(damage,1.0)
        planes.append(cut(-rake-0.71*hand,1,0.72,roof+0.79-0.37*lost))
        planes.append(cut(rake+0.71*hand,-1,-0.72,0.81-0.39*lost*(1.17-0.54*slip)))
    # Asymmetric longitudinal bevels, narrowing along the direction of
    # growth. These four widths also define the optical exit in the shader.
    var edges := Vector4(0.13+0.39*slip,0.52-0.36*slip,0.43+0.51*slip,1.02-0.43*slip)*depth
    var taper := depth*0.11*(1.0-2.0*slip)/high
    for s in [-1.0,1.0]:
        planes.append(cut(1,taper,0.72*s,1.0+edges.x))
        planes.append(cut(-1,-taper,0.72*s,1.0+edges.y))
        planes.append(cut(-rake,1,1.18*s,roof+edges.z))
        planes.append(cut(b,1,1.65*s,hip+edges.w))
        if kind==3:
            planes.append(cut(rake,-1,1.18*s,edges.z))
            planes.append(cut(-b,-1,1.65*s,absf(b)*0.63+a+edges.w))
    # Localised spalls. They change both the silhouette and the entry normal.
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v
    if kind==2:
        # The sand-bearing habit tapers at both ends, with small offset
        # breaks along the rim rather than a single square shoulder.
        for s in [-1.0,1.0]:
            for turn in [-0.92,-0.48,0.43,0.78,1.11]:
                var angle: float = turn+rng.randf_range(-0.09,0.09)
                var dx: float = s*cos(angle)
                var dy := 1.92*sin(angle)/high
                var dz := rng.randf_range(-0.61,0.58)
                planes.append(cut(dx,dy,dz,rng.randf_range(0.93,1.02)+0.40*high*dy))
    if rng.randf()<damage:
        var w := rng.randf_range(0.07,0.48)*damage
        var nx := rng.randf_range(-0.34,0.27)
        planes.append(cut(nx,1,rng.randf_range(-0.62,0.69),high+nx*hand*0.72-0.19*a-w))
    if rng.randf()<damage*0.76:
        var line := rng.randf_range(-0.43,0.46)
        planes.append(cut(-hand,line/maxf(high,1.0),1.7,1.0+1.10*depth+maxf(line,0.0)-damage*0.30))
    if stage>0:
        # Same cut in escape(). Cut from a fixed corner, independently
        # of every layout RNG and at the same inclination across states.
        var loss: float = [0.0,0.045,0.145,0.29][stage]
        var slope := hand*(0.26+0.21*slip)
        planes.append(cut(slope,1,0.66,high*(1.0-loss)+0.4*depth+0.03))
        planes.append(cut(-0.49*hand,1,-0.61,high*(1.0-0.76*loss)+0.07))
    return planes

func emit(mesh: Batch, id: int) -> void:
    mesh.origin = foot
    mesh.frame = frame
    mesh.rotation = frame.get_rotation_quaternion()
    mesh.scale = radius
    mesh.height = high
    var planes := shape()
    for cut_plane in basement:
        var n := frame.transposed()*cut_plane.normal
        planes.append(Plane(n,(cut_plane.d-cut_plane.normal.dot(foot))/radius))
    var uv := Vector2(depth,rake)
    var uv2 := Vector2(radius,id)
    for k in planes.size():
        var p := facet(planes,k,high+4.0)
        if p.size()<3: continue
        var n := frame * planes[k].normal
        var shade := Color(slip,frost,minf(damage,1.0),kind/255.0)
        # Reversed winding is front-facing in Godot.
        for j in range(2,p.size()):
            var a := p[0]
            var b := p[j]
            var c := p[j-1]
            if (b-a).cross(c-a).length_squared()<1e-14: continue
            mesh.local_vertex(a,n,shade,uv)
            mesh.local_vertex(b,n,shade,uv)
            mesh.local_vertex(c,n,shade,uv)
            mesh.film.append(uv2)
            mesh.film.append(uv2)
            mesh.film.append(uv2)
