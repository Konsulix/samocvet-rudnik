## Secondary colonies along the seam. Large buds are clipped rhombohedra
## like the leaders. The smallest generations are just a few pixels high.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Crag := preload("res://scripts/astra/quartz_crag.gd")
const Point := preload("res://scripts/astra/quartz_point.gd")
var asset_quartz_young := load("res://shaders/astra/quartz_young.gdshader") as Shader
var asset_inclusions := load("res://assets/astra/inclusions.png") as Texture2D
var rng := RandomNumberGenerator.new()
var cut := RandomNumberGenerator.new()
var batch := Batch.new()
var bed: Crag
var mothers: Array[Point]
var reserve: Vector3
var buds := PackedVector4Array()
var big := 0
var shape := PackedFloat32Array()

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _clear(site: Vector3, r: float) -> bool:
    if not site.is_finite(): return false
    var delta := Vector2(site.x-reserve.x,site.z-reserve.y)
    if reserve.z>0 and delta.length()<reserve.z*0.78+r: return false
    for p in mothers:
        var local := p.frame.transposed()*(site+Vector3.UP*r-p.origin)
        if local.y>=-r and local.y<p.height*p.radius:
            if Vector2(local.x,local.z).length() < 0.79*p.radius+r*0.16:
                return false
    for q in buds:
        var d := site-Vector3(q.x,q.y,q.z)
        if d.length_squared()<pow(0.74*(q.w+r),2): return false
    return true

func _add(site: Vector3, dir: Vector3, r: float, length: float) -> void:
    # The shoulder on the low side of a leaning point should run into
    # the fracture too. Keep its tip in place and extend the buried end.
    var depth := (1.14+0.67*(1.0-dir.y))*r
    var height := length+depth
    var foot := site-dir*depth
    var p := Point.new(cut,foot,dir,_f(0,TAU),height,r,_f(0.12,0.95),false,1.0,1.0)
    var index := buds.size()
    for v: Vector4 in [p.widths,p.crown,p.chip]:
        shape.append(v.x)
        shape.append(v.y)
        shape.append(v.z)
        shape.append(v.w)
    buds.append(Vector4(site.x,site.y,site.z,r))
    if r>=0.058:
        p.emit(batch,index)
    else:
        batch.frame = p.frame
        batch.rotation = p.frame.get_rotation_quaternion()
        batch.origin = foot
        batch.scale = r
        batch.height = p.height
        var glaze := Color(p.phase,p.haze,0,p.wear)
        for k in p.faces.size():
            var face := p.faces[k]
            var plane := p.bounds[k]
            glaze.b = 0.49 if plane == p.chip else 0.0
            var n := Vector3(plane.x,plane.y,plane.z)
            for i in range(2,face.size()):
                batch.local_tri(face[0],face[i-1],face[i],n,glaze,Vector2(index,r))
    if bed: bed.shadow(site,r*1.98+0.015,0.89)

func _axis(q: Vector2, ambient: Vector2) -> Vector3:
    var out := q.normalized()*_f(0.12,0.83)+ambient
    out += Vector2.from_angle(_f(0,TAU))*_f(0.0,0.49)
    return Vector3(out.x,1,out.y).normalized()

func populate(seed_v: int, crag: Crag, points: Array[Point], roots: PackedVector4Array,
        slot: Vector3) -> void:
    reserve = slot
    rng.seed = seed_v ^ 0x364bdd24
    cut.seed = seed_v ^ 0x4ab67462
    bed = crag
    mothers = points
    var bearing := Vector2.from_angle(_f(0,TAU))
    var drift := bearing*_f(0.0,0.34)
    var target := rng.randi_range(16,32)
    var breadth := _f(0.79,1.08)
    var aspect := _f(0.87,1.17)
    # Pockets follow the founding group closely, even on an expansive slab.
    # An offset band is easier to distinguish from an evenly spaced collar.
    for i in target*11:
        if buds.size()>=target: break
        var base := roots[rng.randi_range(0,roots.size()-1)]
        var dir := Vector2.from_angle(_f(0,TAU))
        var q := Vector2(base.x,base.y)+dir*(base.z+_f(0.011,0.31)*breadth)
        var relative := q/Vector2(0.83,0.50)
        if relative.length()>1.07 or absf(q.dot(bearing))>0.62 and rng.randf()<0.55:
            continue
        var weight := 1.0-smoothstep(0.31,1.07,relative.length())
        var r := _f(0.055,0.10)*(0.86+0.28*weight)
        var site := crag.pin(q)
        if not _clear(site,r): continue
        var length := r*_f(1.78,5.26)*aspect
        _add(site,_axis(q,drift),r,length)
    big = buds.size()
    var colonies := rng.randi_range(6,11)
    for k in big+colonies:
        var center: Vector2
        var spread: float
        if k<big:
            var base := buds[k]
            center = Vector2(base.x,base.z)
            spread = base.w
        else:
            var angle := _f(0,TAU)
            center = Vector2.from_angle(angle)*Vector2(0.84,0.55)*_f(0.59,1.02)
            spread = _f(0.026,0.089)
        var fill := rng.randi_range(4,13)
        var radius := _f(0.027,0.054)
        for j in fill:
            var theta := _f(0,TAU)
            var q := center+Vector2.from_angle(theta)*_f(spread*0.53,spread+0.107)
            var site := crag.pin(q)
            var r := radius*_f(0.47,1.0)
            if not _clear(site,r): continue
            _add(site,_axis(q,drift),r,r*_f(1.38,4.08))

func finish(parent: Node3D, tint: float, growth: Texture2D, oxide := {}) -> void:
    if buds.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = asset_quartz_young
    mat.set_shader_parameter("irid_area",parent.get_meta("irid_area",0.0))
    Inclusions.iron(mat,oxide)
    if bed: mat.set_shader_parameter("phase",bed.phase)
    mat.set_shader_parameter("veils",asset_inclusions)
    # Read once per vertex. Keep the same planes as the leaders without
    # a large uniform array or a separate draw call for every young point.
    var table := Image.create_from_data(3,buds.size(),false,Image.FORMAT_RGBAF,shape.to_byte_array())
    mat.set_shader_parameter("geometry",ImageTexture.create_from_image(table))
    mat.set_shader_parameter("quartz_tint",tint)

    mat.set_shader_parameter("layers",asset_inclusions)
    mat.set_shader_parameter("growth",growth)
    if bed:
        mat.set_shader_parameter("profile",bed.relief_map)
        mat.set_shader_parameter("bed",Vector4(bed.extent.x,bed.extent.y,bed.dip.x,bed.dip.y))
        mat.set_shader_parameter("rock_color",bed.pigment)
    else:
        mat.set_shader_parameter("bed",Vector4(1,1,0,0))
        mat.set_shader_parameter("rock_color",Vector3(.094,.135,.164))
        mat.set_shader_parameter("free_crystal",true)
    batch.finish(parent,"Young",mat,"crystal")
