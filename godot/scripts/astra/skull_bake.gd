## Offline only. Run after a scan changes, with --headless -s res://scripts/astra/skull_bake.gd.
## Two bytes per original vertex: sky visibility and signed local relief.
extends SceneTree

const Scan := preload("res://scripts/astra/skull_scan.gd")
const SAMPLES := 96

func _init() -> void:
    var light := Resource.new()
    var directions := PackedVector3Array()
    for i in SAMPLES:
        var y := (i + 0.5) * 2.0 / SAMPLES - 1.0
        directions.push_back(Vector3(sqrt(1.0-y*y), y, 0).rotated(Vector3.UP, i*2.39996323))
    for id: String in Scan.IDS:
        var parts: Dictionary = Scan.read_scan(id).parts
        var soup := PackedVector3Array()
        for part: Scan in parts.values():
            for j in part.faces: soup.append(part.verts[j])
        var solid := TriangleMesh.new()
        solid.create_from_faces(soup)
        var record := {}
        for key: String in parts:
            var part: Scan = parts[key]
            var field := PackedByteArray()
            var curve := PackedFloat32Array()
            var count := PackedInt32Array()
            curve.resize(part.verts.size())
            count.resize(part.verts.size())
            for i in part.faces.size():
                var a := part.faces[i]
                var b := part.faces[i-2 if i%3 == 2 else i+1]
                curve[a] += part.normals[a].dot((part.verts[a]-part.verts[b]).normalized())
                count[a] += 1
            for i in part.verts.size():
                var p := part.verts[i]
                var n := part.normals[i]
                var sky := 0.0
                for d in directions:
                    var cos_n := d.dot(n)
                    if cos_n <= 0.0: continue
                    var hit := solid.intersect_ray(p+n*0.0025, d)
                    if hit.is_empty():
                        sky += cos_n
                    else:
                        sky += cos_n * smoothstep(0.03,0.54,p.distance_to(hit.position))
                field.append(roundi(clampf(4.0*sky/SAMPLES,0,1)*255))
                field.append(roundi(clampf(0.5+curve[i]*1.65/maxi(1,count[i]),0,1)*255))
            record[key] = field
        light.set_meta("scan_"+id, record)
        print("Baked ", id)
    quit(ResourceSaver.save(light,Scan.LIGHT,ResourceSaver.FLAG_COMPRESS))

