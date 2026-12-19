## A small, filtered volume of the actual surfaces, in specimen space.
## Red is nearby gold, green the opaque host. A few filtered probes along
## the reflected ray can distinguish an open face from a deep recess.
extends RefCounted

const SIDE := 48
const AREA := SIDE*SIDE
const WIDTH := 3.92
const CENTER := Vector3(0,0.54,0)
const SCALE := SIDE/WIDTH

var pixels := PackedByteArray()
var taps := PackedInt32Array()
var weights := PackedInt32Array()
var image := ImageTexture3D.new()

func _init(gold: PackedVector3Array,rock: PackedVector3Array,minerals: PackedVector3Array) -> void:
    pixels.resize(SIDE*AREA*2)
    for z in range(-1,2):
        for y in range(-1,2):
            for x in range(-1,2):
                taps.append(2*(x+SIDE*y+AREA*z))
                weights.append([68,29,12,5][x*x+y*y+z*z])
    var shrink := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*SCALE),Vector3.ONE*((SIDE-1)*0.5)-CENTER*SCALE)
    _deposit(shrink*gold,0)
    _deposit(shrink*rock,1)
    if not minerals.is_empty(): _deposit(shrink*minerals,1)
    var slices: Array[Image] = []
    for z in SIDE:
        var bytes := pixels.slice(2*z*AREA,2*(z+1)*AREA)
        slices.append(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RG8,bytes))
    image.create(Image.FORMAT_RG8,SIDE,SIDE,SIDE,false,slices)

func _deposit(points: PackedVector3Array,channel: int) -> void:
    var marked := PackedByteArray()
    marked.resize(SIDE*AREA)
    var filled := PackedInt32Array()
    var lo := Vector3.ONE*2
    var hi := Vector3.ONE*(SIDE-3)
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        var extent := a.max(b).max(c)-a.min(b).min(c)
        var span := extent[extent.max_axis_index()]
        var steps := floori(span)
        if steps==0:
            var p := ((a+b+c)/3.0).clamp(lo,hi).round()
            var idx := int(p.x+p.y*SIDE+p.z*AREA)
            if marked[idx]==0:
                marked[idx] = 1
                filled.append(idx*2+channel)
            continue
        var u := (b-a)/steps
        var v := (c-a)/steps
        for j in steps+1:
            for k in steps+1-j:
                var p := (a+u*j+v*k).clamp(lo,hi).round()
                var idx := int(p.x+p.y*SIDE+p.z*AREA)
                if marked[idx]==0:
                    marked[idx] = 1
                    filled.append(idx*2+channel)
    for idx in filled:
        for i in taps.size():
            var j := idx+taps[i]
            pixels[j] = mini(255,pixels[j]+weights[i])

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("surrounds",image)
    mat.set_shader_parameter("volume_origin",CENTER)
    mat.set_shader_parameter("volume_scale",1.0/WIDTH)
