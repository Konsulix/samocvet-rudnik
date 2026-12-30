## The generations between the host and the primary crystals.
## Irregular groups share a growth axis. Tiny opaque or resinous
## dipyramids have fewer faces and a cheaper shader than their parents.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")

var rng := RandomNumberGenerator.new()
var young := Batch.new()
var mat := ShaderMaterial.new()
var bed: Growth.Bed
var parent: Growth

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func make(growth: Growth, root: Node3D) -> void:
    parent = growth
    bed = growth.bed
    rng.seed = growth.order_seed ^ 0x95764ac
    var clusters := rng.randi_range(17,29)
    for i in clusters:
        var gem: Habit = growth.crystals[rng.randi_range(0,growth.crystals.size()-1)]
        var place := Vector2(gem.at.x,gem.at.z)
        var v := Vector2.RIGHT.rotated(_r(-PI,PI))
        if growth.form==Growth.Form.VENT:
            place = v*Vector2(0.61,0.44)*_r(0.59,1.35)
        elif growth.form==Growth.Form.COIL or growth.form==Growth.Form.STILLFALL:
            place = Vector2(_r(-0.49,0.49),_r(-0.22,0.28))
        else:
            place += v*gem.radius*_r(0.51,1.15)
        var tilt := Vector3(v.x*_r(0.16,1.31),1,v.y*_r(0.21,1.27))
        var extent := _r(0.066,0.197)
        var width := _r(0.024,0.061)
        _gather(place,tilt,extent,width,rng.randi_range(7,19))
    if growth.form==Growth.Form.STILLFALL: _vapour()
    if growth.hopper: _lip(growth.hero)
    finish(root,growth)

func finish(root: Node3D, growth: Growth) -> void:
    mat.shader = load("res://shaders/astra/sulphur_seeds.gdshader")
    mat.set_shader_parameter("tint",growth.honey)
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    young.finish(root,"Bloom",mat,"crystal")

func _under(p: Vector3) -> bool:
    for gem in parent.crystals:
        var delta := p-gem.at
        if delta.length_squared()>2.56*gem.radius*gem.radius: continue
        var local := (delta*gem.frame).abs()/gem.radius
        var primary := Vector3(gem.main.x,gem.main.y,gem.main.z)
        if local.dot(primary)<0.89 and local.x+local.z*gem.main.w<0.92:
            return true
    return false

func _gather(p: Vector2, axis: Vector3, reach: float, size: float, n: int) -> void:
    var breadth := _r(0.53,1.0)
    var tone := rng.randf()
    for i in n:
        var f := sqrt((float(i)+0.3)/float(n))
        var offset := Vector2.RIGHT.rotated(i*2.39+_r(-0.31,0.33))*reach*f
        var xy := bed.on_sample(p+offset*Vector2(1,breadth))
        var h := bed.height(xy)
        if h< -2.0: continue
        if h-xy.dot(bed.slope)< -0.21 and parent.form!=Growth.Form.VENT: continue
        # A steep overhang can share a height-map texel with air. Keep
        # young pinpoints on a continuous patch near the vein.
        var unstable := false
        for side in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
            if absf(bed.height(xy+side*0.026)-h)>0.081:
                unstable = true
                break
        if unstable: continue
        var dir := (axis+Vector3(_r(-0.67,0.67),0,_r(-0.51,0.46))).normalized()
        var r := size*_r(0.54,1.21)*(1.12-0.64*f)
        var sample := Vector3(xy.x,h,xy.y)
        if _under(sample+dir*r): continue
        var pos := sample + dir*(0.28*r)
        var shade := 0.41+0.58*smoothstep(-0.36,0.087,h-xy.dot(bed.slope))
        _grain(pos,r,dir,shade,tone)
        bed.print_shadow(sample,r,0.91)

func _lip(gem: Habit) -> void:
    var window := gem.aperture
    var sx := signf(gem.drift.x)
    var sy := signf(gem.drift.y)
    var corner := _r(0.27,0.81)
    var hue := _r(0.39,0.92)
    for i in rng.randi_range(17,34):
        var t := clampf(corner+_r(-0.31,0.31),0.019,0.982)
        var r := _r(0.023,0.081)*(1.18-2.19*absf(t-corner))
        var x := sx*t*window.z
        var y := sy*(1.0-t)*window.w
        var v := Vector3(x,y,0.0)*_r(1.0,1.083)
        var point := gem.point(v+Vector3(window.x,window.y,1.0/gem.stops.z))
        var axis := (gem.frame.z+gem.frame.y*_r(-1,1)+gem.frame.x*_r(-0.47,0.71)).normalized()
        _grain(point,r*gem.radius,axis,0.88,hue)

func _vapour() -> void:
    for i in rng.randi_range(13,23):
        var f := _r(0.0,1.0)
        var a := f*8.46+_r(-0.49,0.49)
        var pos := parent.plume(f*0.94,a,_r(0.58,1.22))
        pos.x *= parent.flip
        pos.z += _r(-0.076,0.106)
        var dir := Vector3(_r(-0.71,0.72),1,_r(-0.41,0.77)).normalized()
        var r := _r(0.011,0.031)
        if parent.crosses_tip(pos,r*1.22+0.021): continue
        _grain(pos,r,dir,1.0,0.79,true)

func _grain(p: Vector3, r: float, axis: Vector3, light: float, tone: float, afloat := false) -> void:
    young.origin = p
    young.frame = Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,_r(-PI,PI))
    young.scale = r
    young.rotation = young.frame.get_rotation_quaternion()
    var ratio := _r(0.64,0.94)
    var belt := _r(0.07,0.29)
    var height := _r(1.09,1.81)
    var flat := _r(0.01,0.36)
    young.height = height
    var c := Color(light,tone,rng.randf(),belt)
    var uv := Vector2(-r if afloat else r,ratio)
    var edges := [Vector3.RIGHT,Vector3.BACK*ratio,Vector3.LEFT,Vector3.FORWARD*ratio]
    var seam := Vector3.UP*belt
    var top := Vector3.UP*(height*(1.0-flat)+belt)
    var foot := -Vector3.UP*(0.86*height+belt)
    for i in 4:
        var a: Vector3 = edges[i]
        var b: Vector3 = edges[i-1]
        var out := a+b
        var u := top+a*flat
        var v := top+b*flat
        young.local_tri(top,u,v,Vector3.UP,c,uv)
        young.local_tri(u,v,a+seam,out,c,uv)
        young.local_tri(a+seam,b+seam,v,out,c,uv)
        young.local_tri(a+seam,b+seam,a-seam,out,c,uv)
        young.local_tri(b+seam,b-seam,a-seam,out,c,uv)
        young.local_tri(a-seam,b-seam,foot,out,c,uv)
