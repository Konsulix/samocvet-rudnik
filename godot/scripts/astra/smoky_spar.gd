## Feldspars from the quartz pocket. Amazonite grows in thick, intergrown
## twin blocks. Albite forms thin sheaves with a common, curved base.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")

var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var plan: Layout
var target: Vector3
var scale: float
var centers := PackedVector3Array()
var sizes := PackedVector3Array()
var attitudes := PackedVector4Array()

## In transmission a whole albite sheaf, or a single amazonite twin, fits
## in a small oriented box. Three such volumes share the quartz material.
func _volume(center: Vector3,frame: Basis,extent: Vector3) -> void:
    if centers.size()==3: return
    centers.append(center)
    sizes.append(extent)
    var q := frame.get_rotation_quaternion()
    attitudes.append(Vector4(q.x,q.y,q.z,q.w))

func in_glass(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("guest_type",plan.guest)
    mat.set_shader_parameter("spar_centers",centers)
    mat.set_shader_parameter("spar_sizes",sizes)
    mat.set_shader_parameter("spar_axes",attitudes)

func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _blade(p: Vector3, axes: Basis, width: float, thickness: float, length: float,
        lean: float, shade: float) -> void:
    if plan.guest==Layout.Guest.AMAZONITE:
        _volume(p+axes.y*length*0.52,axes,Vector3(width*0.96,length*0.47,thickness*0.94))
    batch.origin = p
    batch.frame = axes
    batch.rotation = axes.get_rotation_quaternion()
    batch.scale = width
    var d := thickness/width
    var h := length/width
    batch.height = h
    var cap := _range(-0.49,-0.19)
    var c := _range(0.06,0.42)
    var t := _range(0.032,0.27)
    var profile := PackedVector2Array([
            Vector2(-1+c,-1),Vector2(1-t,-1),Vector2(1,-0.87),Vector2(1,1-c),
            Vector2(1-c,1),Vector2(-1+t,1),Vector2(-1,0.81),Vector2(-1,-1+c)])
    var bottom := PackedVector3Array()
    var breaks := PackedVector3Array()
    var top := PackedVector3Array()
    var skew := _range(-0.21,0.17)
    var inset := _range(0.032,0.096)
    for v in profile:
        var z := d*v.y
        var x := v.x+skew*z
        var y := h+lean*x+cap*z
        bottom.append(Vector3(x*0.9,0.0,z*0.9))
        breaks.append(Vector3(x,y-inset,z))
        top.append(Vector3(x*(1.0-inset),h+(1.0-inset)*(lean*x+cap*z),z*(1.0-inset)))
    var color := Color(rng.randf(),shade,0.0)
    var rim := Color(color.r,color.g,0.72)
    var lid := Color(color.r,color.g,1.0)
    for k in profile.size():
        var a := top[k-1]
        var b := top[k]
        var u := breaks[k-1]
        var v := breaks[k]
        var q := bottom[k-1]
        var r := bottom[k]
        var n := Vector3(r.z-q.z,0,q.x-r.x).normalized()
        batch.local_tri(q,r,v,n,color,Vector2.ZERO)
        batch.local_tri(q,v,u,n,color,Vector2.ZERO)
        batch.local_tri(u,v,b,n+Vector3.UP,rim,Vector2.ZERO)
        batch.local_tri(u,b,a,n+Vector3.UP,rim,Vector2.ZERO)
        batch.local_tri(a,b,Vector3.UP*h,Vector3.UP,lid,Vector2.ZERO)
        batch.local_tri(q,r,Vector3.ZERO,Vector3.DOWN,color,Vector2.ZERO)

func _books() -> void:
    var sign_x := signf(plan.visitor.x)
    var angle := _range(-0.74,0.48)
    var axis := Vector3(sign_x*_range(0.14,0.45),1.0,_range(0.14,0.43)).normalized()
    var base := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,angle)
    var shear := -sign_x*_range(0.18,0.39)
    var p := plan.bed(plan.visitor)-Vector3.UP*0.071
    var height := _range(0.42,0.567)*scale
    var w := _range(0.102,0.148)*scale
    var d := _range(0.075,0.109)*scale
    _blade(p,base,w,d,height,shear,0.86)
    target = p+base*Vector3(0,height*0.72,d*0.72)
    # Interpenetrating Carlsbad twin, then thin parallel offsets from it.
    _blade(p-base.x*w*0.89+base.z*d*0.33,base.rotated(base.y,PI+0.12),
            w*0.68,d*0.91,height*_range(0.78,1.03),shear,0.62)
    for k in rng.randi_range(2,5):
        var dx := _range(-0.85,1.35)
        var q := p+base.x*(w*dx)+base.z*d*_range(0.62,1.41)
        _blade(q,base,w*_range(0.46,0.91),d*_range(0.42,0.76),height*_range(0.46,0.81),
                shear,_range(0.43,0.92))
    for k in rng.randi_range(5,9):
        var a := k*2.39+_range(-0.26,0.26)
        var off := Vector2(cos(a),sin(a))*_range(0.121,0.246)*scale
        var q := plan.bed(plan.visitor+off)-Vector3.UP*0.066
        var aim := Vector3(off.x*3.1,1,off.y*3.1).normalized()
        var frame := Basis(Quaternion(Vector3.UP,aim))*Basis(Vector3.UP,angle+_range(-0.91,0.41))
        var size := _range(0.35,0.68)
        _blade(q,frame,w*size,d*size,height*size,_range(-0.43,0.35),_range(0.346,0.71))

func _sheaf() -> void:
    var count := rng.randi_range(3,6)
    var reach := scale*_range(0.339,0.434)
    var turn := _range(-0.58,0.71)
    for j in count:
        var a := j*2.42+turn
        var off := Vector2(cos(a),sin(a))*scale
        if j==0: off = Vector2.ZERO
        var start := plan.bed(plan.visitor+0.126*off)-Vector3.UP*0.079
        var axis := Vector3(off.x*0.63,1.0,off.y*0.54+0.21).normalized()
        var base := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,a)
        var r := reach*(1.0 if j==0 else _range(0.53,0.86))
        var n := rng.randi_range(8,15)
        var spread := _range(0.81,1.63)
        var skew := _range(0.13,0.42)
        _volume(start+base.y*r*0.49,base,r*Vector3(0.22+0.19*spread,0.412,0.207))
        for k in n:
            var u := float(k)/(n-1)-0.5
            var theta := spread*u+_range(-0.073,0.073)
            var frame := base*Basis(Vector3.BACK,theta)*Basis(Vector3.UP,1.01+0.46*u+_range(-0.24,0.24))
            frame *= Basis(Vector3.RIGHT,_range(-0.19,0.18))
            var length := r*(1.0-0.23*absf(u))*_range(0.78,1.15)
            var width := r*_range(0.151,0.241)
            var p := start-base.x*u*0.097+base.z*_range(-0.029,0.029)
            _blade(p,frame,width,width*_range(0.16,0.33),length,skew,_range(0.34,1.0))
            if j==0 and absf(u)<0.14: target = p+frame.y*length*0.74
            if rng.randf()<0.58:
                _blade(p+frame.z*width*0.31,frame,width*0.72,width*0.11,length*0.81,skew,0.49)

func _pin() -> Array:
    var view := Vector3(0,0.17,1).normalized()
    var pos := batch.positions
    var best := -INF
    var result := []
    for i in range(0,pos.size(),3):
        var normal := batch.normals[i]
        if normal.dot(view)<0.01: continue
        var center := (pos[i]+pos[i+1]+pos[i+2])/3.0
        var diff := center-target
        var grade := 0.26*diff.dot(view)-(diff-view*diff.dot(view)).length()
        if grade>best:
            best = grade
            result = [center,normal]
    return result

func add_to(root: Node3D,layout: Layout,seed_v: int) -> Array:
    plan = layout
    rng.seed = seed_v ^ 0x7d13fab3
    scale = _range(0.81,1.09)
    var blue := plan.guest==Layout.Guest.AMAZONITE
    if blue: _books()
    else: _sheaf()
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/smoky_spar.gdshader")
    mat.set_shader_parameter("feldspar",load(Matrix.MARBLE))
    mat.set_shader_parameter("fields",load("res://assets/astra/smoky_fields.png"))
    mat.set_shader_parameter("blue",blue)
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("slope",plan.slope)
    var label: String = Layout.GUESTS[plan.guest]
    batch.finish(root,label,mat,label.to_snake_case())
    return _pin()
