## Curved, fibre-rich gypsum. Sweep separate flattened laminae with
## a common root, then let them split and terminate at different lengths.
extends "res://scripts/astra/selenite_satin.gd"

const SPLINTER := [[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[0,3,2,1],[4,5,6,7]]
var rng := RandomNumberGenerator.new()
var hand: float
var width: float
var angle: float
var total: float
var scale: float
var tighten: float
var phase: float
var lift: float
var depth: float
var swing: float
var draw: float
var start: Vector3
var pivot: Vector3
var color_pin: Array

func roll(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func build(sd: int, side: float,stage := 0) -> void:
    rng.seed = sd ^ 0x7F215
    hand = side
    width = roll(0.32,0.49)
    angle = roll(-1.23,-1.05)
    total = roll(4.88,6.56)
    total *= 1.0-stage*0.057
    scale = roll(1.12,1.32)
    tighten = roll(0.89,1.46)
    phase = roll(0.0,TAU)
    lift = roll(0.97,1.19)
    depth = roll(0.12,0.46)
    start = Vector3(-hand*roll(0.27,0.49),-0.09,roll(-0.12,0.02))
    swing = roll(-0.25,0.18)
    draw = roll(0.08,0.31)
    pivot = start-displacement(0.0)
    # Thick, overlapping leaves of one common sheaf.
    var count := rng.randi_range(4,6)
    for i in count:
        var z := lerpf(-0.33,0.33,i/float(count-1))
        var x := roll(-0.15,0.15)
        var span := roll(0.62,1.04) if i<count-1 else 1.0
        ribbon(Vector2(x,z),Vector2(roll(0.37,0.54),roll(0.098,0.175)),span,
                roll(-0.31,0.32),roll(-0.27,0.33),78)
    # Narrow splits along the outer edges carry the fibrous silhouette
    # right up to a ragged end. They can separate from the parent later.
    for i in rng.randi_range(8,15):
        var side_x := 1.0 if i%2 else -1.0
        var x := side_x*roll(0.30,0.50)
        var z := roll(-0.28,0.36)
        var w := roll(0.079,0.21)
        ribbon(Vector2(x,z),Vector2(w,roll(0.041,0.119)),roll(0.35,1.012),
                roll(-0.34,0.44),side_x*roll(0.22,0.87),64)
    for i in rng.randi_range(4,9):
        var x := roll(-0.32,0.30)
        var z := roll(0.36,0.45)
        ribbon(Vector2(x,z),Vector2(roll(0.076,0.28),roll(0.034,0.078)),roll(0.26,0.94),
                roll(-0.39,0.39),roll(-0.47,0.63),54)
    pin = [pivot+displacement(0.49),Vector3.BACK]
    color_pin = [pivot+displacement(0.23),Vector3.BACK]
    # A shorter curved outgrowth has a different pitch and comes from
    # either the same seam or the opposite wall of the pocket.
    var same := rng.randf()<0.57
    width *= roll(0.38,0.63)
    start = Vector3(hand*(-0.19 if same else 0.19),-0.047,roll(0.12,0.21))
    if not same: hand = -hand
    angle = roll(-1.27,-0.83)
    total = roll(2.42,4.76)
    scale *= roll(0.55,0.68) if same else roll(0.40,0.53)
    tighten = roll(0.64,1.41)
    phase = roll(0.0,TAU)
    lift = roll(0.86,1.09)
    depth = roll(0.04,0.20)
    swing = roll(-0.17,0.17)
    draw = 0.14
    pivot = start-displacement(0.0)
    for i in rng.randi_range(5,9):
        ribbon(Vector2(roll(-0.31,0.32),roll(-0.36,0.39)),Vector2(roll(0.15,0.37),roll(0.08,0.16)),
                1.0 if i==0 else roll(0.36,0.95),roll(-0.37,0.44),roll(-0.58,0.58),44)

func displacement(u: float) -> Vector3:
    var a := angle+total*u
    var radius := scale*exp(-tighten*u)*(1.0+0.039*sin(2.78*a+phase))
    return Vector3(hand*radius*(swing*sin(a)-cos(a)),lift*radius*sin(a)+draw*u,
            0.14*sin(a*1.19+phase)+depth*u*u)

func ribbon(offset: Vector2, half_size: Vector2, span: float, twist: float, split: float, steps: int) -> void:
    var slip := roll(0.0,TAU)
    var skew := roll(-0.56,0.55)*half_size.x*width
    var rough := roll(0.038,0.122)
    var tint := Color(rng.randf(),0.5,half_size.x)
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var coords := PackedVector2Array()
    var tangents := PackedVector3Array()
    var light := PackedFloat32Array()
    for j in steps+1:
        var f := j/float(steps)
        var u := f*span
        var path := pivot+displacement(u)
        var tangent := (displacement(u+0.001)-displacement(u-0.001)).normalized()
        var across := tangent.cross(Vector3.BACK).normalized()
        var roll_axis := 0.51*sin(phase+u*7.7)+0.32*sin(u*12.3-0.9*phase)
        across = across.rotated(tangent,roll_axis)
        var face := across.cross(tangent)
        var taper := width*(1.0-0.48*u+0.047*sin(12.1*u+phase))
        var peel := split*f*f*(1.07+0.34*sin(f*5.7+slip))
        var mid := path+(across*(offset.x+peel)+face*(offset.y+f*0.224*sin(slip+6.6*f)))*taper
        var x := across.rotated(tangent,twist+0.051*sin(8.7*u+slip))
        var z := x.cross(tangent)
        var size := half_size*taper*(1.0+rough*sin(16.0*u+slip))
        tangents.append(tangent)
        for k in 8:
            var corner: Vector2 = SECTION[k]
            var delta: Vector2 = SECTION[(k+1)%8]-corner
            var normal := (x*(delta.y/size.x)-z*(delta.x/size.y)).normalized()
            var cap := skew*(corner.x+0.21*corner.y)*smoothstep(0.83,1.0,f)
            var xy := corner*size
            vertices.append(mid+x*xy.x+z*xy.y+tangent*cap)
            normals.append(normal)
            light.append(clampf(0.27+normal.dot(mid-path)/taper+0.27*f+absf(peel)*0.43,0.0,1.0))
            coords.append(Vector2(0.83*corner.x*half_size.x+corner.y*half_size.y+slip,u+cap*0.15))
    for j in steps:
        for i in 8:
            var a := 8*j+i
            var b := 8*j+(i+1)%8
            var edge := 0.0 if i==0 or i==4 else 1.0
            for k in [a,b,b+8,a,b+8,a+8]:
                var row: int = j if k<8*(j+1) else j+1
                tint.g = light[8*row+i]
                add_vertex(vertices[k],normals[8*row+i],tangents[row],coords[k],tint,edge)
    for j in [0,steps]:
        var base: int = 8*j
        var normal: Vector3 = (vertices[base+1]-vertices[base]).cross(vertices[base+4]-vertices[base]).normalized()
        if j>0: normal = -normal
        tint.g = 0.81
        for i in range(2,8):
            var indices := [0,i-1,i] if j>0 else [0,i,i-1]
            for k in indices:
                add_vertex(vertices[base+k],normal,tangents[j],coords[base+k],tint,2.0)
    if half_size.x>0.145:
        split_end(vertices,coords,tangents[-1],tint,steps*8)

# Little cleavage steps at the end of a broad lamella. Their bases
# start one station inside the last cross section of the parent.
func split_end(v: PackedVector3Array,uv: PackedVector2Array,t: Vector3,
        tint: Color,top: int) -> void:
    var fracture := RandomNumberGenerator.new()
    fracture.seed = int(tint.r*16777216.0)
    var wide := v[top+1].distance_to(v[top])
    var count := clampi(ceili(wide*46.0),2,9)
    var x := (v[top+1]-v[top]).slide(t).normalized()
    var z := x.cross(t)
    var left := fracture.randf_range(0.0,0.12)
    for i in count:
        var right := (i+fracture.randf_range(0.72,1.0))/count
        if right-left<0.042: continue
        var low := fracture.randf_range(0.01,0.29)
        var high := fracture.randf_range(0.76,1.0)
        var length := (0.023+wide*0.31)*fracture.randf_range(0.13,1.0)
        var d := t+x*fracture.randf_range(-0.15,0.15)+z*fracture.randf_range(-0.30,0.31)
        var slope := fracture.randf_range(-0.57,0.70)*minf(length,wide*(right-left))
        var points := PackedVector3Array()
        var grain := PackedVector2Array()
        for j in [top-8,top]:
            for corner in [Vector2(left,low),Vector2(right,low),Vector2(right,high),Vector2(left,high)]:
                var a := v[j].lerp(v[j+1],corner.x)
                var b := v[j+5].lerp(v[j+4],corner.x)
                var point := a.lerp(b,corner.y)
                var front := uv[j+5].lerp(uv[j+4],corner.x)
                var coord := uv[j].lerp(uv[j+1],corner.x).lerp(front,corner.y)
                if j==top:
                    var step := length+(slope if corner.x>(left+right)*0.5 else 0.0)
                    point += d*step
                    coord.y += step*0.16
                points.append(point)
                grain.append(coord)
        tint.r = clampf(tint.r+fracture.randf_range(-0.16,0.16),0.0,1.0)
        tint.g = fracture.randf_range(0.58,0.93)
        for side in SPLINTER.size():
            var face: Array = SPLINTER[side]
            var n := (points[face[3]]-points[face[0]]).cross(points[face[1]]-points[face[0]]).normalized()
            var edge := 2.0 if side>=4 else 1.0
            for k in [0,1,2,0,2,3]:
                add_vertex(points[face[k]],n,t,grain[face[k]],tint,edge)
        left=right+fracture.randf_range(-0.08,0.12)/count
