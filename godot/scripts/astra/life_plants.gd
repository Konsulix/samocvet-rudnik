## Common growth samples from art/astra/life_bake.gd. Each row is a point
## on rock, its normal and the radius of an empty vertical cylinder.
extends RefCounted

const Bubbles := preload("res://scripts/astra/common/bubbles.gd")

static func bubbles(root: Node3D, sd: int, width: float) -> Array:
    var sites := []
    for row: Array in root.get_meta("life_spots",[]):
        if row[2]>=0.009*width: sites.append(row)
    if sites.is_empty(): return []
    var pins := Bubbles.grow(root,sd,sites,width/2.5,samples("bubbles")[0])
    root.set_meta("life_bubbles",true)
    return pins

static var groups := {}
static var pending := {}
static var packs := []
static var lock := Mutex.new()

static func prepare(kinds: Array) -> void:
    lock.lock()
    # Let the first stone build overlap the glTF and texture loads.
    if "moss" in kinds and packs.is_empty():
        var resources := ["res://scripts/astra/life_moss.gd"]
        for pack: String in ["moss_01","grass_bermuda_01","grass_medium_02","fern_02"]:
            var folder := "res://assets/plants/"+pack+"/"
            resources.append(folder+pack+".gltf")
            resources.append(folder+"textures/"+pack+"_diff_1k.png")
            resources.append(folder+"textures/"+pack+"_nor_gl_1k.jpg")
        for suffix: String in ["diff","nrm","height"]:
            resources.append("res://assets/plants/moss_bed/moss_bed_"+suffix+".png")
        for path: String in resources:
            if ResourceLoader.load_threaded_request(path)==OK: packs.append(path)
    for key: String in kinds:
        var kind: String = {"fern":"fronds","fungi":"mushrooms"}.get(key,key)
        if kind not in ["lichen","fronds","flowers","mushrooms","bubbles"]: continue
        if groups.has(kind) or pending.has(kind): continue
        var path := "res://assets/astra/life/"+kind+".res"
        if ResourceLoader.load_threaded_request(path)==OK: pending[kind]=path
    lock.unlock()

static func samples(kind: String) -> Array:
    lock.lock()
    if not groups.has(kind):
        var data: Resource
        if pending.has(kind):
            data=ResourceLoader.load_threaded_get(pending[kind])
            pending.erase(kind)
        else:
            data=load("res://assets/astra/life/"+kind+".res")
        groups[kind] = data.get_meta("parts")
    var parts: Array = groups[kind]
    lock.unlock()
    return parts

var rng := RandomNumberGenerator.new()
var used: Array[Vector3] = []
var batches := {}
var span := 1.0
var card_height := 1.0
var triangles := 0
var counts := {}
var moss_site := []
var moss: RefCounted
var tips := []
var variant := 0
var obstacles: Array[AABB] = []
var cushions: Array[Vector3] = []

func room(row: Array, slot: Dictionary) -> float:
    if row.size()<3: return 0.0
    var radius: float = row[2]
    if not slot.is_empty():
        var d: Vector3 = row[0]-slot.pos
        radius = minf(radius,Vector2(d.x,d.z).length()-slot.size)
    return radius

func plant(kind: String, sample: Dictionary, row: Array, reach: float, height: float) -> void:
    var up := Vector3.UP.lerp(row[1],0.035).normalized()
    var turn := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,rng.randf()*TAU)
    var scale_v: float = height/sample.height
    # The radius includes every leaf. Add the horizontal excursion of the
    # tilted axis, so bends, leaning stems and wide caps all fit in the disk.
    var lean := Vector2(up.x,up.z).length()
    var width := clampf((reach*0.94/scale_v-sample.height*lean)/sample.radius,
        0.335 if kind=="fronds" else 0.76,1.0)
    var radial: float = sample.radius*width+sample.height*lean
    scale_v = minf(scale_v,reach*0.94/radial)
    var size: float = sample.height*scale_v
    var buried := 0.075
    if kind=="fronds": buried=0.17
    var basis := turn*Basis.from_scale(Vector3(width,1.0,width)*scale_v)
    var origin: Vector3 = row[0]-basis*sample.base-Vector3.UP*(size*buried)
    var tint: Color = sample.tint
    var key: Mesh = sample.mesh
    if not batches.has(key): batches[key] = [kind,sample,[]]
    var light := rng.randf_range(0.84,1.14)
    var xf := Transform3D(basis,origin)
    batches[key][2].append([xf,Color(tint.r*light,tint.g*light,tint.b*light,tint.a)])
    if kind in ["flowers","mushrooms"]:
        var tip: Vector3 = preload("res://assets/astra/life/support.res").get_meta(kind)[variant]
        tips.append([xf*tip,up,kind,obstacles.size()])
    obstacles.append(xf*key.get_aabb())
    counts[kind] = counts.get(kind,0)+1
    triangles += sample.tris

func scatter(kind: String, sample: Dictionary, sites: Array, count: int, height: float) -> void:
    for i in count:
        if triangles+sample.tris>84000 and i>0: break
        var best := -INF
        var chosen := -1
        var target := card_height*height*(1.0 if i==0 else rng.randf_range(0.52,0.78))
        var wish: float = target*(sample.radius/sample.height*(0.70 if kind=="fronds" else 1.0)+0.035)
        for j in sites.size():
            var row: Array = sites[j]
            var p: Vector3 = row[0]
            var radius: float = minf(row[3],wish)
            for other in used:
                radius=minf(radius,Vector2(p.x-other.x,p.z-other.z).length()-other.y*0.68)
            if radius<=0.0: continue
            var score := radius*(1.0+p.z/span*1.6+absf(p.x)/span*0.64+rng.randf()*0.13)
            if kind=="fronds": score*=0.65+absf(p.x)/span*1.8
            if score>best:
                best = score
                chosen = j
        if chosen<0: break
        var site: Array = sites[chosen]
        var pt: Vector3 = site[0]
        var gap: float = minf(wish,site[3])
        for prev in used:
            gap=minf(gap,Vector2(pt.x-prev.x,pt.z-prev.z).length()-prev.y*0.68)
        if gap<wish*(0.39 if i>0 else 0.16): break
        used.append(Vector3(pt.x,gap,pt.z))
        plant(kind,sample,site,gap,target)
        if kind=="fronds":
            for fraction: float in [0.85,0.68]:
                plant(kind,sample,site,gap,target*fraction)

# Drape the common bed over the exact cap. A flat tangent disk can cut
# across a hollow. Reproject every vertex and tuck its outer ring inside.
func carpet(root: Node3D, kind: String, sample: Dictionary, sites: Array, count: int) -> void:
    var cap: Array = root.get_meta("life_top",[])
    if cap.is_empty(): return
    var top: TriangleMesh = cap[0]
    var mag: float = cap[1]
    var data: Array = sample.data
    var source: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var points := PackedVector3Array()
    var normals := PackedVector3Array()
    var tangents := PackedFloat32Array()
    var uv := PackedVector2Array()
    var uv2 := PackedVector2Array()
    var indices := PackedInt32Array()
    var initial := cushions.size()
    for row: Array in sites:
        var p: Vector3 = row[0]
        var radius := minf(row[2]*0.96,span*0.040)
        var q := Vector2(p.x,p.z)
        for used_site in cushions:
            radius=minf(radius,q.distance_to(Vector2(used_site.x,used_site.z))-used_site.y*0.76)
        if radius<span*0.013: continue
        var factor: float = radius/sample.radius
        var start := points.size()
        var yaw := rng.randf()*TAU
        var spin := Basis(Vector3.UP,yaw)
        for v in source:
            var at := p+spin*v*factor
            var hit := top.intersect_segment((at+Vector3.UP*span)*mag,(at-Vector3.UP*span)*mag)
            if hit.is_empty(): break
            at.y=hit.position.y/mag+factor*(v.y-sample.base.y-0.002)
            points.append(at)
            normals.append(hit.normal)
            var x := (spin*Vector3.LEFT).slide(hit.normal).normalized()
            tangents.append(x.x)
            tangents.append(x.y)
            tangents.append(x.z)
            tangents.append(1.0)
        if points.size()!=start+source.size():
            points.resize(start)
            normals.resize(start)
            tangents.resize(4*start)
            continue
        var box := AABB(points[start],Vector3.ZERO)
        for k in range(start+1,points.size()): box=box.expand(points[k])
        obstacles.append(box)
        cushions.append(Vector3(q.x,radius,q.y))
        uv.append_array(data[Mesh.ARRAY_TEX_UV])
        uv2.append_array(data[Mesh.ARRAY_TEX_UV2])
        for i in data[Mesh.ARRAY_INDEX]: indices.append(i+start)
        if cushions.size()-initial==count: break
    if points.is_empty(): return
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=points
    arrays[Mesh.ARRAY_NORMAL]=normals
    arrays[Mesh.ARRAY_TANGENT]=tangents
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_TEX_UV2]=uv2
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var node := MeshInstance3D.new()
    node.mesh=mesh
    var mat := ShaderMaterial.new()
    mat.shader=preload("res://shaders/astra/life_bed.gdshader")
    for key in ["bed","bed_n","bed_h","tint"]:
        mat.set_shader_parameter(key,sample.material.get_shader_parameter(key))
    node.material_override=mat
    node.set_meta("gene",kind)
    node.set_meta("our_life",true)
    root.add_child(node)
    counts[kind]=cushions.size()-initial
    triangles+=(cushions.size()-initial)*sample.tris

func grow(root: Node3D, sd: int, kinds: Array, width: float, sparse: bool) -> void:
    span = width
    rng.seed = sd ^ 0x7d501a
    var spots: Array = root.get_meta("life_spots",[])
    var slot: Dictionary = root.get_meta("companion_slot",{})
    var area: Array = spots if sparse else root.get_meta("life_area",spots)
    var sites := []
    for row: Array in area:
        var r := room(row,slot)
        if r>span*0.0025: sites.append([row[0],row[1],r,row[3] if row.size()>3 else r])
    if sites.is_empty(): return
    if "bubbles" in kinds and not root.has_meta("life_bubbles"):
        if not bubbles(root,sd,width).is_empty(): counts.bubbles=40
    var body := AABB()
    for part in root.get_children():
        if part is MeshInstance3D and part.get_meta("gene","body")=="body":
            var box: AABB = part.transform*part.get_aabb()
            body = body.merge(box) if body.has_volume() else box
    card_height = body.size.y+0.18*body.size.z if body.has_volume() else span
    # On a broad shelf leave one patch of low moss clear of taller plants.
    # A fern can still use the largest opening on the other side.
    if "moss" in kinds and "flies" in kinds:
        var best := 0.0
        for site: Array in sites:
            if site[2]<0.027*span or site[3]<0.109*span or site[1].y<0.92: continue
            var p: Vector3 = site[0]
            var value: float = minf(site[2],span*0.06)*site[1].y*(1.0+p.z/span)
            if value>best:
                best=value
                moss_site=site
        if not moss_site.is_empty():
            var center: Vector3 = moss_site[0]
            used.append(Vector3(center.x,span*0.18,center.z))
    # Match the leading specimen on the gallery card before adding juveniles.
    for spec: Array in [["fern","fronds",1,0.34],["flowers","flowers",1,0.124],["fungi","mushrooms",1,0.106],
            ["fungi","mushrooms",3,0.079],["flowers","flowers",2,0.11],["fern","fronds",1,0.18]]:
        if not kinds.has(spec[0]) and not kinds.has(spec[1]): continue
        var parts := samples(spec[1])
        variant=posmod(sd-1,parts.size())
        var sample: Dictionary = parts[variant]
        var factor := 1.0
        if spec[1]=="mushrooms": factor=[0.70,0.85,0.68,0.95,0.9,0.85,1.05,1.0][posmod(sd-1,8)]
        if spec[1]=="flowers": factor=[1.0,1.2,1.05,0.79,1.4,1.05,1.0,0.70][posmod(sd-1,8)]
        scatter(spec[1],sample,sites,spec[2],spec[3]*factor)
    if kinds.has("moss"):
        lock.lock()
        for i in packs.size():
            if packs[i] is String: packs[i]=ResourceLoader.load_threaded_get(packs[i])
        lock.unlock()
        moss = load("res://scripts/astra/life_moss.gd").new()
        moss.grow(root,sd,sites,span,cushions,moss_site)
        counts.moss=moss.patches
        for tip: Array in moss.tips:
            tip[3]+=obstacles.size()
            tips.append(tip)
        obstacles.append_array(moss.obstacles)
    if kinds.has("lichen"):
        var lichens := samples("lichen")
        carpet(root,"lichen",lichens[posmod(sd-1,lichens.size())],sites,6)
    for batch: Array in batches.values():
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = batch[1].mesh
        mm.use_colors = true
        mm.instance_count = batch[2].size()
        for i in mm.instance_count:
            mm.set_instance_transform(i,batch[2][i][0])
            mm.set_instance_color(i,batch[2][i][1])
        var node := MultiMeshInstance3D.new()
        node.multimesh = mm
        node.material_override = batch[1].material
        node.set_meta("gene",batch[0])
        node.set_meta("our_life",true)
        node.set_meta("stand",true)
        root.add_child(node)
