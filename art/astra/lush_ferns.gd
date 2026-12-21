## --headless --path godot -s <absolute script>. Offline only. Split the
## native fern scans at connected components, preserving UVs and tangents.
## Align each frond with +Z, with an actual stalk vertex at its pivot.
extends SceneTree

var blades := []

func _init() -> void:
    run.call_deferred()

func split(mesh: ArrayMesh) -> void:
    var source := mesh.surface_get_arrays(0)
    var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
    var index: PackedInt32Array = source[Mesh.ARRAY_INDEX]
    var labels := PackedInt32Array()
    for i in points.size(): labels.append(i)
    for i in range(0,index.size(),3):
        var a := labels[index[i]]
        for j in [1,2]:
            var b := labels[index[i+j]]
            if b==a: continue
            for k in labels.size():
                if labels[k]==b: labels[k]=a
    var parts := {}
    for i in index:
        if not parts.has(labels[i]): parts[labels[i]]=PackedInt32Array()
        parts[labels[i]].append(i)
    assert(parts.size()==7)
    for original: PackedInt32Array in parts.values():
        var foot := Vector3.INF
        var tip := Vector3.ZERO
        for i in original:
            if points[i].length_squared()<foot.length_squared(): foot=points[i]
            if points[i].length_squared()>tip.length_squared(): tip=points[i]
        var dir := tip-foot
        var flat := Vector2(dir.x,dir.z)
        var turn := Basis(Vector3.RIGHT,atan2(dir.y,flat.length()))*Basis(Vector3.UP,-atan2(flat.x,flat.y))
        var vertices := PackedVector3Array()
        var normals := PackedVector3Array()
        var tangents := PackedFloat32Array()
        var uv := PackedVector2Array()
        var indices := PackedInt32Array()
        var remap := {}
        var tan: PackedFloat32Array = source[Mesh.ARRAY_TANGENT]
        for i in original:
            if not remap.has(i):
                remap[i]=vertices.size()
                vertices.append(turn*(points[i]-foot))
                normals.append(turn*source[Mesh.ARRAY_NORMAL][i])
                var t := turn*Vector3(tan[4*i],tan[4*i+1],tan[4*i+2])
                tangents.append_array([t.x,t.y,t.z,tan[4*i+3]])
                uv.append(source[Mesh.ARRAY_TEX_UV][i])
            indices.append(remap[i])
        var arrays := []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX]=vertices
        arrays[Mesh.ARRAY_NORMAL]=normals
        arrays[Mesh.ARRAY_TANGENT]=tangents
        arrays[Mesh.ARRAY_TEX_UV]=uv
        arrays[Mesh.ARRAY_INDEX]=indices
        var blade := ArrayMesh.new()
        blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        # Keep the actual CPU vertices for crown and stalk tests.
        blades.append({mesh=blade,points=vertices,reach=dir.length(),tris=indices.size()/3})
        print("LEAF ",blades.size()," ",blade.get_aabb())

func run() -> void:
    var source = load("res://scripts/specimen/spec_plants.gd")
    for mesh in source.meshes("fern"): split(mesh)
    var pack := Resource.new()
    pack.set_meta("blades",blades)
    quit(ResourceSaver.save(pack,"res://assets/astra/life/fern_blades.res",ResourceSaver.FLAG_COMPRESS))
