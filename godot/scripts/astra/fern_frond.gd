## A registered specimen in the plane of the split. Density is a CPU
## approximation used for cutting, not the detail shown to the player.
extends RefCounted

const Record := preload("res://scripts/astra/fern_record.gd")
const N := Record.GRID

var scan: Record
var frame: Transform2D
var inverse: Transform2D
var samples := PackedVector2Array()
var name: String

func _init(tag: String, mid: Vector2, axis: Vector2, length: float, across: float) -> void:
    name = tag
    scan = load("res://assets/astra/fern/"+tag+".res") as Record
    var size := scan.field.get_size()
    var x := axis*length
    var y := axis.orthogonal()*(length*size.y/size.x*across)
    frame = Transform2D(x,y,mid-(x+y)*0.5)
    inverse = frame.affine_inverse()
    for i in range(0,N*N,2):
        var j := i+((i/N)%2)
        if scan.footprint[j]>83:
            samples.append(frame*((Vector2(j%N,j/N)+Vector2.ONE*0.5)/float(N)))

func density(p: Vector2) -> float:
    var uv := (inverse*p)*N-Vector2(0.5,0.5)
    if uv.x<0 or uv.y<0 or uv.x>=N-1 or uv.y>=N-1: return 0.0
    var x := int(uv.x)
    var y := int(uv.y)
    var i := y*N+x
    var d := scan.footprint
    var low := lerpf(d[i],d[i+1],uv.x-x)
    var high := lerpf(d[i+N],d[i+N+1],uv.x-x)
    return lerpf(low,high,uv.y-y)/255.0

func bind(mat: ShaderMaterial, slot: String) -> void:
    mat.set_shader_parameter(slot,scan.field)
    mat.set_shader_parameter(slot+"_u",Vector3(inverse.x.x,inverse.y.x,inverse.origin.x))
    mat.set_shader_parameter(slot+"_v",Vector3(inverse.x.y,inverse.y.y,inverse.origin.y))
