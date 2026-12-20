## Branching fans with raised calices. All colonies share one mesh.
extends RefCounted

const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const SIDES := 8
var batch := Batch.new()
var rng := RandomNumberGenerator.new()
var anchor := []
var base: Vector3
var scale: float
var scarlet: Color

func _stem(p: Vector3, dir: Vector3, length: float, width: float, depth: int) -> void:
    var frame := Basis(Quaternion(Vector3.UP,dir))
    var end := p+dir*length
    var prev := PackedVector3Array()
    var rings := [Vector2(-0.11,0.84),Vector2(0.35,1.0),Vector2(1.0,0.76)]
    if depth==0:
        rings.append_array([Vector2(1.12,0.86),Vector2(1.16,0.49),Vector2(0.94,0.09)])
    var shade := rng.randf_range(0.72,1.0)
    for k in rings.size():
        var ring := PackedVector3Array()
        var center := p+dir*length*float(rings[k].x)
        var tint := scarlet.lerp(Color(1.0,0.51,0.32),0.11*(3-depth)+0.04*k)
        if depth==0 and k>=3: tint=Color(1.0,0.78,0.54) if k<5 else scarlet*0.52
        tint *= shade*clampf((center.y-base.y)/scale,0.28,1.0)
        for i in SIDES:
            var u := Vector2.from_angle(TAU*i/SIDES)
            var rr: float = width*rings[k].y*rng.randf_range(0.89,1.1)
            ring.append(center+(frame.x*u.x+frame.z*u.y)*rr)
        if k>0:
            for i in SIDES:
                var out := ring[i]-center if k<4 else dir*width
                batch.triangle(prev[i-1],prev[i],ring[i],out,tint)
                batch.triangle(prev[i-1],ring[i],ring[i-1],out,tint)
        prev=ring
    if depth==0:
        if anchor.is_empty(): anchor=[prev[0],dir]
        return
    for side: float in [-1.0,1.0]:
        var split := Vector3(side*rng.randf_range(0.31,0.76),0.35,rng.randf_range(-0.47,0.47))
        var child := (dir+split).normalized()
        _stem(end-dir*width*0.27,child,length*rng.randf_range(0.61,0.87),width*0.73,depth-1)

func grow(root: Node3D, sd: int, radius: float, tint: Color, count: int) -> Array:
    rng.seed=sd ^ 0x134e02
    scarlet=tint
    for k in count:
        var site := Ground.take(root,radius if k==0 else radius*0.68,radius*0.21)
        if site.is_empty(): break
        base=site[0]
        scale=site[2]
        var start := base-Vector3.UP*scale*0.19
        var first := batch.positions.size()
        for i in 3:
            var dir := Vector3((i-1)*0.43,1,rng.randf_range(-0.36,0.36)).normalized()
            _stem(start,dir,scale*(0.78 if i==1 else 0.59),scale*0.126,3)
        # Keep the whole fan inside the reserved vertical cylinder.
        var far := scale
        for j in range(first,batch.positions.size()):
            var d := batch.positions[j]-base
            far=maxf(far,Vector2(d.x,d.z).length())
        var fit := Vector3(scale/far,1,scale/far)
        for j in range(first,batch.positions.size()):
            batch.positions[j]=base+(batch.positions[j]-base)*fit
            batch.normals[j]=(batch.normals[j]/fit).normalized()
        if k==0: anchor[0]=base+(anchor[0]-base)*fit
    if not anchor.is_empty():
        var mat := StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo=true
        mat.vertex_color_is_srgb=true
        mat.roughness=0.56
        batch.finish(root,"Coral",mat,"coral")
        if root.has_meta("life_geometry"):
            var geometry: Array = root.get_meta("life_geometry")
            geometry.append(batch.positions)
    return anchor
