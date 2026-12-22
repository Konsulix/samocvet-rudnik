## Shared late growths on the copper and the walls of its fracture.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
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
    var target := sites.metal.focus+Vector3(hand*0.19,-0.17,0)
    var start := sites.mark(target,sites.ore)
    sites.used.clear()
    if start.is_empty(): return
    var center: Vector3 = start[0]
    # Copper is a welded triangle batch. Supply the actual exposed
    # growth faces along a ledge to the common quartz grower.
    var style: Dictionary = settings.druzy
    var nearby: Array[Vector2] = []
    var pos := sites.metal.positions
    for i in range(0,pos.size(),3):
        if sites.metal.coords[i].y==Sites.Ore.Finish.CUT: continue
        var a := pos[i]
        var b := pos[i+1]
        var c := pos[i+2]
        var mid := (a+b+c)/3.0
        var d: Vector3 = (mid-center)/style.reach
        var n := (c-a).cross(b-a).normalized()
        if n.y<style.slope or n.dot(Sites.VIEW)<style.front: continue
        nearby.append(Vector2(d.length_squared(),i))
    nearby.sort()
    # On a wire or an open frame, reach the next ledge across the
    # empty space. Always keep the sawn mirror free of quartz.
    var hosts: Array[Facets] = []
    var area := 0.0
    for face in nearby:
        if face.x>1.0 and area>0.085: break
        var i := int(face.y)
        var a := pos[i]
        var b := pos[i+1]
        var c := pos[i+2]
        var mid := (a+b+c)/3.0
        if sites.blocked(mid,Sites.VIEW): continue
        var normal := (c-a).cross(b-a)
        area+=normal.length()*0.5
        var n := normal.normalized()
        var host := Facets.new(mid,Basis.IDENTITY,style.spacing)
        host.add(PackedVector3Array([(a-mid)/host.radius,(b-mid)/host.radius,(c-mid)/host.radius]),n)
        hosts.append(host)
    var reserve := func(p: Vector3,_radius: float) -> bool: return sites.blocked(p,Sites.VIEW)
    var front := func(p: Vector3) -> bool: return not sites.blocked(p,Sites.VIEW)
    var coat := Druzy.new(sd,grains,hosts,{},style,reserve,front)
    pin=center if coat.pin.is_empty() else coat.pin[0]

func finish(root: Node3D) -> void:
    if grains.positions.is_empty(): return
    var p := sites.metal.focus
    var cores := PackedVector4Array([Vector4(p.x,p.y,p.z,0.46)])
    var mat := Grains.material(cores,Vector3(0.91,0.31,0.21),settings.druzy,settings.silver)
    sites.bed.bind(mat)
    Grains.finish(root,grains,mat)
