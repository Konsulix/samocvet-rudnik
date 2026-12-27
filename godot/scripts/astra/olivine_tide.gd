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
        if right-left>0.118:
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
    var x := lerpf(left,right,_strain.randf_range(0.46,0.54))
    var half := clampf(span*_strain.randf_range(0.46,0.59),0.104,0.48)
    var lower := _lip(Vector2(x,0),-1.0)
    var upper := _lip(Vector2(x,0),1.0)
    var a := Vector3(lower.x,lower.y,depth*_strain.randf_range(-0.12,0.14))
    var b := Vector3(upper.x,upper.y,depth*_strain.randf_range(-0.12,0.14))
    var v := a.direction_to(b)
    var u := v.cross(Vector3.BACK).normalized()
    var twist := minf(0.42,depth*0.26/half)
    var basis := Basis(u,v,u.cross(v))*Basis(Vector3.UP,_strain.randf_range(-twist,twist))
    var reach := a.distance_to(b)*0.5+minf(0.163,0.057+half*0.28)
    var size := Vector3(half,reach,minf(depth*0.84,half*_strain.randf_range(0.91,1.45)))
    var gem := Crystal.new(_strain.randi(),frame*((a+b)*0.5),frame*basis,size,plan.wear,2,false)
    var waist := _strain.randf_range(0.31,0.72)
    var bias := _strain.randf_range(-0.22,0.21)
    gem.pitch=Vector4(waist,bias,_strain.randf_range(-0.31,0.33),_strain.randf_range(-0.41,0.46))
    gem.stops=Vector4(_strain.randf_range(1.31,1.69),0,0,0)
    _draw(gem)
    gems.append(gem)
    if half*waist>_best:
        _best=half*waist
        var p := Vector3(gem.pitch.z,0,gem.pitch.w+waist)
        bridge_pin=[gem.world(p),gem.axes.z]

# Each transverse ring has the original octagonal section. Both radii
# and the centre are quadratic in the pull direction. The shader solves
# the same eight inequalities explicitly for each transmitted ray.
func _draw(gem: Crystal) -> void:
    bridges.origin=gem.centre
    bridges.frame=gem.axes
    bridges.rotation=gem.axes.get_rotation_quaternion()
    bridges.height=float(gems.size())
    var shade := Color(gem.surface,gem.age,0,0)
    var uv := Vector2(gem.fleck,0)
    var pitch := gem.pitch
    var ring := PackedVector3Array()
    var k := gem.stops.x-1.0
    var points := [Vector2(1,k),Vector2(k,1),Vector2(-k,1),Vector2(-1,k),
            Vector2(-1,-k),Vector2(-k,-1),Vector2(k,-1),Vector2(1,-k)]
    const STEPS := 32
    for j in STEPS+1:
        var y := (2.0*j)/STEPS-1.0
        var scale := lerpf(pitch.x,1.0,y*y)+pitch.y*y
        var offset := Vector2(pitch.z,pitch.w)*(1.0-y*y)
        var loop := PackedVector3Array()
        for v: Vector2 in points:
            var h := v*scale+offset
            loop.append(Vector3(h.x,y,h.y)*gem.size)
        if j==0 or j==STEPS:
            var cap := Vector3(0,y*gem.size.y,0)
            for i in loop.size():
                bridges.local_tri(cap,loop[i-1],loop[i],Vector3.UP*y,shade,uv)
        if j>0:
            for i in loop.size():
                var n: Vector2=points[i-1]+points[i]
                var out := Vector3(n.x,0,n.y)/gem.size
                bridges.local_tri(ring[i-1],ring[i],loop[i],out,shade,uv)
                bridges.local_tri(loop[i],loop[i-1],ring[i-1],out,shade,uv)
        ring=loop
