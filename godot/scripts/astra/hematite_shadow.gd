## A small object-space surface field. Triangles from every part of the find
## contribute, even on the side turned away from the viewer. Built on the CPU.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const N := 72
const SLICE := N*N
var cells := PackedInt32Array()
var offset := Vector3.ZERO
var scale := 1.0
var tex: ImageTexture3D

func _init(parts: Array) -> void:
    var bounds := AABB()
    for part: Batch in parts:
        if part.positions.is_empty(): continue
        if not bounds.has_volume(): bounds = AABB(part.positions[0],Vector3.ZERO)
        for p in part.positions:
            bounds = bounds.expand(p)
    scale = (N-6.0)/maxf(0.01,bounds.get_longest_axis_size())
    offset = Vector3.ONE*(0.5*N)-bounds.get_center()*scale
    cells.resize(N*N*N)
    for i in parts.size():
        _stamp(parts[i],i)
    var bytes := cells.to_byte_array()
    var layers: Array[Image] = []
    for z in N:
        var data := bytes.slice(z*SLICE*4,(z+1)*SLICE*4)
        layers.append(Image.create_from_data(N,N,false,Image.FORMAT_RGBA8,data))
    tex = ImageTexture3D.new()
    tex.create(Image.FORMAT_RGBA8,N,N,N,false,layers)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("field",tex)
    mat.set_shader_parameter("voxel",Vector4(offset.x,offset.y,offset.z,scale)/float(N))

func _stamp(batch: Batch, part: int) -> void:
    var pos := batch.positions
    var nn := batch.normals
    for i in range(0,pos.size(),3):
        var a := pos[i]*scale+offset
        var b := pos[i+1]*scale+offset
        var c := pos[i+2]*scale+offset
        var n := nn[i]
        # RGB gives the outward normal. A shorter vector denotes the host.
        var amount := 124.0 if part == 0 else 28.0
        var code := -16777216 | int(128+n.x*amount) | (int(128+n.y*amount)<<8) | (int(128+n.z*amount)<<16)
        # Fill along the shortest edge. A long razor bevel takes about as
        # many samples as its length, independent of the enclosing box.
        var ab := a.distance_squared_to(b)
        var bc := b.distance_squared_to(c)
        var ca := c.distance_squared_to(a)
        if ab < bc and ab < ca:
            var swap := c
            c = a
            a = swap
        elif ca < bc:
            var swap := a
            a = b
            b = swap
        var count := maxi(1,ceili(1.24*maxf(a.distance_to(b),a.distance_to(c))))
        var step := 1.0/count
        var breadth := b.distance_to(c)*1.24
        for line in count+1:
            var t := line*step
            var p := a.lerp(b,t)
            var cuts := ceili(breadth*t)
            var delta := (c-b)*(t/maxi(1,cuts))
            for j in cuts+1:
                cells[int(p.x)+N*int(p.y)+SLICE*int(p.z)] = code
                p += delta
