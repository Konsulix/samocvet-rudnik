## Two-sided relief for the host. Built once from the same triangles that
## are drawn. A view through water opal can land on the actual broken bed.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const NONE := -4.0
const SIDE := 152
const EXTENT := 1.65
const SCALE := SIDE/(EXTENT*2.0)
var data := PackedFloat32Array()
var texture: ImageTexture

func _init() -> void:
    data.resize(2*SIDE*SIDE)
    data.fill(NONE)

func add(shell: Surface, frame := Transform3D.IDENTITY) -> void:
    var pts := PackedVector3Array()
    for pos in shell.points:
        var p := frame*pos
        pts.append(Vector3((p.x+EXTENT)*SCALE-0.5,(p.y+EXTENT)*SCALE-0.5,p.z))
    for k in range(0,shell.indices.size(),3):
        var a := pts[shell.indices[k]]
        var b := pts[shell.indices[k+1]]
        var c := pts[shell.indices[k+2]]
        var first_x := maxi(0,ceili(minf(a.x,minf(b.x,c.x))))
        var last_x := mini(SIDE-1,floori(maxf(a.x,maxf(b.x,c.x))))
        if last_x<first_x: continue
        var first_y := maxi(0,ceili(minf(a.y,minf(b.y,c.y))))
        var last_y := mini(SIDE-1,floori(maxf(a.y,maxf(b.y,c.y))))
        if last_y<first_y: continue
        var ab := b-a
        var ac := c-a
        var det := ab.x*ac.y-ab.y*ac.x
        if absf(det)<0.000001: continue
        var row := (first_y*SIDE+first_x)*2
        for y in range(first_y,last_y+1):
            var idx := row
            for x in range(first_x,last_x+1):
                var u := ((x-a.x)*ac.y-(y-a.y)*ac.x)/det
                var v := ((y-a.y)*ab.x-(x-a.x)*ab.y)/det
                if u>=-0.00001 and v>=-0.00001 and u+v<=1.00001:
                    var z := a.z+u*ab.z+v*ac.z
                    data[idx]=maxf(data[idx],z)
                    data[idx+1]=maxf(data[idx+1],-z)
                idx+=2
            row+=SIDE*2

func front(p: Vector2) -> float:
    var x := floori((p.x+EXTENT)*SCALE)
    var y := floori((p.y+EXTENT)*SCALE)
    if x<0 or x>=SIDE or y<0 or y>=SIDE: return NONE
    return data[(x+y*SIDE)*2]

func clearance(p: Vector3) -> float:
    var x := floori((p.x+EXTENT)*SCALE)
    var y := floori((p.y+EXTENT)*SCALE)
    if x<0 or x>=SIDE or y<0 or y>=SIDE: return 1.0
    var k := (x+y*SIDE)*2
    return minf(1.0,maxf(p.z-data[k],-p.z-data[k+1]))

func seal() -> void:
    var image := Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGF,data.to_byte_array())
    image.convert(Image.FORMAT_RGH)
    texture=ImageTexture.create_from_image(image)

func behind(mat: ShaderMaterial, mount: Transform3D) -> void:
    mat.set_shader_parameter("bedded",true)
    mat.set_shader_parameter("relief",texture)
    mat.set_shader_parameter("to_rock",mount.basis)
    mat.set_shader_parameter("seat",mount.origin)
    mat.set_shader_parameter("rock_span",2*EXTENT)

func inside(mat: ShaderMaterial, shell: Surface) -> void:
    add(shell)
    seal()
    mat.set_shader_parameter("irregular",true)
    mat.set_shader_parameter("thickness",texture)
    mat.set_shader_parameter("rock_span",2*EXTENT)
