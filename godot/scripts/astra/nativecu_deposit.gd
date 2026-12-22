## Shared late growths on the copper and the walls of its fracture.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sites := preload("res://scripts/astra/nativecu_sites.gd")
var grains := Batch.new()
var pin := Vector3.ZERO
var sites: Sites
var settings: Dictionary

func _init(sd: int,index: Sites,kind: String,style: Dictionary,hand: float) -> void:
    if kind.is_empty() or kind=="limonite": return
    sites=index
    settings=style
    if kind=="druzy": _sugar(sd,hand)
    if kind=="silver": _silver(sd)
    sites.late=sites.surface(grains)
    sites.hits[sites.late]=grains.positions

func _silver(sd: int) -> void:
    var bed := sites.bed
    var reserve := func(_p: Vector3,_radius: float) -> bool: return false
    var front := func(p: Vector3) -> bool: return not sites.blocked(p,Sites.VIEW)
    var seam := Silver.new(sd,grains,settings.silver,bed.rock,bed.frame,bed.thickness,
        0.21*bed.strike,bed.phase,reserve,front)
    if seam.pin.is_empty() or sites.blocked(seam.pin[0],Sites.VIEW):
        # If both outcrops are on the reverse, extend the same silver
        # along a front fracture, where the rock really breaks the plane.
        var pos := bed.rock.positions
        for i in range(0,pos.size(),3):
            var p := (pos[i]+pos[i+1]+pos[i+2])/3.
            var n := bed.rock.normals[i]
            if n.dot(Sites.VIEW)<0.56 or not front.call(p): continue
            seam._ore(p,n,n.cross(Vector3.UP).normalized(),0.047)
            pin=p
            bed.shade(p,0.12)
            break
    else:
        pin=seam.pin[0]

func _sugar(sd: int,hand: float) -> void:
    var coat := Druzy.new(sd,grains,[],{},settings.druzy,Callable(),Callable())
    var target := sites.metal.focus+Vector3(hand*0.19,-0.17,0)
    var start := sites.mark(target,sites.ore)
    sites.used.clear()
    if start.is_empty(): return
    var center: Vector3 = start[0]
    var phi := coat.rng.randf_range(-1.61,1.71)
    # A thin foil may be much smaller than the patch. Cast through it
    # for every individual root, even at the edge of a hole.
    for i in 306:
        var radius := 0.29*sqrt(i/306.)
        var d := (Vector2.from_angle(2.399963*i)*Vector2(1.0,0.61)).rotated(phi)*radius
        var p := center+d.x*Vector3.RIGHT+d.y*Sites.VERTICAL
        var mark := start if i==0 else sites.hit(sites.ore,p)
        if mark.is_empty(): continue
        var q: Vector3 = mark[0]
        if q.distance_to(center)>0.42: continue
        var n: Vector3 = mark[1]
        var height := coat.field.get_noise_3dv(q)
        if i>0 and coat.rng.randf()>0.75+0.57*height-0.64*radius: continue
        var u := n.cross(Vector3.UP if absf(n.y)<0.91 else Vector3.RIGHT).normalized()
        u=u.rotated(n,coat.rng.randf_range(-3.14,3.14))
        var size: float = coat.rng.randf_range(0.009,0.029)*settings.druzy.scale*(1.0-0.61*radius)
        var axis := n.rotated(u,coat.rng.randf_range(-0.49,0.57))
        coat._grain(q,axis,u,size,true)
        if coat.coverage>=190: break
    pin=center if coat.pin.is_empty() else coat.pin[0]

func finish(root: Node3D) -> void:
    if grains.positions.is_empty(): return
    var p := sites.metal.focus
    var cores := PackedVector4Array([Vector4(p.x,p.y,p.z,0.46)])
    var mat := Grains.material(cores,Vector3(0.91,0.31,0.21),settings.druzy,settings.silver)
    sites.bed.bind(mat)
    Grains.finish(root,grains,mat)
