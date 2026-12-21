## Spread the discretionary callouts over real, visible growth faces.
## Leave specific targets (the bubble, carbon wheel, curl, etc.) alone.
extends RefCounted

const Cluster := preload("res://scripts/astra/emerald_cluster.gd")
const Prism := preload("res://scripts/astra/emerald_prism.gd")
const Sites := preload("res://scripts/astra/emerald_sites.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const FRONT := Vector3(0,0.2102,0.9777)
const MAG := Sites.MAG

var taken := PackedVector3Array()
var glass: Batch
var sites: Sites
var lone: TriangleMesh
var spacing: float
var choices: Array[int]=[]

func place(cluster: Cluster,ground: Sites,palette: String,grown: Dictionary,width: float) -> void:
    sites=ground
    glass=cluster.glass
    spacing=width*0.14
    if not sites:
        lone=TriangleMesh.new()
        lone.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*glass.positions)
    for k in grown:
        if k not in [palette,"irid","zoned"] and not grown[k].is_empty() and not grown[k][0].is_empty():
            taken.append(grown[k][0][0])
    # Each fan triangle precedes the two triangles making its bevel.
    # Bypass the narrow end facets and chips when larger faces exist.
    for i in range(0,glass.positions.size(),3):
        if glass.tints[i].b>0.38 or glass.normals[i].dot(FRONT)<0.135: continue
        choices.append(i)
    for k: String in ["irid","zoned",palette]:
        if not grown.has(k): continue
        var here := _choose(k,cluster.bodies)
        if not here.is_empty(): grown[k]=[here]
        taken.append(grown[k][0][0])

func _open(p: Vector3) -> bool:
    var start := p+FRONT*0.006
    if sites: return sites.visible(start)
    return lone.intersect_segment(start*MAG,(start+FRONT*6.0)*MAG).is_empty()

func _choose(key: String,prisms: Array[Prism]) -> Array:
    var best := 0.0
    var result := []
    for i in choices:
        var id := int(glass.coords[i].x)
        var r := 1.0
        if key=="irid" and not glass.film.is_empty():
            r=glass.film[i].y
            if r<=0.0: continue
        var a := glass.positions[i]
        var b := glass.positions[i+1]
        var c := glass.positions[i+2]
        var n := glass.normals[i]
        var area := (b-a).cross(c-a).length()
        var size := minf(1.0,sqrt(area)*r*1.72/spacing)
        var view := n.dot(FRONT)
        var weight := size*(0.39+0.61*view)*(0.93 if id!=0 else 1.0)
        if key=="irid": weight=size*(0.53+0.47*sin(view*2.9))
        if weight<=best: continue
        for radius: float in [0.61,0.25]:
            var p := a.lerp(b.lerp(c,0.45),radius*r)
            var room := spacing
            for other in taken:
                room=minf(room,(other-p).cross(FRONT).length())
            var score := weight*(0.07+0.93*room/spacing)
            if key=="zoned":
                var body := prisms[id]
                var level := 0.5+(p-body.center).dot(body.frame.y)/(2.0*body.half*body.radius)
                var gap := minf(absf(level-0.46),absf(level-0.624))
                score*=0.12+0.88*(1.0-smoothstep(0.03,0.22,gap))
            if score>best and _open(p):
                result=[p,n]
                best=score
    return result
