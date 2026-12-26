## Branching oxide along a healed internal crack. Grow one new deposit
## per seed. R is the depth of the precipitate, G its uneven metal content.
extends RefCounted

const Plan := preload("res://scripts/astra/olivine_plan.gd")
const RES := 512
var field := PackedByteArray()
var r: RandomNumberGenerator
var fork: float
var rough: float

func texture(plan: Plan) -> ImageTexture:
    r=plan.stream(0xef163)
    field.resize(RES*RES*2)
    fork=r.randf_range(0.68,1.17)
    rough=r.randf_range(0.057,0.154)
    var base := Vector2(r.randf_range(0.30,0.50),r.randf_range(-0.02,0.11))*RES
    var run := r.randf_range(0.74,0.97)*RES
    var lean := r.randf_range(-0.30,0.14)
    var slope := Vector2.UP.rotated(lean)*-1.0
    var width := r.randf_range(5.2,8.5)
    _arm(base,slope,run,width,3,r.randf_range(-0.58,0.48))
    if r.randf()<0.65:
        var side := 1.0 if base.x>0.42*RES else -1.0
        _arm(base,slope.rotated(side*r.randf_range(0.47,0.84)),run*0.52,width*0.68,2,side*-0.26)
    var img := Image.create_from_data(RES,RES,false,Image.FORMAT_RG8,field)
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

func _arm(start: Vector2, axis: Vector2, span: float, width: float, rank: int, turn: float) -> void:
    var count := clampi(ceili(span/(7.0+rank*3.2)),3,29)
    var next := start
    var step := span/count
    var dir := axis
    var sign_y := -1.0 if r.randf()<0.5 else 1.0
    var phase := r.randf_range(-0.047,0.077)
    for i in count:
        var f := float(i)/count
        var prev := next
        dir=dir.lerp(axis.rotated(turn*f),0.43).rotated(r.randfn(0.0,rough)).normalized()
        next+=dir*step*r.randf_range(0.82,1.18)
        if next.x< -16 or next.x>RES+16 or next.y>RES+16: return
        var thick := maxf(0.67,width*(1.0-0.77*f))
        _seam(prev,next,thick)
        if rank==0 or i==0 or f>0.95 or r.randf()<0.17: continue
        var angle := sign_y*(fork+phase+r.randfn(0,0.126))
        var child := dir.rotated(angle)
        var length := span*(1.0-0.79*f)*r.randf_range(0.24,0.53)
        var node := prev.lerp(next,r.randf())
        _arm(node,child,length,thick*r.randf_range(0.43,0.68),rank-1,-angle*r.randf_range(0.25,0.77))
        if r.randf()<0.81: sign_y=-sign_y

func _seam(a: Vector2,b: Vector2,w: float) -> void:
    var steps := maxi(1,ceili(a.distance_to(b)/maxf(0.74,w*0.49)))
    for i in steps:
        var q := a.lerp(b,float(i)/steps)
        _flake(q,w*r.randf_range(0.76,1.32),r.randf())
        if r.randf()<0.37:
            var offset := Vector2.from_angle(r.randf()*TAU)*(w*r.randf_range(1.1,2.0))
            _flake(q+offset,maxf(0.56,w*r.randf_range(0.18,0.48)),r.randf())

func _flake(p: Vector2, radius: float, luster: float) -> void:
    var first := (p-Vector2.ONE*(radius+1.0)).floor().max(Vector2.ZERO)
    var last := (p+Vector2.ONE*(radius+1.0)).ceil().min(Vector2(RES-1,RES-1))
    for j in range(int(first.y),int(last.y)+1):
        for i in range(int(first.x),int(last.x)+1):
            var q := (p-Vector2(i,j)).abs()
            var d := maxf(maxf(q.x,q.y),0.76*(q.x+q.y))
            var f := clampi(int((1.0-d/(radius+0.52))*380.0),0,255)
            var k := 2*(j*RES+i)
            if f<=field[k]: continue
            field[k]=f
            field[k+1]=roundi(f*luster)
