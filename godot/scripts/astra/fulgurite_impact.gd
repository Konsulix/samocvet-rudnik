## Freeze small, flattened splashes of partially vitrified sandstone
## at the base of each vent. The long axes follow the ejecta.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Bed := preload("res://scripts/astra/fulgurite_bed.gd")

var rng := RandomNumberGenerator.new()
var bed: Bed
var body: Shell

func _init(seed_v: int, strike: Stroke, wall: Shell, stone: Bed) -> void:
    rng.seed = seed_v ^ 0x7d534b3a
    bed = stone
    body = wall
    for i in 2:
        var pts := strike.bolts[i].knots
        var p := pts[-2].lerp(pts[-1],0.61)
        rim(Vector2(p.x,p.z),p.w)

func rim(center: Vector2, width: float) -> void:
    var angle := rng.randf()*TAU
    var count := rng.randi_range(10,17)
    for j in count:
        var a := angle+TAU*(j+rng.randf()*0.83)/count
        var dir := Vector2.from_angle(a)
        var r := width*rng.randf_range(0.23,0.563)
        var origin := center+width*rng.randf_range(0.86,1.21)*dir
        var v := Vector3(dir.x,0,dir.y).rotated(Vector3.UP,rng.randf_range(-0.74,0.74))
        puddle(origin,v,r,rng.randf_range(1.09,1.88))
        if rng.randf()<0.76:
            var h := bed.support(origin)
            if h!=-INF:
                var loc := Vector3(origin.x,h,origin.y)
                body.spall(loc,v,r*0.93,r*rng.randf_range(0.64,1.44))
        var spur := rng.randi_range(0,3)
        for k in spur:
            var target := origin+dir*r*(k+1.42)+dir.orthogonal()*rng.randf_range(-r,r)
            var size := r*rng.randf_range(0.18,0.52)/(1.0+0.24*k)
            puddle(target,v,size,rng.randf_range(0.91,1.48))

func puddle(p: Vector2, axis: Vector3, r: float, length_v: float) -> void:
    if r<0.008: return
    var h := bed.support(p)
    if h==-INF: return
    var hub := Vector3(p.x,h-r*0.16,p.y)
    var end := hub+axis*length_v*r
    if r>0.023:
        bed.scorch(Vector4(hub.x,0,hub.z,r),Vector4(end.x,0,end.z,r*0.39))
    var start := body.verts.size()
    var cols := 15 if r>0.052 else 10
    var rows := 8 if r>0.052 else 6
    var base := rng.randf_range(0.46,0.97)
    var phase := rng.randf()*TAU
    var across := axis.cross(Vector3.UP)
    var flat := rng.randf_range(0.49,0.85)
    var flare := rng.randf_range(0.16,0.52)
    var bend := rng.randf_range(-0.31,0.31)
    for k in rows:
        var t := float(k)/(rows-1)
        var f := cos(t*PI)
        var radius := r*maxf(0.009,sin(t*PI))*(1.0+flare*f)
        var center := hub-r*length_v*f*axis+across*r*bend*f*f
        for j in cols:
            var th := TAU*float(j)/(cols-1)
            var spoke := Vector3.UP*flat*cos(th)+across*sin(th)
            var shape := 1.0+0.23*cos(3.0*th+phase+t)+0.127*sin(7.0*th-phase+2.0*t)
            var q := center+spoke*(shape*radius)
            var coat := clampf(base+0.32*absf(f)-0.25*cos(th)+0.28*sin(th*2.0+phase),0.0,1.0)
            var ao := clampf(0.47+0.32*cos(th),0.18,0.84)
            body.vertex(q,Color(coat,ao,0,0.42),center,radius*shape,axis,radius*0.062)
            body.section[-1] = Vector2(0,-2.0)
    body.grid(start,cols,rows,false,true)
