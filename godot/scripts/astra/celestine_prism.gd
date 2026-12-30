## Orthorhombic tablet. Its two steep opposing pairs give the ends
## a short ridge, usually off centre. No radial prism or pyramidal tip.
extends RefCounted

const Hull := preload("res://scripts/astra/celestine_hull.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const DETAILED := 24

var centre: Vector3
var axes: Basis
var width: float
var t: float
var h: float
var slope: float
var table: float
var chip := Vector4(0,0,0,10)
var scar := Vector4(0,0,0,10)
var tint: Color
var hull: Hull

func _init(rng: RandomNumberGenerator, index: int, p: Vector3, basis: Basis, size: float,
        thickness: float, length: float, haze: float, wear: float, damage := 0) -> void:
    centre = p
    axes = basis
    width = size
    h = 0.5*length/size
    t = thickness
    # Match the 8-bit attribute on the GPU, also used to reconstruct planes.
    var s := float(rng.randi_range(0,255))/255.0
    var young := 1.0-smoothstep(0.055,0.28,width)
    var mist := clampf(haze+rng.randf_range(-0.09,0.09)+0.29*young,0.03,0.98)
    var etch := clampf(wear+rng.randf_range(-0.12,0.14)+0.22*young,0.024,0.97)
    tint = Color(s,mist,etch,mini(index,DETAILED)/255.0)
    slope = minf(0.73*h,rng.randf_range(0.53,0.93))
    table = rng.randf_range(0.014,0.214)
    var cross_slope := minf(1.05*h,0.83+0.62*s)
    var cut := 1.0+t-minf(1.0,t)*(0.14+0.28*s)
    var skew := table*(s-0.5)*1.48
    hull = Hull.new(Vector3(1,h,t))
    for a in [-1.0,1.0]:
        for b in [-1.0,1.0]:
            hull.clip(Vector3(a,0,b),cut)
            hull.clip(Vector3(a*slope,b,0),h+slope*(table+a*b*skew))
            hull.clip(Vector3(0,b,a*cross_slope),h+t*(0.74+0.14*s)*cross_slope)
    if index<DETAILED and rng.randf()<0.46+0.55*etch:
        var n := Vector3(rng.randf_range(-1.32,1.32),-1 if rng.randf()<0.24 else 1,
                rng.randf_range(0.28,1.48)*(-1 if rng.randf()<0.31 else 1)).normalized()
        var depth := t*(0.03+etch*rng.randf_range(0.19,0.61))
        var d := hull.support(n)-depth
        chip = Vector4(n.x,n.y,n.z,d)
        hull.clip(n,d)
    if damage>0 and index<DETAILED:
        # Fracture the same shoulder successively. Do not advance the
        # growth stream or the corrosion on neighbouring tablets.
        var normal := Vector3((s-0.5)*1.13,1.0,0.43+0.34*s).normalized()
        var extent := hull.support(normal)
        var limit: float = extent*(1.0-[0.0,0.086,0.212,0.375][damage]*(0.85+0.24*s))
        scar = Vector4(normal.x,normal.y,normal.z,limit)
        hull.clip(normal,limit)
        tint.b = minf(1.0,tint.b+damage*0.095)
        tint.g = minf(1.0,tint.g+damage*0.051)


func emit(mesh: Batch) -> void:
    mesh.origin = centre
    mesh.frame = axes
    mesh.scale = width
    mesh.height = h
    mesh.rotation = axes.get_rotation_quaternion()
    hull.emit(mesh,tint,Vector2(width,t),Vector2(slope,table),_bevel())

func _bevel() -> float:
    return 0.009+0.014*tint.b if width>0.066 else 0.0

func point(local: Vector3) -> Vector3:
    return centre+axes*(local*width)

# Direction towards the camera at the start of the reveal.
const EYE := Vector3(0,0.156434,0.987688)

# Cast from the chosen part of this tablet out to the visible surface.
# Stay inside the rim emitted by Hull, even for an oblique termination.
func pin(x: float, y: float) -> Array:
    var p := Vector3(x,h*y,0)
    # A deep break can remove the nominal callout site above a needle.
    # Start the ray just inside the remaining shoulder, never in the air.
    var plane := Vector3(scar.x,scar.y,scar.z)
    var projection := plane.dot(p)
    if projection>scar.w*0.97:
        p *= (scar.w*0.97)/projection
    var d := axes.transposed()*EYE
    var best := INF
    var face := 0
    for i in hull.faces.size():
        var n := hull.normals[i]
        var along := d.dot(n)
        if along<0.00001: continue
        var distance := (hull.faces[i][0]-p).dot(n)/along
        if distance<best:
            face = i
            best = distance
    var poly := hull.faces[face]
    var middle := Hull.mean(poly)
    var inset := 0.0
    for v in poly:
        inset = maxf(inset,minf(0.42,_bevel()/maxf(0.0001,v.distance_to(middle))))
    p = (p+d*best).lerp(middle,inset)
    return [point(p),axes*hull.normals[face]]

# The box rules out most neighbours. For the others clip the camera ray
# by the real wedge faces, so a clear space beyond the shoulder is usable.
func obscures(p: Vector3) -> bool:
    var inv := axes.transposed()
    var q := inv*(p-centre)/width
    var d := inv*EYE
    var span := Vector3(1,h,t)
    if AABB(-span,2.0*span).intersects_ray(q,d)==null: return false
    var low := 0.0
    var high := INF
    for i in hull.faces.size():
        var n := hull.normals[i]
        var along := d.dot(n)
        var side := (hull.faces[i][0]-q).dot(n)
        if along>0.00001: high = minf(high,side/along)
        elif along<-0.00001: low = maxf(low,side/along)
        elif side<0.0: return false
        if high<=low: return false
    return true
