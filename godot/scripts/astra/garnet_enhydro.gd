## Water inclusion. The cavity and its long axis are locked to the
## specimen. The shader resolves the liquid against the refracted ray.
extends Node3D

const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const Sites := preload("res://scripts/astra/garnet_sites.gd")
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
static func locate(sites: Sites) -> Array[Vector3]:
    var g := sites.gems[0]
    var k := g.cut*0.5
    var major := lerpf(0.339,0.393,g.tone)
    var minor := major*lerpf(0.498,0.574,fposmod(g.tone*7.31,1.0))
    var radii := Vector3(major,minor,minor)*k
    var best := -INF
    var focus := Vector3.ZERO
    var size := radii
    var view := EYE.normalized()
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
            var room := _fit(sites,candidate,radii)
            var score := room*3.4+window*0.91+cos_i*0.64-t*0.57
            score -= 0.58*absf(candidate.x)+0.34*absf(candidate.y-0.11)
            if i>=g.aged:
                score -= 0.61
            if score>best and room>0.42:
                best = score
                focus = candidate
                size = radii*room
    # The centre of a damaged window can lead directly into a neighbour.
    # Also sample the surviving shoulders in a crowded group.
    if best == -INF or size.x<0.72*radii.x:
        var quality := -INF
        for x in range(-3,4):
            for y in range(-2,4):
                for z in range(-1,4):
                    var candidate := Vector3(x,y,z)*(k*0.125)
                    var room := _fit(sites,candidate,radii)
                    var score := room+0.12*candidate.z+0.02*candidate.y
                    if score>quality and room>0.0:
                        quality = score
                        focus = candidate
                        size = radii*room
    return [focus,size]

static func _fit(sites: Sites, candidate: Vector3, radii: Vector3) -> float:
    var g := sites.gems[0]
    var room := 1.0
    for side in g.planes:
        var n := g.frame*side.normal
        var margin := side.d-n.dot(candidate)-0.055
        if margin<=0.0:
            return 0.0
        room = minf(room,margin/(n*radii).length())
    var center := g.center+candidate*g.radius
    var extent := radii*g.radius
    for i in range(1,sites.gems.size()):
        var other := sites.gems[i]
        var delta := center-other.center
        if delta.length()>other.radius+extent.x+0.012:
            continue
        var clear := 0.0
        for side in other.growth_planes:
            var n := other.frame*side.normal
            var gap := delta.dot(n)-side.d*other.radius-0.009
            if gap>0:
                clear = maxf(clear,gap/(extent*n).length())
                if clear>=room:
                    break
        room = minf(room,clear)
        if room<=0.0:
            return 0.0
    var local := sites.bed.frame.transposed()*center
    var height := local.y-sites.bed.elevation(local.x,local.z)
    if height<0.029:
        return 0.0
    room = minf(room,(height-0.029)/(extent*sites.bed.frame.y).length())
    if room<0.12 or local.y>extent.x+0.32:
        return room
    # Lower bound on the distance to the uneven bed in ellipsoid space.
    # Include a collar for the mica and wire silver on the surface.
    var vs := sites.bed.rock.positions
    var pad := Vector3.ONE*0.036
    var first := sites._cell(center-extent*room-pad)
    var last := sites._cell(center+extent*room+pad)
    for z in range(first.y,last.y+1):
        for x in range(first.x,last.x+1):
            for index: int in sites.cells.get(Vector2i(x,z),[]):
                var lo := vs[index].min(vs[index+1]).min(vs[index+2])-pad
                var hi := vs[index].max(vs[index+1]).max(vs[index+2])+pad
                var gap := (center.clamp(lo,hi)-center)/extent
                room = minf(room,gap.length())
                if room<=0.0:
                    return 0.0
    return room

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
