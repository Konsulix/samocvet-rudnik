## Closed sweeps of silicified growth layers. Around each section the
## positive winding goes from the outside of the layer to its cut face.
extends RefCounted

var positions := PackedVector3Array()
var normals := PackedVector3Array()
var pattern := PackedVector2Array()
var layer := PackedVector2Array()
var finish := PackedColorArray()
var indices := PackedInt32Array()
var pin: Array[Vector3]
var marker := 0
var volume := 0.0
var sweeps: Array[Vector3i] = []
var cover: Array[PackedVector4Array] = []
var bounds: Array[AABB] = []

func vertex(p: Vector3, uv: Vector2, uv2: Vector2, polish: Color) -> void:
    positions.append(p)
    pattern.append(uv)
    layer.append(uv2)
    finish.append(polish)

func join(count: int) -> void:
    var start := positions.size()-2*count
    for i in count:
        var a := start+i
        var b := start+(i+1)%count
        indices.append(a)
        indices.append(a+count)
        indices.append(b)
        indices.append(b)
        indices.append(a+count)
        indices.append(b+count)

func _close(start: int, count: int, end: bool) -> void:
    var p := Vector3.ZERO
    for i in count:
        p += positions[start+i]
    var hub := positions.size()
    vertex(p/count,Vector2(0,pattern[start].y),layer[start],finish[start])
    for i in count:
        indices.append(hub)
        indices.append(start+(i+int(end))%count)
        indices.append(start+(i+int(not end))%count)

func seal(start: int, sides: int, curved: bool) -> void:
    var steps := roundi(float(positions.size()-start)/sides)-1
    sweeps.append(Vector3i(start,steps,sides))
    _close(start,sides,false)
    _close(start+sides*steps,sides,true)
    # A strip can be almost flat or curl back over its own root. Sample
    # between opposite faces, using several rows across a rolled section.
    var hull := PackedVector4Array()
    var box := AABB(positions[start],Vector3.ZERO)
    var reach := 0.0
    var samples := [4,10,16] if curved else [7]
    for j in range(3,steps,6 if curved else 5):
        var index := start+j*sides
        for i: int in samples:
            var a := positions[index+i]
            var b := positions[index+sides-i]
            var c := (a+b)*0.5
            var r := clampf(a.distance_to(b)*0.61,0.076,0.173)
            if curved:
                r += 0.035
            hull.append(Vector4(c.x,c.y,c.z,r))
            box = box.expand(c)
            reach = maxf(reach,r)
    cover.append(hull)
    bounds.append(box.grow(reach*2.35))

func _shadow(sweep: int, index: int) -> float:
    var p := positions[index]
    var n := normals[index]
    var dim := 0.0
    for j in cover.size():
        if j==sweep or not bounds[j].has_point(p):
            continue
        for sphere in cover[j]:
            var v := Vector3(sphere.x,sphere.y,sphere.z)-p
            var d2 := v.length_squared()
            if d2>=5.52*sphere.w*sphere.w:
                continue
            var d := sqrt(d2)
            var facing := n.dot(v)/maxf(0.0001,d)
            var w := 1.0-smoothstep(0.62,2.35,d/sphere.w)
            dim = maxf(dim,w*clampf(0.63+0.69*facing,0.0,1.0))
    return 1.0-0.71*dim

# Visibility changes more slowly than the contours at a fracture. Sample
# it on a coarser grid, then interpolate across each closed section.
func _shade(k: int) -> void:
    var shape := sweeps[k]
    var start := shape.x
    var steps := shape.y
    var sides := shape.z
    var stride := 3 if steps%3==0 else 5
    var mask := PackedFloat32Array()
    mask.resize((steps+1)*sides)
    for row in range(0,steps+1,stride):
        for i in range(0,sides,4):
            var at := row*sides+i
            mask[at] = _shadow(k,start+at)
        for i in range(0,sides,4):
            var at := row*sides+i
            var next := row*sides+(i+4)%sides
            for j in range(1,4):
                mask[at+j] = lerpf(mask[at],mask[next],0.25*j)
    for row in range(steps+1):
        var first := row-row%stride
        var last := mini(first+stride,steps)
        var t := float(row-first)/stride
        for i in sides:
            finish[start+row*sides+i].r *= lerpf(mask[first*sides+i],mask[last*sides+i],t)

func _smooth() -> void:
    var six := 0.0
    normals.resize(positions.size())
    for i in range(0,indices.size(),3):
        var a := indices[i]
        var b := indices[i+1]
        var c := indices[i+2]
        var n := (positions[c]-positions[a]).cross(positions[b]-positions[a])
        six += positions[a].dot(n)
        normals[a] += n
        normals[b] += n
        normals[c] += n
    volume = absf(six)/6.0
    for i in normals.size():
        normals[i] = normals[i].normalized()
    for k in sweeps.size():
        _shade(k)
    pin = [positions[marker],normals[marker]]

func mount(root: Node3D, parent: ShaderMaterial, part_name: String, shader: Shader) -> MeshInstance3D:
    _smooth()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = positions
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = pattern
    arrays[Mesh.ARRAY_TEX_UV2] = layer
    arrays[Mesh.ARRAY_COLOR] = finish
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var material := ShaderMaterial.new()
    material.shader = shader
    for key in ["mineral","rind","ink","heart","jasper","honey","ivory","chalcedony",
            "husk","weathered","drift","growth"]:
        material.set_shader_parameter(key,parent.get_shader_parameter(key))
    var slab := MeshInstance3D.new()
    slab.name = part_name
    slab.mesh = mesh
    slab.material_override = material
    root.add_child(slab)
    return slab
