## --headless --path godot -s <absolute path> -- 1-48
## Rebuild on a worker, verify labels and all mesh channels, then find
## disconnected shells in the actual arrays supplied to the renderer.
extends SceneTree

const Stone := preload("res://scripts/astra/siderite.gd")
const SCALE := 24.

class Piece:
    var points := PackedVector3Array()
    var box: AABB
    var surface := TriangleMesh.new()
    var label: String
    var fixed := false
    var near: Array[int] = []

    func prepare(title: String) -> void:
        label = title
        box = AABB(points[0],Vector3.ZERO)
        for v in points: box=box.expand(v)
        box = box.grow(.00013)
        surface.create_from_faces(points)

    func has_point(p: Vector3) -> bool:
        if not box.has_point(p): return false
        var forward := Vector3(.261,.883,.426).normalized()
        var hits := 0
        for i in 16:
            var h := surface.intersect_ray(p,forward)
            if h.is_empty(): break
            p = h.position + forward*.0004
            hits+=1
        return hits%2==1

    func cuts(other: Piece) -> bool:
        if not box.intersects(other.box): return false
        if has_point(other.points[0]) or other.has_point(points[0]): return true
        for i in range(0,points.size(),3):
            var a := points[i]
            var b := points[i+1]
            var c := points[i+2]
            if not other.surface.intersect_segment(a,b).is_empty(): return true
            if not other.surface.intersect_segment(b,c).is_empty(): return true
            if not other.surface.intersect_segment(c,a).is_empty(): return true
        return false

var errors := 0
var hosts := 0
var shells := 0
var isolated := 0
var integrity := 100

func _init() -> void:
    _run.call_deferred()

func _build(i: int) -> Node3D:
    return Stone.build(i,{integ=integrity})

func _test(condition: bool, sd: int, why: String) -> void:
    if not condition:
        errors += 1
        print("CHECK FAILED ",sd," ",why)

func _parent(tree: PackedInt32Array, i: int) -> int:
    while i!=tree[i]:
        tree[i]=tree[tree[i]]
        i = tree[i]
    return i

func _components(verts: PackedVector3Array, title: String) -> Array[Piece]:
    var owner := {}
    var tree := PackedInt32Array()
    var t := 0
    var pieces: Array[Piece] = []
    for i in range(0,verts.size(),3):
        tree.append(t)
        var old := t
        for k in 3:
            var v := verts[i+k]
            if owner.has(v):
                var previous := _parent(tree,owner[v])
                tree[old]=previous
                old=previous
            else:
                owner[v] = old
        t+=1
    var ids := {}
    for j in tree.size():
        var p := _parent(tree,j)
        if not ids.has(p):
            var piece := Piece.new()
            pieces.append(piece)
            ids[p] = piece
        var part: Piece = ids[p]
        for k in 3: part.points.append(verts[j*3+k]*SCALE)
    for i in pieces.size():
        pieces[i].prepare(title+"."+str(i))
    return pieces

func _support(sd: int, pieces: Array[Piece]) -> void:
    shells+=pieces.size()
    for i in pieces.size():
        var a := pieces[i]
        for j in i:
            var b := pieces[j]
            if a.fixed and b.fixed: continue
            if not a.box.intersects(b.box): continue
            var yes := a.cuts(b) if a.points.size()<=b.points.size() else b.cuts(a)
            if not yes and not b.fixed: yes = b.cuts(a)
            if yes:
                a.near.append(j)
                b.near.append(i)
                if b.fixed: a.fixed=true
    var changed := true
    while changed:
        changed = false
        for a in pieces:
            if not a.fixed: continue
            for j in a.near:
                if not pieces[j].fixed:
                    pieces[j].fixed=true
                    changed=true
    for a in pieces:
        if not a.fixed:
            isolated+=1
            print("GAP ",sd," ",a.label," ",a.box.get_center()/SCALE," ",a.box.size/SCALE)

# Every boundary of a solid must have its oppositely oriented mate.
func _topology(sd: int, label: String, data: Array) -> void:
    var edges := {}
    var labels := {}
    var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
    var stale := 0
    for i in range(0,verts.size(),3):
        var face := (verts[i+2]-verts[i]).cross(verts[i+1]-verts[i])
        if face.dot(normals[i]+normals[i+1]+normals[i+2])<=0.: stale+=1
        for j in 3:
            var p := verts[i+j]
            var q := verts[i+(j+1)%3]
            if not labels.has(p): labels[p]=labels.size()
            if not labels.has(q): labels[q]=labels.size()
            var x: int = labels[p]
            var y: int = labels[q]
            var key := (mini(x,y)<<32)|maxi(x,y)
            var value: int = edges.get(key,0)+(1 if x<y else -1)
            if value==0: edges.erase(key)
            else: edges[key]=value
    if not edges.is_empty() or stale>0:
        print("WIND ",sd," ",label," unmatched=",edges.size()," normals=",stale)
        errors+=1

func _inspect(sd: int) -> void:
    var thread := Thread.new()
    var status := thread.start(_build.bind(sd))
    _test(status==OK,sd,"worker")
    # Keep the main loop serving rendering and resource requests.
    while thread.is_alive(): await process_frame
    var copy: Node3D = thread.wait_to_finish()
    var node := _build(sd)
    var genes: Dictionary = node.get_meta("astra_genes")
    var grown: Dictionary = node.get_meta("grown")
    var pieces: Array[Piece] = []
    _test(genes.size()<=5 and genes.size()==grown.size(),sd,"badge count")
    _test(genes==Stone.genes(sd),sd,"seed-only lookup")
    _test(node.get_meta("rock_share")==Stone.rock_share(sd),sd,"rock share")
    for key in ["astra_genes","grown","glow","composition","siderite_host","siderite_palette","mass","palette"]:
        _test(node.get_meta(key)==copy.get_meta(key),sd,key)
    var sum := 0
    for child in node.get_children():
        if not child is MeshInstance3D: continue # common sprout controller
        var another: MeshInstance3D = copy.get_child(child.get_index())
        _test(child.transform==another.transform,sd,"pose")
        var arr: Array = child.mesh.surface_get_arrays(0)
        var data := another.mesh.surface_get_arrays(0)
        _test(hash(arr)==hash(data),sd,"geometry "+str(child.name))
        var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        if arr[Mesh.ARRAY_INDEX]!=null:
            var flat := PackedVector3Array()
            for idx in arr[Mesh.ARRAY_INDEX]: flat.append(verts[idx])
            verts=flat
        if child.transform!=Transform3D.IDENTITY: verts=child.transform*verts
        if OS.get_cmdline_user_args().has("topology"): _topology(sd,child.name,arr)
        sum += verts.size()
        var valid := true
        for p in verts:
            if not p.is_finite(): valid=false
        _test(valid,sd,"finite "+str(child.name))
        if child.has_meta("base"):
            var host := Piece.new()
            host.points = Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*verts
            host.prepare("host")
            host.fixed = true
            pieces.push_front(host)
            hosts+=1
        else:
            pieces.append_array(_components(verts,child.name))
    if genes.has("floater"): pieces[0].fixed=true
    var pins := PackedVector3Array()
    for key in genes:
        _test(grown.has(key) and not grown[key].is_empty(),sd,"pin "+key)
        if not grown.has(key): continue
        for entry in grown[key]:
            _test(entry.size()==2,sd,"pair "+key)
            if entry.size()!=2: continue
            var p: Vector3 = entry[0]
            var n: Vector3 = entry[1]
            _test(p.is_finite() and n.is_normalized(),sd,"normal "+key)
            for other in pins:
                _test(p.distance_to(other)>.04,sd,"separate label "+key)
            pins.append(p)
            var found := false
            for a in pieces:
                if (a.label=="host")!=(key in ["septaria","sprout"]): continue
                var q := p*SCALE
                if not a.box.grow(.16).has_point(q): continue
                if not a.surface.intersect_segment(q+n*.18,q-n*.18).is_empty():
                    found = true
                    break
                # The segment query can reject a hit shared by every
                # incident triangle at a sharp corner. Accept only an
                # exact vertex of this same rendered shell in that case.
                if a.points.has(q):
                    print("VERTEX ",sd," ",key," ",a.label," ",p)
                    found = true
                    break
            _test(found,sd,"surface "+key+" "+str(p))
    _test(sum<600000,sd,"triangles")
    _support(sd,pieces)
    print("CHECKED ",sd," ",node.get_meta("composition")," ",node.get_meta("siderite_host"),
            " ",pieces.size()," ",genes.keys())
    node.free()
    copy.free()

func _run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("integ="): integrity=int(arg.get_slice("=",1))
    for s in OS.get_cmdline_user_args()[0].split(","):
        var interval := s.split("-")
        for i in range(int(interval[0]),int(interval[-1])+1): await _inspect(i)
    print("RESULT hosts=",hosts," shells=",shells," isolated=",isolated," errors=",errors)
    quit(1 if errors+isolated>0 else 0)
