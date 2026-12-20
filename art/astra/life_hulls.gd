## Run headless after changing a source scan. Collision vertices only.
## No growth, transforms, random seeds, materials or render meshes here.
extends SceneTree

var hulls := {}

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
    quit(ResourceSaver.save(data,"res://assets/astra/life/hulls.res",ResourceSaver.FLAG_COMPRESS))
