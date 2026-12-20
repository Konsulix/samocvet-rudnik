## Common growth samples from art/astra/life_bake.gd. Each row is a point
## on rock, its normal and the radius of an empty vertical cylinder.
extends RefCounted

static var groups := {}
static var pending := {}
static var lock := Mutex.new()

static func prepare(kinds: Array) -> void:
    lock.lock()
    for key: String in kinds:
        var kind: String = {"fern":"fronds","fungi":"mushrooms"}.get(key,key)
        if kind not in ["moss","lichen","fronds","flowers","mushrooms"]: continue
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
var triangles := 0
var ceiling := -INF
var counts := {}

func room(row: Array, slot: Dictionary) -> float:
    if row.size()<3: return 0.0
    var radius: float = row[2]
    if not slot.is_empty():
        var d: Vector3 = row[0]-slot.pos
        radius = minf(radius,Vector2(d.x,d.z).length()-slot.size)
    return radius

func plant(kind: String, sample: Dictionary, row: Array, reach: float, height: float) -> void:
    var up := Vector3.UP.lerp(row[1],0.65 if kind in ["lichen","moss"] else 0.19).normalized()
    var turn := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,rng.randf()*TAU)
    var scale_v: float = height/sample.height
    # The radius includes every leaf. Add the horizontal excursion of the
    # tilted axis, so bends, leaning stems and wide caps all fit in the disk.
    var radial: float = sample.radius+sample.height*Vector2(up.x,up.z).length()
    scale_v = minf(scale_v,reach*0.94/radial)
    var size: float = sample.height*scale_v
    var buried := 0.075
    if kind=="moss": buried=0.21
    if kind=="fronds": buried=0.17
    if kind=="lichen": buried=0.54
    var basis := turn.scaled(Vector3.ONE*scale_v)
    var origin: Vector3 = row[0]-basis*sample.base-Vector3.UP*(size*buried)
    var tint: Color = sample.tint
    var key: Mesh = sample.mesh
    if not batches.has(key): batches[key] = [kind,sample,[]]
    var light := rng.randf_range(0.84,1.14)
    batches[key][2].append([Transform3D(basis,origin),Color(tint.r*light,tint.g*light,tint.b*light,tint.a)])
    counts[kind] = counts.get(kind,0)+1
    triangles += sample.tris
    ceiling = maxf(ceiling,row[0].y+size+radial*scale_v)

func scatter(kind: String, sample: Dictionary, sites: Array, count: int, height: float) -> void:
    for i in count:
        if triangles+sample.tris>84000 and i>0: break
        var best := -INF
        var chosen := -1
        var target := span*height*(1.0 if i==0 else rng.randf_range(0.54,0.87))
        var wish: float = target*(sample.radius/sample.height+0.12)
        for j in sites.size():
            var row: Array = sites[j]
            var p: Vector3 = row[0]
            var radius: float = minf(row[2],wish)
            for other in used:
                radius=minf(radius,Vector2(p.x-other.x,p.z-other.z).length()-other.y)
            if radius<=0.0: continue
            var score := radius*(1.0+p.z/span*1.12+absf(p.x)/span*0.34+rng.randf()*0.13)
            if score>best:
                best = score
                chosen = j
        if chosen<0: break
        var site: Array = sites[chosen]
        var pt: Vector3 = site[0]
        var gap: float = minf(wish,site[2])
        for prev in used:
            gap=minf(gap,Vector2(pt.x-prev.x,pt.z-prev.z).length()-prev.y)
        if i>0 and gap<wish*0.28: break
        used.append(Vector3(pt.x,gap,pt.z))
        plant(kind,sample,site,gap,target)

func grow(root: Node3D, sd: int, kinds: Array, width: float, sparse: bool) -> void:
    span = width
    rng.seed = sd ^ 0x7d501a
    var spots: Array = root.get_meta("life_spots",[])
    var slot: Dictionary = root.get_meta("companion_slot",{})
    var area: Array = spots if sparse else root.get_meta("life_area",spots)
    var sites := []
    for row: Array in area:
        var r := room(row,slot)
        if r>span*0.0025: sites.append([row[0],row[1],r])
    if sites.is_empty(): return
    for spec: Array in [["flowers","flowers",3,0.144],["fern","fronds",4,0.124],["fungi","mushrooms",4,0.081],["lichen","lichen",9,0.005]]:
        if not kinds.has(spec[0]) and not kinds.has(spec[1]): continue
        var parts := samples(spec[1])
        var sample: Dictionary = parts[posmod(sd-1,parts.size())]
        scatter(spec[1],sample,sites,spec[2],spec[3])
    if kinds.has("moss"):
        var parts := samples("moss")
        for row: Array in sites:
            var p: Vector3 = row[0]
            var patch := 0.61+0.20*sin(p.x*19.0+sd)+0.19*cos(p.z*24.0+p.x*9.0)
            if rng.randf()>patch or row[2]<span*0.004: continue
            var h := span*patch*rng.randf_range(0.018,0.037)
            for j in 3:
                var sample: Dictionary = parts[rng.randi_range(0,parts.size()-1)]
                if triangles+sample.tris>108000: break
                plant("moss",sample,row,row[2],h*rng.randf_range(0.74,1.12))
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
        if batch[0]!="moss": node.set_meta("stand",true)
        root.add_child(node)
