## Offline relief mesh for the supplied young fern. Run under --headless
## --path godot --script <absolute path to art/astra/make_shoot.gd>.
## Reading the source PNG happens only here, never in the worker.
extends SceneTree

var photo: Image
var size: Vector2i
var grid := Vector2i.ZERO

func inside(p: Vector2i) -> bool:
    return p.x>=0 and p.y>=0 and p.x<size.x and p.y<size.y and photo.get_pixelv(p).a>0.44

func thickness(p: Vector2i) -> float:
    if not inside(p):
        return 0.0
    var best := 10.0
    for j in 12:
        var d := Vector2.from_angle(j*TAU/12.0)
        for k in range(1,ceili(best)):
            if not inside(p+Vector2i((d*k).round())):
                best = k
                break
    return sqrt(best*(19.0-best))*0.84

func _init() -> void:
    photo = Image.load_from_file(ProjectSettings.globalize_path("res://assets/specimen/fern3d/shoot.png"))
    size = photo.get_size()
    grid = Vector2i(ceili(size.x*0.5)+3,ceili(size.y*0.5)+3)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var depth := PackedFloat32Array()
    for j in grid.y:
        for i in grid.x:
            depth.append(thickness(Vector2i(i-1,j-1)*2))
    var index := 0
    for sign_z: int in [1,-1]:
        var remap := {}
        for j in grid.y-1:
            for i in grid.x-1:
                var a := j*grid.x+i
                var b := a+1
                var c := a+grid.x
                var d := c+1
                var ids := [a,b,d,d,c,a] if sign_z==1 else [a,c,d,d,b,a]
                for k in [0,3]:
                    if depth[ids[k]]+depth[ids[k+1]]+depth[ids[k+2]]==0.0:
                        continue
                    for n in 3:
                        var cell: int = ids[k+n]
                        if not remap.has(cell):
                            var x := 2.0*(cell%grid.x-1)
                            var y := 2.0*(floorf(float(cell)/grid.x)-1)
                            var t := 1.0-y/size.y
                            var z := sign_z*depth[cell]/size.y+0.091*t*t
                            var uv := (Vector2(x,y)+Vector2(0.5,0.5))/Vector2(size)
                            st.set_uv(uv.clamp(Vector2.ZERO,Vector2.ONE))
                            st.add_vertex(Vector3((x-53.0)/size.y,t,z))
                            remap[cell] = index
                            index += 1
                        st.add_index(remap[cell])
    st.generate_normals()
    st.generate_tangents()
    var mesh := st.commit()
    var data := Resource.new()
    data.set_meta("shape",mesh.surface_get_arrays(0))
    var err := ResourceSaver.save(data,"res://assets/astra/shoot_scan.res",ResourceSaver.FLAG_COMPRESS)
    print("SHOOT ",mesh.get_aabb()," ",mesh.surface_get_array_index_len(0)/3.0," triangles ",error_string(err))
    quit(err)
