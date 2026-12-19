## Resolve the front-view callouts on the *finished* triangle lists.
## A silver seam can hide behind a mica flake. A chipped facet can be
## replaced by the rough base of the break, with a different normal.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Mica := preload("res://scripts/astra/garnet_mica.gd")
const VIEW := Vector3(0,0.215,1)
const KIND := {"druzy":Mica.Kind.DRUZY,"silver":Mica.Kind.SILVER}
const STEP := 0.095

var surfaces: Array[Batch] = []
var buckets := {}

func _init(glass: Batch, scatter: Mica, grown: Dictionary, anchors: Dictionary) -> void:
    surfaces = [glass,scatter.grains,scatter.bed.rock]
    for key in grown:
        var patch := KIND.has(key)
        if not patch and not anchors.has(key):
            continue
        var item: Array = grown[key][0]
        var p: Vector3 = item[0]
        var n: Vector3 = item[1]
        if n.dot(VIEW)>0.025 and _clear(p):
            continue
        var source := scatter.grains if patch else glass
        var index: int = KIND[key] if patch else scatter.gems.find(anchors[key][0])
        grown[key][0] = _nearest(source,index,item)

# For the usual single query, reject triangles outside the vertical
# plane of the ray. Build a 2D index only when seeking another face.
func _clear(p: Vector3) -> bool:
    var start := p+0.00036*VIEW
    for part in surfaces:
        var vs := part.positions
        for i in range(0,vs.size(),3):
            var a := vs[i]
            var b := vs[i+1]
            var c := vs[i+2]
            if (a.x<p.x and b.x<p.x and c.x<p.x) or (a.x>p.x and b.x>p.x and c.x>p.x):
                continue
            if Geometry3D.ray_intersects_triangle(start,VIEW,a,b,c)!=null:
                return false
    return true

func _cell(p: Vector3) -> Vector2i:
    return Vector2i(floori(p.x/STEP),floori((p.y-p.z*VIEW.y)/STEP))

func _index() -> void:
    for part in surfaces:
        var vs := part.positions
        for i in range(0,vs.size(),3):
            var a := _cell(vs[i])
            var b := _cell(vs[i+1])
            var c := _cell(vs[i+2])
            var lo := a.min(b).min(c)
            var hi := a.max(b).max(c)
            for x in range(lo.x,hi.x+1):
                for y in range(lo.y,hi.y+1):
                    var key := Vector2i(x,y)
                    if not buckets.has(key):
                        buckets[key] = []
                    var triangles: Array = buckets[key]
                    triangles.append(vs[i])
                    triangles.append(vs[i+1])
                    triangles.append(vs[i+2])

func _visible(p: Vector3) -> bool:
    var vs: Array = buckets.get(_cell(p),[])
    var start := p+0.00036*VIEW
    for i in range(0,vs.size(),3):
        if Geometry3D.ray_intersects_triangle(start,VIEW,vs[i],vs[i+1],vs[i+2])!=null:
            return false
    return true

func _nearest(source: Batch, id: int, target: Array) -> Array:
    if buckets.is_empty():
        _index()
    var best := INF
    var vs := source.positions
    var choice := target
    for i in range(0,vs.size(),3):
        if roundi(source.coords[i].x)!=id:
            continue
        var n := source.normals[i]
        var facing := n.dot(VIEW)
        if facing<0.064:
            continue
        var p := (vs[i]+vs[i+1]+vs[i+2])/3.0
        var delta: Vector3 = p-target[0]
        var cost := delta.cross(VIEW).length_squared()+0.039*delta.length_squared()+0.004*(1.0-facing)
        if cost<best and _visible(p):
            best = cost
            choice = [p,n]
    return choice
