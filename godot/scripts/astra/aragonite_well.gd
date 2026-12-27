## A short double-terminated penetration twin. Both re-entrant caps
## contain the same receding sequence, seen from opposite ends.
extends RefCounted

const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Batch := preload("res://scripts/astra/batch.gd")
var core := Batch.new()
var rng := RandomNumberGenerator.new()
var axis: Vector3
var window: Vector3
var hue: Vector3

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int,growth: Prism,hand: float) -> void:
    rng.seed=sd ^ 0x30a8ca
    axis=Vector3(hand*_r(0.17,0.44),_r(0.29,0.63),1.0).normalized()
    var spin := _r(0.0,TAU)
    var frame := Prism.basis(axis,spin)
    var h := _r(1.34,1.66)
    var rear := _r(1.18,1.43)
    # Share a single set of occluders, keep the optical material on
    # just the two broad terminations.
    var outside := growth.glass
    growth.glass=core
    growth.grow(-axis*0.044,axis,h,1.0,spin,Prism.TWIN,0.0,1.0)
    var reverse_spin := Prism.basis(-axis,0).x.signed_angle_to(frame.x,-axis)
    growth.grow(axis*0.044,-axis,rear,1.0,reverse_spin,Prism.TWIN,0.0,0.99)
    growth.glass=outside
    window=axis*(h-0.18)+frame.x*0.23
    # Asymmetric sheaves of penetration twins and stepped little plates
    # merge into the waist. Leave the leading end free of crossing tips.
    var first := _r(0.0,TAU)
    var count := rng.randi_range(7,12)
    var long := _r(1.06,1.61)
    var best := -1.0
    var clusters := []
    for i in count:
        var a := first+TAU*(i+_r(-0.22,0.22))/count
        var side := frame.x*cos(a)+frame.z*sin(a)
        var lean := _r(-0.94,1.36)
        var direction := (axis*lean+side).normalized()
        var seat := side*_r(0.32,0.65)+axis*_r(-0.56,0.32)
        var extent := long*_r(0.66,1.11)*(0.87+0.21*cos(a-first))
        var width := minf(extent*0.39,_r(0.14,0.39))
        var turn := _r(0.0,TAU)
        growth.grow(seat,direction,extent,width,turn,Prism.TWIN)
        clusters.append([seat,direction,extent,width,turn])
        var score := extent*(1.0+0.64*direction.z)
        if score>best:
            best=score
            hue=seat+direction*extent*0.84
    for row in clusters:
        var d: Vector3 = row[1]
        var f := Prism.basis(d,row[4])
        for j in rng.randi_range(7,18):
            var a := _r(0.0,TAU)
            var across := f.x*cos(a)+f.z*sin(a)
            var start: Vector3 = row[0]+across*row[3]*_r(0.43,0.76)
            var length_v: float = row[2]*_r(0.39,1.04)
            var width: float = row[3]*_r(0.13,0.48)
            var dir := (d+across*_r(0.11,0.68)).normalized()
            growth.grow(start,dir,length_v,width,row[4]+_r(-0.12,0.17),Prism.SPAR,0.49)
    for i in rng.randi_range(32,56):
        var a := _r(0.0,TAU)
        var side := frame.x*cos(a)+frame.z*sin(a)
        var d := axis if rng.randf()<0.57 else -axis
        var start := side*_r(0.61,0.79)+d*_r(0.0,0.37)
        var dir := (d+side*_r(0.09,0.44)).normalized()
        var r := _r(0.046,0.19)
        growth.grow(start,dir,_r(0.48,1.24),r,spin,Prism.SPAR,0.62)

func finish(stone: Node3D,mat: ShaderMaterial,growth: Prism) -> void:
    var well := ShaderMaterial.new()
    well.shader=load("res://shaders/astra/aragonite_well.gdshader")
    for key in ["striae","cloud","phase","dye","pearl","core_tint"]:
        well.set_shader_parameter(key,mat.get_shader_parameter(key))
    growth.bind(well)
    core.finish(stone,"TwinDepth",well,"crystal")
