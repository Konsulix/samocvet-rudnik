## Layouts in specimen space. +Z is the front of the reward card.
extends RefCounted

const Plan := preload("res://scripts/astra/olivine_plan.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Lava := preload("res://scripts/astra/olivine_lava.gd")

var plan: Plan
var gems: Array[Crystal]=[]
var bed: Lava
var r: RandomNumberGenerator
var hand: float

func _init(recipe: Plan) -> void:
    plan=recipe
    hand=plan.hand
    r=plan.stream(0xdeca73)
    match plan.form:
        Plan.Form.SHEAF: _sheaf()
        _: _rift()

func _habit(tilt: float, lean: float, azimuth: float) -> Basis:
    return Basis(Vector3.BACK,-hand*tilt)*Basis(Vector3.RIGHT,lean)*Basis(Vector3.UP,hand*azimuth)

func _rise(x: float, z: float, size: Vector3, angles: Vector3, shape: int,
        exposed: float, wear := 1.0) -> void:
    var at := Vector3(hand*x,bed.height(hand*x,z),z)
    if at.y< -1.65*bed.size.y:
        at.x*=0.69
        at.z*=0.69
        at.y=bed.height(at.x,at.z)
    var axes := _habit(angles.x,angles.y,angles.z)
    var centre := bed.axes*at+axes.y*size.y*exposed
    gems.append(Crystal.new(r.randi(),centre,axes,size,plan.wear*wear,shape))

func _rift() -> void:
    var slant := r.randf_range(-0.31,0.34)*hand
    var bed_axes := Basis(Vector3.BACK,slant)*Basis(Vector3.RIGHT,r.randf_range(0.12,0.37))
    bed=Lava.new(plan,Vector3(r.randf_range(0.86,1.19),r.randf_range(0.45,0.70),0.79),bed_axes)
    var half_height := r.randf_range(0.83,1.03)
    var width := r.randf_range(0.51,0.71)
    var angles := Vector3(r.randf_range(0.18,0.61),r.randf_range(-0.13,0.22),r.randf_range(-0.46,0.43))
    var size := Vector3(width,half_height,r.randf_range(0.36,0.56))
    _rise(-0.18,-0.05,size,angles,r.randi_range(0,2),0.49)
    for i in r.randi_range(2,5):
        var x := r.randf_range(-0.72,-0.37) if i%2==0 else r.randf_range(0.31,0.67)
        var a := Vector3(signf(x)*r.randf_range(0.42,1.39),r.randf_range(0.32,1.12),r.randf_range(-0.7,0.8))
        var s := r.randf_range(0.095,0.22)
        _rise(x,r.randf_range(0.11,0.38),Vector3(s,s*1.41,s*0.89),a,2,0.22,1.29)

func _sheaf() -> void:
    var slant := r.randf_range(-0.31,0.19)*hand
    bed=Lava.new(plan,Vector3(1.33,r.randf_range(0.42,0.60),0.73),
            Basis(Vector3.BACK,slant)*Basis(Vector3.RIGHT,r.randf_range(0.10,0.27)))
    var bend := r.randf_range(-0.17,0.27)
    var major := Vector3(r.randf_range(0.35,0.51),r.randf_range(0.92,1.16),r.randf_range(0.31,0.39))
    _rise(0.04,-0.11,major,Vector3(0.17+bend,0.018,r.randf_range(-0.48,0.42)),1,0.60)
    _rise(-0.41,0.02,major*r.randf_range(0.66,0.85),Vector3(-0.71+bend,0.14,r.randf_range(0.18,0.73)),0,0.55)
    _rise(0.49,0.10,major*r.randf_range(0.48,0.73),Vector3(0.88+bend,0.22,-0.24),1,0.48)
    _rise(-0.08,0.23,major*0.46,Vector3(-0.29+bend,0.90,-0.27),2,0.27)
    for i in r.randi_range(3,6):
        var x := r.randf_range(-0.91,0.91)
        var s := r.randf_range(0.11,0.21)
        var a := Vector3(x*1.21+bend,r.randf_range(0.26,1.39),r.randf_range(-0.72,0.72))
        _rise(x,r.randf_range(0.23,0.42),Vector3(s,s*1.4,s*0.83),a,0,0.27,1.16)
