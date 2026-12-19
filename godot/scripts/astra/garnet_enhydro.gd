## Water inclusion. The cavity and its long axis are locked to the
## specimen. The shader resolves the liquid against the refracted ray.
extends Node3D

const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const Schist := preload("res://scripts/astra/garnet_schist.gd")
const EYE := Vector3(0.0,0.21,1.0)

var elapsed := 0.0
var rest := Basis.IDENTITY
var last := Basis.IDENTITY
var started := false

# The card already pans in yaw. Tip this specimen slowly as well so
# gravity actually changes in local coordinates, even before a drag.
func _process(delta: float) -> void:
    if not started or not basis.is_equal_approx(last):
        rest = basis
        started = true
    elapsed = fmod(elapsed+delta,8.0)
    var roll := 0.292*sin(elapsed*(TAU/8.0))
    basis = rest * Basis(Vector3.BACK,roll)
    last = basis

# Look for a broad, clear window. Follow the eye ray AFTER refraction
# through the facet centre. Use the ellipsoid's support function to
# keep even the ends inside all the growth, wear and impact planes.
static func locate(g: Crystal, rock: Schist) -> Array[Vector3]:
    var k := g.cut*0.5
    var major := lerpf(0.339,0.393,g.tone)
    var minor := major*lerpf(0.498,0.574,fposmod(g.tone*7.31,1.0))
    var radii := Vector3(major,minor,minor)*k
    var best := -INF
    var focus := Vector3.ZERO
    var size := radii
    var view := EYE.normalized()
    var inv := rock.frame.transposed()
    for i in g.planes.size():
        var poly := g.faces[i]
        if poly.size()<3:
            continue
        var n := g.frame*g.planes[i].normal
        var cos_i := n.dot(view)
        if cos_i<0.44:
            continue
        var front := Vector3.ZERO
        for p in poly:
            front += p
        front = g.frame*(front/poly.size())
        var ray := -0.562*view+n*(0.562*cos_i-sqrt(1.0-0.562*0.562*(1.0-cos_i*cos_i)))
        var window := 1.0
        for j in poly.size():
            var a := g.frame*poly[j]
            var b := g.frame*poly[j-1]
            var edge := n.cross((a-b).normalized())
            var wide := edge-n*(ray.dot(edge)/ray.dot(n))
            var length := (wide*radii).length()
            window = minf(window,absf(edge.dot(a-front))/maxf(0.001,length))
        for t: float in [0.26,0.39,0.54,0.71]:
            var candidate := front+ray*(k*t)
            var room := 1.0
            for side in g.planes:
                var axis := g.frame*side.normal
                var margin := side.d-axis.dot(candidate)-0.055
                room = minf(room,margin/(axis*radii).length())
            var local := inv*(g.center/g.radius+candidate)
            var height := local.y-rock.elevation(local.x*g.radius,local.z*g.radius)/g.radius
            room = minf(room,(height-0.071)/(radii*rock.frame.y).length())
            var score := room*3.4+window*0.91+cos_i*0.64-t*0.57
            score -= 0.58*absf(candidate.x)+0.34*absf(candidate.y-0.11)
            if i>=g.aged:
                score -= 0.61
            if score>best and room>0.42:
                best = score
                focus = candidate
                size = radii*room
    if best == -INF:
        for side in g.planes:
            var required := ((g.frame*side.normal)*size).length()
            if required>side.d-0.045:
                size *= (side.d-0.045)/required
    return [focus,size]

# The centre is where the bubble crosses a callout as the player
# tilts the stone. Prefer the rim on that same front window.
static func rim(g: Crystal, pocket: Vector3, axes: Vector3) -> Vector3:
    var middle := g.sightline(pocket)
    var normal: Vector3 = g.surface(middle)[1]
    for amount: float in [0.82,0.65,-0.75]:
        var aim := g.sightline(pocket+axes*Vector3(amount,0.22,0))
        if normal.dot(g.surface(aim)[1])>0.99:
            return aim
    return middle
