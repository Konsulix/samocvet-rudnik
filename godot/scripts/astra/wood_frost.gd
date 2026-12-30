## A lens of chalcedony sealing the whole heart. Two different curved cuts
## share a frame in the wood. Their outer rims are buried in the inner wall.
extends RefCounted

const Timber := preload("res://scripts/astra/wood_timber.gd")
const Hoar := preload("res://scripts/astra/wood_hoar.gd")
const ROWS := 26

var pin: Array[Vector3]
var volume := 0.0
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var xy := PackedVector2Array()
var depth := PackedVector2Array()
var indices := PackedInt32Array()

func _cap(log: Timber, front: bool, at: Vector2) -> void:
    var sign_z := 1.0 if front else -1.0
    var lip := PackedVector3Array()
    for i in log.steps:
        var edge := log.wall_point(0.92 if front else 0.08,TAU*i/log.steps)
        var q := log.axes.transposed()*(edge-log.start)
        lip.append(Vector3(q.x*1.049,q.y*1.049,q.z))
    var best := INF
    var hub := positions.size()
    for j in range(ROWS+1):
        var t := float(j)/ROWS
        var row := positions.size()
        for i in (log.steps if j>0 else 1):
            var rim := lip[i]
            var p := Vector2(rim.x,rim.y)*t
            var noise := log.noise.get_noise_2dv(p*5.2)
            var seat := log.length if front else 0.0
            var crown := 0.056 if front else 0.034
            var z := lerpf(seat,rim.z,smoothstep(0.72,1.0,t))
            z += sign_z*(crown-0.166*p.length_squared()+0.0024*noise)
            var point := log.start+log.axes*Vector3(p.x,p.y,z)
            var normal := log.axes*Vector3(p.x*0.332,p.y*0.332,sign_z).normalized()
            var bevel := smoothstep(0.73,1.0,t)
            var outward := log.axes*Vector3(p.x,p.y,sign_z*0.65)
            normal = normal.lerp(outward.normalized(),bevel*0.64).normalized()
            positions.append(point)
            normals.append(normal)
            xy.append(p)
            depth.append(Vector2(z,t))
            if front and p.distance_squared_to(at)<best:
                best = p.distance_squared_to(at)
                pin = [point,normal]
            if j==0:
                continue
            var a := row+i
            var b := row+(i+1)%log.steps
            if not front:
                var swap := a
                a = b
                b = swap
            if j==1:
                indices.append_array(PackedInt32Array([hub,b,a]))
            else:
                indices.append_array(PackedInt32Array([a-log.steps,b-log.steps,a,a,b-log.steps,b]))

func attach(sd: int, root: Node3D, log: Timber, resin: Color) -> void:
    var hoar := Hoar.new()
    var ice := hoar.field(sd)
    _cap(log,true,hoar.centre)
    var front_rim := positions.size()-log.steps
    _cap(log,false,hoar.centre)
    var back_rim := positions.size()-log.steps
    # Close the buried wall for volume only. Its two visible faces remain
    # the curved ends of the frost lens, with no overlapping side material.
    var closed := indices.duplicate()
    for i in log.steps:
        var j := (i+1)%log.steps
        closed.append_array(PackedInt32Array([front_rim+i,front_rim+j,back_rim+i,
                front_rim+j,back_rim+j,back_rim+i]))
    volume = Timber.volume_of(positions,closed)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = positions
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = xy
    arrays[Mesh.ARRAY_TEX_UV2] = depth
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var material := ShaderMaterial.new()
    material.shader = load("res://shaders/astra/wood_frost.gdshader")
    material.set_shader_parameter("ice",ice)
    material.set_shader_parameter("mineral",load("res://assets/astra/wood_mineral.png"))
    material.set_shader_parameter("grain",log.axes)
    material.set_shader_parameter("thickness",log.length)
    material.set_shader_parameter("origin",hoar.centre)
    material.set_shader_parameter("resin",resin)
    var lens := MeshInstance3D.new()
    lens.name = "Winter"
    lens.mesh = mesh
    lens.material_override = material
    root.add_child(lens)
