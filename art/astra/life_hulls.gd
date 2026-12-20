## Run headless after changing a source scan. Collision vertices only.
## No growth, transforms, random seeds, materials or render meshes here.
extends SceneTree

var hulls := {}
var feet := {}

func _init() -> void:
    run.call_deferred()

func add(key: String, mesh: ArrayMesh) -> void:
    if hulls.has(key): return
    var hull := mesh.create_convex_shape(true,false).points
    var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    # QuickHull can round a vertex. Perches must touch the actual scan.
    var exact := PackedVector3Array()
    for v in hull:
        var best := INF
        var tip := v
        for p in points:
            var d := v.distance_squared_to(p)
            if d<best:
                tip=p
                best=d
        exact.append(tip)
    hulls[key]=exact
    if not key.begins_with("fern"):
        # Include whole triangles crossing the lower stem cut, even on
        # scans containing a bunch of stems offset from the pivot.
        var cut := mesh.get_aabb().position.y+mesh.get_aabb().size.y*0.15
        var box := AABB()
        var idx: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
        for i in range(0,idx.size(),3):
            var a := points[idx[i]]
            var b := points[idx[i+1]]
            var c := points[idx[i+2]]
            if minf(a.y,minf(b.y,c.y))<=cut:
                box=box.expand(a).expand(b).expand(c)
        var corners := PackedVector3Array()
        for i in 8: corners.append(box.get_endpoint(i))
        feet[key]=corners
    print(key," ",hull.size())

func run() -> void:
    for source in [load("res://scripts/specimen/spec_flora.gd"),load("res://scripts/specimen/spec_fungi.gd")]:
        for kind in source.KINDS:
            for look in kind.looks:
                for key in look: add(key,source.model(key))
    var ferns: Array = load("res://scripts/specimen/spec_plants.gd").meshes("fern")
    for i in ferns.size(): add("fern%d"%i,ferns[i])
    var data := Resource.new()
    data.set_meta("vertices",hulls)
    data.set_meta("feet",feet)
    quit(ResourceSaver.save(data,"res://assets/astra/life/hulls.res",ResourceSaver.FLAG_COMPRESS))
