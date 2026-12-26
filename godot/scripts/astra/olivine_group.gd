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
        Plan.Form.BOMB: _bomb()
        _: _rift()
    if plan.form!=Plan.Form.BOMB: _seeds()

func _habit(tilt: float, lean: float, azimuth: float) -> Basis:
    return Basis(Vector3.BACK,-hand*tilt)*Basis(Vector3.RIGHT,lean)*Basis(Vector3.UP,hand*azimuth)

func _rise(x: float, z: float, size: Vector3, angles: Vector3, shape: int,
        exposed: float, wear := 1.0) -> void:
    var at := bed.root_at(hand*x,z)
    if at.y< -1.65*bed.size.y:
        at=bed.root_at(at.x*0.69,at.z*0.69)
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
    var root := r.randf_range(0.38,0.58)*(-1 if r.randf()<0.54 else 1)
    var side := r.randf_range(0.12,0.38)
    for i in r.randi_range(0,4):
        var x := root+r.randf_range(-0.18,0.17)
        var a := Vector3(signf(x)*r.randf_range(0.23,1.27),r.randf_range(0.12,1.31),r.randf_range(-0.78,1.11))
        var s := r.randf_range(0.14,0.26)*pow(0.79,i)
        _rise(x,side+r.randf_range(-0.11,0.14),Vector3(s,s*r.randf_range(1.14,1.70),s*0.80),
                a,r.randi_range(0,2),0.28,1.22)

func _sheaf() -> void:
    var slant := r.randf_range(-0.31,0.19)*hand
    bed=Lava.new(plan,Vector3(1.33,r.randf_range(0.42,0.60),0.73),
            Basis(Vector3.BACK,slant)*Basis(Vector3.RIGHT,r.randf_range(0.10,0.27)))
    var bend := r.randf_range(-0.22,0.38)
    var habit := plan.stream(0x197ea)
    var open := habit.randf_range(0.48,1.28)
    var major := Vector3(r.randf_range(0.35,0.51),r.randf_range(0.92,1.16),r.randf_range(0.31,0.39))
    _rise(0.04,-0.11,major,Vector3(0.17+bend,0.018,r.randf_range(-0.48,0.42)),1,0.60)
    _rise(-0.41,0.02,major*r.randf_range(0.57,0.92),Vector3(-0.71*open+bend,0.14,r.randf_range(0.18,0.73)),0,0.55)
    _rise(0.49,0.10,major*r.randf_range(0.32,0.74),Vector3(0.88*open+bend,0.22,-0.24),1,0.48)
    _rise(-0.08,0.23,major*habit.randf_range(0.28,0.54),Vector3(-0.29+bend,habit.randf_range(0.40,1.24),-0.27),2,0.27)
    for i in r.randi_range(3,6):
        var x := r.randf_range(-0.91,0.91)
        var s := r.randf_range(0.11,0.21)
        var a := Vector3(x*1.21+bend,r.randf_range(0.26,1.39),r.randf_range(-0.72,0.72))
        _rise(x,r.randf_range(0.23,0.42),Vector3(s,s*1.4,s*0.83),a,0,0.27,1.16)

func covered(p: Vector3, clearance: float) -> bool:
    for gem in gems:
        var local := gem.axes.transposed()*(p-gem.centre)
        var q := local/(gem.size+Vector3.ONE*clearance)
        if q.length_squared()<3.0 and gem.solid.inside(q): return true
    return false

# Pockets cool along the break, with widely separated large seeds and
# tight runs of progressively smaller grains in the intervening gaps.
func _seeds() -> void:
    var small := plan.stream(0xad14f)
    var original := gems.size()
    var groups := small.randi_range(1,5)
    var limit := mini(original+small.randi_range(11,31),Crystal.MAX_GEMS)
    for j in groups:
        var delta := small.randf_range(-0.89,0.89)
        var base := Vector2(delta,small.randf_range(0.24,0.71) if j<3 else small.randf_range(-0.55,0.6))
        var track := Vector2.from_angle(small.randf_range(-1.16,0.89))
        var count := small.randi_range(4,12)
        var s := small.randf_range(0.055,0.116)
        for i in count:
            if gems.size()>=limit: return
            var span := small.randfn(0.0,0.23)
            var across := small.randfn(0.0,0.104)
            var q := base+track*span+track.orthogonal()*across
            if q.length()>1.02: continue
            var p := bed.root_at(q.x*bed.size.x,q.y*bed.size.z)
            if p.y< -0.91*bed.size.y: continue
            var b := s*small.randf_range(0.46,1.0)*(1.0-0.41*absf(span))
            if covered(bed.axes*p,b*0.31): continue
            var basis := _habit(small.randf_range(-1.48,1.48),small.randf_range(0.14,1.78),small.randf()*TAU)
            var size := Vector3(b,b*small.randf_range(0.79,1.82),b*small.randf_range(0.54,1.05))
            var pos := bed.axes*(p+Vector3.UP*b*small.randf_range(-0.32,0.20))
            gems.append(Crystal.new(small.randi(),pos,basis,size,
                    small.randf_range(0.41,0.87),small.randi_range(0,2)))
            bed.shade(p,b)

# A torn volcanic nodule. A succession of diminishing throws packs
# unequal, interlocking kernels into the cavity around the first crystal.
func _bomb() -> void:
    var roll := r.randf_range(-0.73,0.77)
    var angle := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,r.randf_range(0.72,1.29))
    bed=Lava.new(plan,Vector3(r.randf_range(1.14,1.46),r.randf_range(0.49,0.71),
            r.randf_range(0.91,1.16)),angle)
    var spots := PackedVector3Array()
    var u := r.randf_range(-0.27,0.18)
    var w := r.randf_range(-0.11,0.16)
    var root := bed.root_at(u,w)
    var s := r.randf_range(0.34,0.48)
    var dir := _habit(r.randf_range(-1.27,1.41),r.randf_range(-0.26,0.16),r.randf_range(-0.57,0.46))
    var size := Vector3(s,s*r.randf_range(1.23,1.53),s*r.randf_range(0.74,0.99))
    gems.append(Crystal.new(r.randi(),bed.axes*(root+Vector3.UP*s*0.58),dir,size,plan.wear,r.randi_range(0,2)))
    spots.append(Vector3(u,w,s*0.94))
    var fill := r.randf_range(0.73,0.84)
    var count := r.randi_range(41,48)
    for k in 540:
        if gems.size()>=count: break
        var a := r.randf()*TAU
        var b := r.randf_range(0.105,0.265)*maxf(0.29,1.0-0.0026*k)
        var distance := sqrt(r.randf())*(fill-0.44*b)
        var p := Vector2(cos(a)*bed.size.x,sin(a)*bed.size.z)*distance
        var fit := true
        for spot in spots:
            var sep := Vector2(spot.x,spot.y).distance_squared_to(p)
            if sep<0.81*(spot.z+b)*(spot.z+b):
                fit=false
                break
        if not fit: continue
        var base := bed.root_at(p.x,p.y)
        if base.y< -1.42*bed.size.y: continue
        var pos := bed.axes*(base+Vector3.UP*b*r.randf_range(0.07,0.46))
        var frame := _habit(r.randf()*TAU,r.randf_range(-0.26,0.85),r.randf_range(-1.23,1.27))
        var dim := Vector3(b,b*r.randf_range(0.94,1.53),b*r.randf_range(0.71,1.26))
        spots.append(Vector3(p.x,p.y,b))
        gems.append(Crystal.new(r.randi(),pos,frame,dim,
                lerpf(plan.wear,r.randf_range(0.37,0.88),0.64),r.randi_range(0,2)))
        bed.shade(base,b)
