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
var pigment: Color

# Separate from the branches so a palette change never moves a colony.
static func colour(sd: int, red: Color) -> Color:
    var paint := RandomNumberGenerator.new()
    paint.seed = sd ^ 0x2b5237
    var u := paint.randf()
    var c := red
    if u>=0.97: c = Color("527dcf")
    elif u>=0.93: c = Color("a262c3")
    elif u>=0.80: c = Color("f6ddab")
    elif u>=0.62: c = Color("f57a28")
    elif u>=0.44: c = Color("eb6191")
    elif u>=0.22: c = Color("fa5640")
    return Color.from_hsv(fposmod(c.h+paint.randf_range(-0.02,0.02),1.0),c.s,c.v)

# Unwrap each branch once around, including the seam. One unit is
# approximately the spacing of neighbouring polyp cups.
func _facet(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, ca: Color, cb: Color,
        cc: Color, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
    var n := (b-a).cross(c-a).normalized()
    if n.dot(outward)<0:
        batch.vertex(a,-n,ca,ua)
        batch.vertex(b,-n,cb,ub)
        batch.vertex(c,-n,cc,uc)
    else:
        batch.vertex(a,n,ca,ua)
        batch.vertex(c,n,cc,uc)
        batch.vertex(b,n,cb,ub)

func _stem(p: Vector3, dir: Vector3, length: float, width: float, depth: int) -> void:
    var frame := Basis(Quaternion(Vector3.UP,dir))
    var end := p+dir*length
    var prev := PackedVector3Array()
    var rings := [Vector2(-0.11,0.84),Vector2(0.35,1.0),Vector2(1.0,0.76)]
    if depth==0:
        rings.append_array([Vector2(1.08,0.91),Vector2(1.18,0.56),Vector2(0.94,0.035)])
    var shade := rng.randf_range(0.72,1.0)
    var bend := (frame.x*sin(shade*56.0)+frame.z*cos(shade*56.0))*width
    var previous := pigment
    var v := 0.0
    var rows := length/width*1.35
    for k in rings.size():
        var ring := PackedVector3Array()
        var center := p+dir*length*float(rings[k].x)
        if k==1: center += bend*0.36
        if k>=3: center -= bend*0.21
        var growth := clampf((center.y-base.y)/scale,0.0,1.5)
        var chalk := 0.04+0.105*growth+0.04*(3-depth)
        if depth==0 and k>=3: chalk = 0.66 if k<5 else 0.02
        var tint := pigment.lerp(Color("fff3db"),chalk)
        tint *= (0.50+0.50*smoothstep(-0.1,1.1,growth))*shade
        if k==5: tint *= 0.46
        tint.a = 1.0
        var y := rows*float(rings[k].x)+shade*17.0
        for i in SIDES:
            var u := Vector2.from_angle(TAU*i/SIDES)
            var rr: float = width*rings[k].y*rng.randf_range(0.89,1.1)
            var scallop := dir*width*(0.14 if k<3 else 0.21)*sin(i*2.35+shade*97.0+k)
            ring.append(center+(frame.x*u.x+frame.z*u.y)*rr+scallop)
        if k>0:
            for i in SIDES:
                var out := ring[i]-center if k<4 else dir*width
                var a := Vector2(i,v)
                var b := Vector2(i+1,v)
                var c := Vector2(i+1,y)
                var d := Vector2(i,y)
                _facet(prev[i-1],prev[i],ring[i],out,previous,previous,tint,a,b,c)
                _facet(prev[i-1],ring[i],ring[i-1],out,previous,tint,tint,a,c,d)
        v=y
        previous=tint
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
    pigment=colour(sd,tint)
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
        var mat := ShaderMaterial.new()
        mat.shader=load("res://shaders/astra/common/coral.gdshader")
        mat.set_shader_parameter("grain",load("res://assets/astra/inclusions.png"))
        batch.finish(root,"Coral",mat,"coral")
        if root.has_meta("life_geometry"):
            var geometry: Array = root.get_meta("life_geometry")
            geometry.append(batch.positions)
    return anchor
