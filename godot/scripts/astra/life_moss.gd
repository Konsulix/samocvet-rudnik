## Use the same cushion and scatter passes as SpecimenBuilder._growths.
## Work in the game's plant units, with one local frame per free disk.
extends RefCounted

var obstacles: Array[AABB] = []
var tips := []
var scans := {}
var peak := Vector3.ZERO
var bounds_all := AABB()
var rng: Rng32
var patches := 0

func pool_at(cap: Array, p: Vector3, scale_v: float, rad: float) -> Array:
    var top: TriangleMesh = cap[0]
    var mag: float = cap[1]
    var pool := []
    for i in 45:
        var q := Vector2.from_angle(2.399963*i)*rad*1.25*sqrt(i/45.0)
        var at := (p+Vector3(q.x,0,q.y)*scale_v)*mag
        var hit := top.intersect_segment(at+Vector3.UP*mag,at-Vector3.UP*mag)
        if not hit.is_empty():
            pool.append([(hit.position/mag-p)/scale_v,hit.normal])
    return pool

# The CPU buffer is the one written by SpecPlants.scatter. Reject individual
# long blades that would leave the surveyed disk, before batching the patches.
func trim(node: MultiMeshInstance3D, radius: float, frame: Transform3D) -> void:
    var mm := node.multimesh
    var bounds := mm.mesh.get_aabb()
    var buf: PackedFloat32Array = node.get_meta("mmbuf")
    var kept := 0
    for i in range(0,buf.size(),16):
        var xf := Transform3D(Vector3(buf[i],buf[i+4],buf[i+8]),Vector3(buf[i+1],buf[i+5],buf[i+9]),
            Vector3(buf[i+2],buf[i+6],buf[i+10]),Vector3(buf[i+3],buf[i+7],buf[i+11]))
        var box := xf*bounds
        var far := box.position.abs().max(box.end.abs())
        if Vector2(far.x,far.z).length()>radius: continue
        if kept!=i:
            for j in 16: buf[kept+j]=buf[i+j]
        kept+=16
        var world := frame*box
        bounds_all=bounds_all.merge(world)
        if world.end.y>peak.y and scans.has(mm.mesh):
            var points: PackedVector3Array = scans[mm.mesh]
            var transform := frame*xf
            for point in points:
                var v := transform*point
                if v.y>peak.y: peak=v
    if kept==0:
        node.free()
    elif kept!=buf.size():
        buf.resize(kept)
        mm.instance_count=kept/16
        mm.buffer=buf
        node.set_meta("mmbuf",buf)

func grow(root: Node3D, sd: int, sites: Array, span: float, disks: Array[Vector3]) -> void:
    var cap: Array = root.get_meta("life_top",[])
    if cap.is_empty(): return
    if root.has_meta("life_geometry"):
        var support := preload("res://assets/astra/life/support.res")
        for kind in ["grass","tuft","fern","moss"]:
            var meshes := SpecPlants.meshes(kind)
            for i in meshes.size(): scans[meshes[i]]=support.get_meta(kind)[i]
    rng=Rng32.new(sd*7+3)
    var group := Node3D.new()
    var count := 4+int(rng.next()*3)
    var ranked := sites.duplicate()
    ranked.sort_custom(func(a: Array,b: Array) -> bool:
        return a[2]*(1.0+2.6*a[0].z/span)>b[2]*(1.0+2.6*b[0].z/span))
    for row: Array in ranked:
        var p: Vector3 = row[0]
        var gap := minf(row[2],span*0.17)
        for disk in disks:
            gap=minf(gap,Vector2(p.x-disk.x,p.z-disk.z).length()-disk.y*0.72)
        if gap<span*0.020: continue
        var rad := 0.18+rng.next()*0.2
        var scale_v := gap/(rad*1.42)
        var frame := Transform3D(Basis.from_scale(Vector3.ONE*scale_v),p)
        var pool := pool_at(cap,p,scale_v,rad)
        var tint: Color = (SpecAccents.MOSS[posmod(sd,SpecAccents.MOSS.size())] as Color).lerp(Color(1.2,1.1,0.6),rng.next()*0.3)
        var start := group.get_child_count()
        var on := SpecPlants.cushion(group,rng,pool,Vector3.ZERO,rad,0.035+rng.next()*0.03,tint)
        if on.is_empty(): continue
        var bed := group.get_child(start) as MeshInstance3D
        bed.transform=frame
        bounds_all=frame*bed.get_aabb()
        peak=Vector3(0,bounds_all.end.y,0)
        SpecPlants.scatter(group,rng,on,Vector3.ZERO,rad*0.9,300+int(rng.next()*300),"moss",3.6+rng.next()*1.6,0.3,tint)
        SpecPlants.scatter(group,rng,on,Vector3.ZERO,rad*0.7,6+int(rng.next()*16),"grass",1.4+rng.next()*1.0,0.6,Color(0.9,1,0.8))
        if rng.next()<0.3:
            SpecPlants.scatter(group,rng,on,Vector3.ZERO,rad*0.4,1+int(rng.next()*2),"tuft",0.9+rng.next()*0.5,0.3)
        if rng.next()<0.35:
            SpecPlants.scatter(group,rng,on,Vector3.ZERO,0.05,1+int(rng.next()*2),"fern",0.3+rng.next()*0.15,0.5)
        for i in range(group.get_child_count()-1,start,-1):
            var node := group.get_child(i) as MultiMeshInstance3D
            node.transform=frame
            trim(node,gap/scale_v,frame)
        if peak.y>(frame*bed.get_aabb()).end.y:
            tips.append([peak,Vector3.UP,"moss",obstacles.size()])
        obstacles.append(bounds_all)
        disks.append(Vector3(p.x,gap,p.z))
        patches+=1
        if patches>=count: break
    SpecUtil.batch(group)
    for node in group.get_children():
        group.remove_child(node)
        node.set_meta("gene","moss")
        node.set_meta("our_life",true)
        root.add_child(node)
    group.free()
