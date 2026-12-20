## SpecView animates each local +Y body and its private shader on a tap.
extends RefCounted

const Ground := preload("res://scripts/astra/common/rock_growth.gd")

static func grow(root: Node3D, sd: int, make_body: Callable, size: float, tint: Color) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x72359a
    var pin := []
    for i in rng.randi_range(6,8):
        var site := Ground.take(root,size*(1.0 if i<3 else 0.66),size*0.14)
        if site.is_empty(): break
        var room: float = site[2]
        var r := room*0.58
        var axis := Vector3.UP.lerp(site[1],0.07).normalized()
        var length := r*rng.randf_range(4.2,5.6)
        var body: MeshInstance3D = make_body.call(root,rng,r,length)
        body.basis = Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,rng.randf()*TAU)
        body.position = site[0]-axis*r*0.94
        body.set_meta("sprout",body.basis)
        body.set_meta("sprout_k",float(i))
        body.set_meta("gene","sprout")
        body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var mat: ShaderMaterial = body.material_override
        mat.set_shader_parameter("grow_on",1.0)
        mat.set_shader_parameter("grow_h",-1000.0)
        if i==0: pin=[site[0],site[1]]
        if root.has_meta("life_geometry"):
            var geometry: Array = root.get_meta("life_geometry")
            geometry.append(body.transform*(body.get_meta("sprout_faces") as PackedVector3Array))
        body.remove_meta("sprout_faces")
    if not pin.is_empty():
        root.set_meta("sprout",true)
        root.set_meta("sprout_col",tint)
    return pin
