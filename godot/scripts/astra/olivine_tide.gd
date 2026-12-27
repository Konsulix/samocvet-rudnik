## In the torn pallasite the brittle glass gives way last. Divide the
## sheet through its power cells, preserving both lips of every grain.
extends "res://scripts/astra/olivine_iron.gd"

const Crystal := preload("res://scripts/astra/olivine_crystal.gd")

var gems: Array[Crystal]=[]
var bridges := Batch.new()
var bridge_pin := []
var _face := 1.0
var _lift: Vector2
var _angle: float
var _strain: RandomNumberGenerator
var _best := 0.0

func glass_volume() -> float:
    return super.glass_volume()+bridges.volume()

func _mosaic() -> void:
    atlas_span=4.8
    _strain=plan.stream(0x71de2)
    _lift=Vector2(_strain.randf_range(-0.19,0.22),_strain.randf_range(0.39,0.73))
    _angle=_strain.randf_range(-0.23,0.24)
    for i in seeds.size():
        var cell := _territory(i)
        if cell.size()<3: continue
        var left := INF
        var right := -INF
        for sign_y: float in [-1.0,1.0]:
            _face=sign_y
            var piece := _clip(cell,Vector2(0,-sign_y),0.0)
            if piece.size()<3: continue
            _melt(piece,2*i+(1 if sign_y<0.0 else 0))
            for p in piece:
                if absf(p.y)>0.00001: continue
                left=minf(left,p.x)
                right=maxf(right,p.x)
        if right-left>0.082:
            _pull(left,right)

func _on_border(a: Vector2,b: Vector2) -> bool:
    if absf(a.y)<0.00004 and absf(b.y)<0.00004: return true
    return super._on_border(a,b)

func _lip(p: Vector2,s: float) -> Vector2:
    var point := super._warp(p)
    var ridge := field.get_noise_2d(3.1*p.x,82.0)
    var grit := field.get_noise_2d(11.9*p.x,33.0)
    point.y+=(ridge*0.17+grit*0.061)*(1.0-smoothstep(0.0,0.58,absf(p.y)))
    return point.rotated(_angle*s)+s*_lift

func _warp(p: Vector2) -> Vector2:
    return _lip(p,_face)

func _pull(left: float,right: float) -> void:
    var span := right-left
    var x := lerpf(left,right,_strain.randf_range(0.43,0.57))
    var half := clampf(span*_strain.randf_range(0.24,0.41),0.036,0.34)
    var lower := _lip(Vector2(x,0),-1.0)
    var upper := _lip(Vector2(x,0),1.0)
    var a := Vector3(lower.x,lower.y,depth*_strain.randf_range(-0.53,0.52))
    var b := Vector3(upper.x,upper.y,depth*_strain.randf_range(-0.41,0.59))
    var v := a.direction_to(b)
    var u := v.cross(Vector3.BACK).normalized()
    var basis := Basis(u,v,u.cross(v))*Basis(Vector3.UP,_strain.randf_range(-0.69,0.68))
    var reach := a.distance_to(b)*0.5+half*0.48+0.037
    var size := Vector3(half,reach,minf(depth*1.41,half*_strain.randf_range(0.71,1.41)))
    var gem := Crystal.new(_strain.randi(),frame*((a+b)*0.5),frame*basis,size,
            plan.wear,_strain.randi_range(0,2))
    gem.emit(bridges,gems.size())
    gems.append(gem)
    if half>_best:
        _best=half
        bridge_pin=gem.pin()
