## Survey the original green ledge in the blue matrix.
extends RefCounted

const Piece := preload("res://scripts/astra/copper_piece.gd")
const Builder := preload("res://scripts/astra/malachite.gd")
const Sites := preload("res://scripts/astra/azurite_sites.gd")
const Matrix := preload("res://scripts/astra/azurite_matrix.gd")

var bed: Matrix
var size: float

func grow(root: Node3D, sd: int, sites: Sites, sun: bool) -> Array:
    bed=sites.bed
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x6fd013a
    var turn := rng.randf_range(-0.88,0.86)
    size=clampf(rng.randf_range(0.127,0.168)*sqrt(bed.width),0.121,0.197)
    var direction := -1.0 if rng.randf()<0.5 else 1.0
    var wanted := Vector2(direction*rng.randf_range(0.43,0.64),rng.randf_range(0.37,0.56))
    if sun: wanted=wanted.normalized()*0.99
    var home := _landing(sites,wanted)
    var frame := bed.frame*Basis(Vector3.UP,turn)
    var green := Piece.new(Builder,sd,size*1.72,Transform3D(frame,home))
    bed.press(home,size*1.48)
    green.finish(root,"Malachite","malachite",false)
    var batch := green.facets()
    sites.include(batch)
    return sites.deposit_pin(batch,home+frame.y*size*0.68)

func _landing(sites: Sites, wanted: Vector2) -> Vector3:
    var best := -INF
    var pick := bed.mesh.positions[0]
    for i in range(0,bed.top_count,3):
        var n := bed.mesh.normals[i]
        if n.dot(bed.frame.y)<0.31: continue
        var p := (bed.mesh.positions[i]+bed.mesh.positions[i+1]+bed.mesh.positions[i+2])/3.0
        var q := bed.frame.transposed()*p
        var distance := Vector2(q.x,q.z).distance_to(wanted)
        var score := -distance+0.063*n.dot(Sites.VIEW)
        if score<=best: continue
        if not sites.visible(p+n*size*0.084): score-=1.1
        if not sites.visible(p+bed.frame.y*size): score-=1.6
        if score>best:
            pick=p
            best=score
    return pick
