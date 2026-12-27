## A late generation of tiny rhombs on the vein, sometimes accompanied
## by water-clear quartz. Seat each point directly on the fractured skin.
extends RefCounted

const Batch = preload("res://scripts/astra/batch.gd")
const CUBE := [
    [0,1,3,2],[4,6,7,5],[0,2,6,4],[1,5,7,3],[0,4,5,1],[2,3,7,6]
]
var grains := Batch.new()
var rng := RandomNumberGenerator.new()
var anchor := Vector3.ZERO
var reach := 0.0

func grow(number: int, bed: RefCounted, quartz: bool, side: float) -> void:
    rng.seed = number
    var best := -INF
    var target := Vector3.ZERO
    # Favour a visible shoulder, clear of the main crystal's footprint.
    for j in 122:
        var x: float = bed.width*side*rng.randf_range(0.39,0.87)
        var z: float = bed.depth*rng.randf_range(0.03,0.67)
        var info: Vector4 = bed.chart.sample(x,z)
        if info.x< -0.29: continue
        var slope: float = absf(bed.bed_at(x+0.07,z)-bed.bed_at(x-0.07,z))
        var score := info.x*0.84 + z*0.48 - 0.53*slope + minf(0.36,info.w-info.x)
        score += rng.randf()*0.19
        if score>best:
            best = score
            target = Vector3(x,info.x,z)
    if quartz:
        var axis := Vector3(side*rng.randf_range(0.21,0.51),1.0,0.21).normalized()
        var height := rng.randf_range(0.23,0.36)
        if target!=Vector3.ZERO:
            point(target,axis,height,rng.randf_range(0.044,0.075),true)
            for i in rng.randi_range(10,21):
                var p := target+Vector3(rng.randfn(0,0.106),0,rng.randfn(0,0.069))
                var info: Vector4 = bed.chart.sample(p.x,p.z)
                if info.x<target.y-0.15 or info.w<info.x+0.055: continue
                p.y = info.x
                var h := height*rng.randf_range(0.24,0.86)
                var lean := axis+Vector3(rng.randfn(0,0.39),0,rng.randfn(0,0.38))
                point(p,lean.normalized(),h,h*rng.randf_range(0.134,0.269),true)
    # Discontinuous veinlets wrap around the sides; avoid an even dusting.
    var offset := rng.randf_range(-1.0,1.0)
    var clusters := rng.randi_range(6,11)
    for i in clusters:
        var a := TAU*(float(i)+rng.randf_range(-0.25,0.25))/clusters+offset
        var rx := rng.randf_range(0.44,0.83)
        var center := Vector3(bed.width*cos(a)*rx,0.0,bed.depth*sin(a)*rx)
        var habit := quartz and rng.randf()<0.75
        var color := rng.randf_range(0.26,0.91)
        var span := rng.randf_range(0.066,0.166)
        var scale := rng.randf_range(0.6,1.19)
        var east := Vector3(rng.randf_range(-0.65,0.65),1,rng.randf_range(-0.51,0.51))
        for j in rng.randi_range(17,49):
            var p := center + Vector3(rng.randfn(0,span),0,rng.randfn(0,span*0.69))
            var info: Vector4 = bed.chart.sample(p.x,p.z)
            if info.x< -0.35 or info.w<info.x+0.008: continue
            p.y = info.x
            var dir := (east+Vector3(rng.randfn(0,0.27),0,rng.randfn(0,0.27))).normalized()
            var h := rng.randf_range(0.026,0.108)*scale
            if habit:
                point(p,dir,h,h*rng.randf_range(0.19,0.42),false)
            else:
                small_rhomb(p,dir,h*rng.randf_range(0.17,0.48),color)
    bed.chart.stamp(grains,1)

func point(p: Vector3, dir: Vector3, h: float, width: float, mark: bool) -> void:
    var frame := Basis(Quaternion(Vector3.UP,dir))*Basis(Vector3.UP,rng.randf()*TAU)
    var tint := Color(rng.randf_range(0.51,1.0),rng.randf(),0.0,1.0)
    var lean := Vector3(rng.randf_range(-0.41,0.41),0,rng.randf_range(-0.41,0.41))
    var tip := p+dir*h+frame*lean*width
    var low := PackedVector3Array()
    var high := PackedVector3Array()
    for i in 6:
        var angle := TAU*i/6.0
        var outward := Vector3(cos(angle),0,sin(angle))
        low.append(p+frame*outward*width*1.14-dir*width*1.49)
        var rise := width*(1.31+lean.dot(outward)*0.46+rng.randf_range(-0.15,0.15))
        high.append(p+frame*outward*width+dir*(h-rise))
    for i in 6:
        var side := (low[i]+low[i-1])*0.5-p+dir*width*1.49
        grains.triangle(low[i],low[i-1],high[i-1],side,tint,Vector2(h,width))
        grains.triangle(low[i],high[i],high[i-1],side,tint,Vector2(h,width))
        grains.triangle(high[i-1],high[i],tip,dir,tint,Vector2(h,width))
        if i>1: grains.triangle(low[0],low[i-1],low[i],-dir,tint,Vector2(h,width))
    if mark and h>reach:
        reach = h
        anchor = tip.lerp(high[0],0.44)

func small_rhomb(p: Vector3, dir: Vector3, r: float, color: float) -> void:
    var frame := Basis(Quaternion(Vector3.UP,dir))*Basis(Vector3.UP,rng.randf()*TAU)
    var points := PackedVector3Array()
    var center := p+dir*r*0.35
    for i in 8:
        var v := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        v += Vector3(v.z,v.x,v.y)*0.35
        v.y *= 1.16
        points.append(center+frame*v*r)
    var tint := Color(color,rng.randf(),1.0,1.0)
    for face: Array in CUBE:
        var a := points[face[0]]
        var b := points[face[1]]
        var c := points[face[2]]
        var d := points[face[3]]
        var n := (a+c)*0.5-center
        grains.triangle(a,b,c,n,tint,Vector2(2.0*r,r))
        grains.triangle(a,d,c,n,tint,Vector2(2.0*r,r))

func finish(root: Node3D, atlas: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/rhodo_gangue.gdshader")
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("mist",load("res://assets/astra/rhodo_mist.png"))
    grains.finish(root,"Pocket",mat)
