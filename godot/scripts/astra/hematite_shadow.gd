## A small object-space surface field. Triangles from every part of the find
## contribute, even on the side turned away from the viewer. Built on the CPU.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const N := 60
const SLICE := N*N
var cells := PackedInt32Array()
var offset := Vector3.ZERO
var scale := 1.0
var tex: ImageTexture3D
var front := PackedByteArray()

func _init(parts: Array, pins: bool) -> void:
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
        if i==0 and parts.size()>1: _overhang(parts[1])
    if pins: _project()
    var bytes := cells.to_byte_array()
    var layers: Array[Image] = []
    for z in N:
        var data := bytes.slice(z*SLICE*4,(z+1)*SLICE*4)
        layers.append(Image.create_from_data(N,N,false,Image.FORMAT_RGBA8,data))
    tex = ImageTexture3D.new()
    tex.create(Image.FORMAT_RGBA8,N,N,N,false,layers)

func _project() -> void:
    # Look down at the front as the card does. The last occupied voxel
    # in a column gives its approximate visible depth.
    front.resize(2*SLICE)
    for z in N:
        var tilt := roundi((N*0.5-z)*0.22)+(N>>1)
        for y in N:
            var row := z*SLICE+y*N
            var base := (tilt+y)*N
            for x in N:
                if cells[row+x]!=0: front[base+x]=z

func visible(point: Vector3) -> float:
    var p := point*scale+offset
    var x := int(p.x)
    var y := int(p.y)+roundi((N*0.5-int(p.z))*0.22)+(N>>1)
    var index := x+N*y
    var cover := float(front[index])-p.z
    var cost := smoothstep(0.8,2.1,cover)
    cost += 0.21*(smoothstep(1.0,2.4,float(front[index+1])-p.z)+smoothstep(1.0,2.4,float(front[index-1])-p.z))
    return 1.0-cost

# Project the metal alone down into the host. A soft footprint is baked
# into the rock vertices before the boulder is added to the shared field.
func _overhang(rock: Batch) -> void:
    var ceiling := PackedFloat32Array()
    ceiling.resize(SLICE)
    var shifts := PackedInt32Array([-N-1,-N+1,0,N-1,N+1])
    for z in N:
        for x in N:
            for y in range(1,N-1):
                if cells[z*SLICE+y*N+x] != 0:
                    ceiling[x+N*z] = y
                    break
    # A vertex occurs once for every incident face. Its roof samples
    # are identical, only the angle of the local face may change.
    var shade: Dictionary[Vector3,float] = {}
    for i in range(0,rock.positions.size(),3):
        var slope := 0.163*smoothstep(-0.67,0.71,rock.normals[i].y)
        if slope==0.0: continue
        for j in range(i,i+3):
            var p := rock.positions[j]
            var cover: float = shade.get(p,-1.0)
            if cover<0.0:
                cover = 0.0
                var q := p*scale+offset
                var k := int(q.x)+int(q.z)*N
                for shift in shifts:
                    var roof := ceiling[k+shift]
                    if roof<=0.0: continue
                    cover += smoothstep(-8.0,0.0,roof-q.y)*(1.0-smoothstep(3.0,17.0,roof-q.y))
                shade[p] = cover
            rock.tints[j].a *= 1.0-slope*cover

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
        if maxf(ab,maxf(bc,ca))<1.53:
            var mid := (a+b+c)*0.33333333
            cells[int(mid.x)+N*int(mid.y)+SLICE*int(mid.z)] = code
            cells[int(a.x)+N*int(a.y)+SLICE*int(a.z)] = code
            continue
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
