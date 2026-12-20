## Use the same cushion and scatter passes as SpecimenBuilder._growths.
## Work in the game's plant units, with one local frame per free disk.
extends RefCounted

var obstacles: Array[AABB] = []
var tips := []
var group := Node3D.new()
var clearings := {}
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
func trim(node: MultiMeshInstance3D, radius: float, frame: Transform3D, limit := INF) -> void:
    var mm := node.multimesh
    var bounds := mm.mesh.get_aabb()
    var buf: PackedFloat32Array = node.get_meta("mmbuf")
    var turn := Transform3D(frame.basis.orthonormalized(),Vector3.ZERO)
    var kept := 0
    for i in range(0,buf.size(),16):
        var xf := Transform3D(Vector3(buf[i],buf[i+4],buf[i+8]),Vector3(buf[i+1],buf[i+5],buf[i+9]),
            Vector3(buf[i+2],buf[i+6],buf[i+10]),Vector3(buf[i+3],buf[i+7],buf[i+11]))
        var box := xf*bounds
        var rotated := (turn*xf)*bounds
        var far := rotated.position.abs().max(rotated.end.abs())
        if Vector2(far.x,far.z).length()>radius: continue
        if box.end.y>limit: continue
        if kept!=i:
            for j in 16: buf[kept+j]=buf[i+j]
        kept+=16
        var world := frame*box
        bounds_all=bounds_all.merge(world)
    if kept==0:
        node.free()
    elif kept!=buf.size():
        buf.resize(kept)
        mm.instance_count=kept/16
        mm.buffer=buf
        node.set_meta("mmbuf",buf)

func grow(root: Node3D, sd: int, sites: Array, span: float, disks: Array[Vector3], preferred: Array) -> void:
    var cap: Array = root.get_meta("life_top",[])
    if cap.is_empty(): return
    rng=Rng32.new(sd*7+3)
    var ranked := sites.duplicate()
    ranked.sort_custom(func(a: Array,b: Array) -> bool:
        return a[2]*(1.0+2.6*a[0].z/span)>b[2]*(1.0+2.6*b[0].z/span))
    if not preferred.is_empty():
        ranked.erase(preferred)
        ranked.push_front(preferred)
    # Fill adjoining disks first. A shoulder must meet the existing pad
    # on the surface, even where an abrupt step separates nearby sites.
    var pads := []
    for cluster in 2:
        var start_pad := pads.size()
        for lobe in 4:
            var best := 0.0
            var choice := []
            for row: Array in ranked:
                var p: Vector3 = row[0]
                var gap: float = minf(row[2],span*0.15)
                if gap<span*0.015: continue
                var join := INF
                var clear := true
                for j in pads.size():
                    var d := p.distance_to(pads[j][0])
                    var ratio: float = d/(pads[j][2]+gap)
                    if ratio<(1.05 if j<start_pad else 0.39):
                        clear=false
                        break
                    if j>=start_pad: join=minf(join,ratio)
                if not clear or (lobe>0 and join>0.68): continue
                var score := gap*(1.0+2.6*p.z/span)*maxf(0.65,row[1].y)
                if score>best:
                    best=score
                    choice=[p,row[1],gap]
                    if row==preferred: break
            if choice.is_empty(): break
            pads.append(choice)
    for row: Array in pads:
        var p: Vector3 = row[0]
        var gap: float = row[2]
        var rad := 0.29+rng.next()*0.07
        var scale_v := gap/(rad*1.26)
        var pool := pool_at(cap,p,scale_v,rad)
        var up := Vector3.ZERO
        for pair: Array in pool: up+=pair[1]
        if up.is_zero_approx(): continue
        up=up.normalized()
        var tilt := Basis(Quaternion(Vector3.UP,up))
        var frame := Transform3D(tilt.scaled(Vector3.ONE*scale_v),p)
        for pair: Array in pool:
            pair[0]=tilt.transposed()*pair[0]
            pair[1]=tilt.transposed()*pair[1]
        var tint: Color = (SpecAccents.MOSS[posmod(sd,SpecAccents.MOSS.size())] as Color).lerp(Color(1.2,1.1,0.6),rng.next()*0.3)
        var start := group.get_child_count()
        var on := SpecPlants.cushion(group,rng,pool,Vector3.ZERO,rad,0.068+rng.next()*0.025,tint)
        if on.is_empty(): continue
        var bed := group.get_child(start) as MeshInstance3D
        bed.transform=frame
        bounds_all=frame*bed.get_aabb()
        # Only the inner five rings have no alpha cut. A supporting
        # plane through one of these vertices also has to clear the rim.
        var peak := Vector3.ZERO
        var valid := false
        for j in mini(141,on.size()):
            var at: Vector3 = on[j][0]
            if at.y>=bed.get_aabb().end.y-0.000001:
                peak=frame*at
                valid=true
                break
        SpecPlants.scatter(group,rng,on,Vector3.ZERO,rad*0.94,310,"moss",4.6+rng.next()*1.2,0.3,tint)
        SpecPlants.scatter(group,rng,on,Vector3.ZERO,rad*0.58,28,"grass",1.45+rng.next()*0.6,0.6,Color(0.9,1,0.8))
        if rng.next()<0.3:
            SpecPlants.scatter(group,rng,on,Vector3.ZERO,rad*0.4,1+int(rng.next()*2),"tuft",0.9+rng.next()*0.5,0.3)
        if rng.next()<0.35:
            SpecPlants.scatter(group,rng,on,Vector3.ZERO,0.05,1+int(rng.next()*2),"fern",0.3+rng.next()*0.15,0.5)
        for i in range(group.get_child_count()-1,start,-1):
            var node := group.get_child(i) as MultiMeshInstance3D
            node.transform=frame
            trim(node,gap/scale_v,frame)
        if valid:
            tips.append([peak,up,"moss",obstacles.size()])
            clearings[peak]=group.get_children().slice(start+1)
        obstacles.append(bounds_all)
        disks.append(Vector3(p.x,maxf(gap,span*0.17) if not preferred.is_empty() and p==preferred[0] else gap,p.z))
        patches+=1

# Reserve headroom only on the cushions actually chosen for landing.
# The other cushions keep their full grass and sprig populations.
func finish(root: Node3D, landings: Array) -> void:
    for site: Array in landings:
        var p: Vector3 = site[0]
        if site[2]!="moss" or not clearings.has(p): continue
        for node in clearings[p]:
            trim(node,INF,node.transform,(node.transform.affine_inverse()*p).y)
        clearings.erase(p)
    SpecUtil.batch(group)
    for node in group.get_children():
        group.remove_child(node)
        node.set_meta("gene","moss")
        node.set_meta("our_life",true)
        root.add_child(node)
    group.free()
