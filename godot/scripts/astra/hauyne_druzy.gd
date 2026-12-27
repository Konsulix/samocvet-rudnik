## Late grains follow the exposed shoulders of the larger second growth.
## Convert each surviving face of the scaled, rolled shell into an exact
## plane in the local coordinates used by the shared druzy generator.
extends RefCounted

const Habit := preload("res://scripts/astra/hauyne_habit.gd")
const Plan := preload("res://scripts/astra/hauyne_plan.gd")
const Group := preload("res://scripts/astra/hauyne_group.gd")
const Flat := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")

var grains := Flat.new()
var stones: Array[Habit]
var ridge: Habit
var pin := []

func _init(sd: int, group: Group, pins: Dictionary) -> void:
    stones = group.stones
    ridge = group.overgrowth
    var seats: Array[Facets] = [_seat(ridge),_seat(stones[0])]
    for i in range(ridge.index+1,mini(stones.size(),ridge.index+5)):
        seats.append(_seat(stones[i]))
    var windows := {}
    for key in pins: windows[key] = pins[key][0][0]
    var style := {slope=-0.16,front=0.15,density=0.105,scale=1.48}
    var dust := Druzy.new(sd,grains,seats,windows,style,_buried,_near_ridge)
    pin = dust.pin if not dust.pin.is_empty() else ridge.pin(Vector3(0,0.12,1))

func _seat(s: Habit) -> Facets:
    var seat := Facets.new(s.center,s.frame,s.size)
    for i in s.original:
        var poly := s.growth.faces[i]
        if poly.size()<3: continue
        var n := s.growth.planes[i].normal
        var face := PackedVector3Array()
        for v in poly:
            face.append((v*(1.0-s.wear)+n*s.wear)*s.aspect)
        seat.add(face,n/s.aspect)
    return seat

func _buried(point: Vector3, _size: float) -> bool:
    for s in stones:
        if s.center.distance_squared_to(point)>2.9*s.size*s.size: continue
        if s.clearance(point)<-0.0001: return true
    return false

func _near_ridge(point: Vector3) -> bool:
    return point.distance_to(ridge.center)<ridge.size*2.35

func finish(parent: Node3D, group: Group, full_film: bool) -> void:
    if grains.positions.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne_druzy.gdshader")
    mat.set_shader_parameter("quartz_tint",Vector3(0.18,0.38,0.92))
    mat.set_shader_parameter("reflected_glass",Vector3(0.16,0.72,0.75) if group.plan.heart==Plan.Heart.ZONED else Vector3(0.072,0.23,0.86))
    mat.set_shader_parameter("irid_area",1.0 if full_film else 0.0)
    grains.finish(parent,"Druzy",mat,"druzy")
