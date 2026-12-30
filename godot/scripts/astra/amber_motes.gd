## Each particle is a sphere, a bark splinter or a sun spangle in solid
## coordinates. Deposit them on two successive resin fronts. An angular
## index gives the shader four candidate intersections per refracted ray.
extends RefCounted

const SIDE := 320
const RADII := [0.735, 0.486]

var _r := RandomNumberGenerator.new()
var _scale: Vector3
var _table := Image.create_empty(SIDE, SIDE*2, false, Image.FORMAT_RGBAH)
var _has_disc := false
var _large: Array = [PackedVector4Array(), PackedVector4Array()]
var _front: Vector4

func populate(plan: Dictionary, shell: RefCounted, m: ShaderMaterial, clear_resin: bool) -> void:
    _r.seed = plan.colour_seed ^ 0x7462E2
    _scale = shell.radius
    _front = shell.outer_layer()
    m.set_shader_parameter("tide", _front)
    var strength := _r.randf_range(0.36,1.46)
    if clear_resin:
        strength *= 1.65
    var phase := _r.randf_range(0, TAU)
    var sweep := _r.randf_range(1.54, 4.12)
    var lean := _r.randf_range(-0.2,0.2)
    if plan.twin:
        var tilt := _r.randf_range(-0.31,0.39)
        for i in 224:
            var y := _r.randf_range(-0.84,0.76)
            var z := tilt + _r.randfn(0.0,0.042+0.16*absf(y)) + y*y*0.22
            var f := sqrt(maxf(0.012,1.0-y*y-z*z))
            var size := 0.0015+0.022*pow(_r.randf(),5.3)
            _index(Vector3(f*signf(_front.x),y,z).normalized(),0,size,0)
    for layer in 2:
        # Loose material at the edge, with much less in the central light.
        for i in int(334 * strength):
            var z := _r.randf_range(-0.98, 0.91)
            var a := _r.randf_range(0, TAU)
            var r := sqrt(1.0-z*z)
            var size := 0.0014 + 0.0085*pow(_r.randf(), 4.7)
            _index(Vector3(cos(a)*r, sin(a)*r, z), layer, size, -1 if _r.randf()<0.34 else 0)
        # Trains, broken up along the curved path of a flow.
        for group in _r.randi_range(10,21):
            var center := phase + _r.randf() * sweep
            var front := 1.0 if _r.randf()<0.63 else -1.0
            var scatter := _r.randf_range(0.013,0.106)
            var base := (0.885 if layer == 0 else 0.93) + lean*sin(center*1.93)
            var bark := _r.randf() < 0.37
            for i in int(strength*_r.randf_range(23,69)):
                var a := center + _r.randfn(0,0.145)
                var f := clampf(base+_r.randfn(0,scatter)+0.13*sin(3.0*a), 0.2, 0.999)
                var z := sqrt(1.0-f*f)*front
                var size := 0.0017+0.0098*pow(_r.randf(),3.6)
                _index(Vector3(cos(a)*f,sin(a)*f,z), layer, size, -1 if bark else 0)
        for i in int(strength*_r.randf_range(8,19)):
            var a := phase + _r.randf_range(0.0, sweep+1.3)
            var z := _r.randf_range(-0.81,0.8)
            var rad := sqrt(1.0-z*z)
            var big := 0.012+0.028*pow(_r.randf(),2.0)
            _index(Vector3(cos(a)*rad,sin(a)*rad,z), layer, big, 0)
    if plan.scales:
        # Natural pressure discs. Their visibility never changes the price.
        for i in _r.randi_range(31,53):
            var a := phase + _r.randf_range(0, sweep)
            var z := _r.randf_range(-0.89,0.76)
            if i == 0:
                z = 0.45
            var r := sqrt(1.0-z*z)
            var layer := 0 if i%3 else 1
            _index(Vector3(cos(a)*r,sin(a)*r,z),layer,_r.randf_range(0.032,0.113),1)
    for layer in 2:
        _resolve(layer)
    m.set_shader_parameter("sediment", ImageTexture.create_from_image(_table))

func _cell(v: Vector3) -> Vector2i:
    var f := v/(absf(v.x)+absf(v.y)+absf(v.z))
    var uv := Vector2(f.x,f.y)
    if f.z < 0.0:
        uv = Vector2(signf(f.x)*(1.0-absf(f.y)), signf(f.y)*(1.0-absf(f.x)))
    return Vector2i((uv*0.5+Vector2.ONE*0.5)*SIDE)

func _index(v: Vector3, layer: int, relative: float, kind: int) -> void:
    var radius: float = RADII[layer]
    var center := v*radius
    if layer == 0:
        center.x *= _front.w
        center += Vector3(_front.x,_front.y,_front.z)
    center *= _scale
    var r := relative * minf(_scale.x,1.0)
    if relative >= 0.012:
        for other: Vector4 in _large[layer]:
            if kind == 1 and other.w > 0.0:
                continue
            var q := Vector3(other.x,other.y,other.z)
            var distance := r + absf(other.w)
            if center.distance_squared_to(q) < 1.86 * distance * distance:
                if kind != 1 or _has_disc:
                    return
        _large[layer].append(Vector4(center.x,center.y,center.z,-r if kind == 1 else r))
        if kind==1 and center.z>0.0:
            _has_disc = true
        return
    var p := _cell(v)
    var width := maxi(1, ceili(0.45*SIDE*r/radius))
    var box := Rect2i(p.x-width, p.y-width, 2*width+1, 2*width+1)
    box = box.intersection(Rect2i(0,0,SIDE,SIDE))
    box.position.y += layer*SIDE
    _table.fill_rect(box,Color(center.x,center.y,center.z,-r if kind < 0 else r))

# Nearest centre in units of particle radius, measured on the curved layer.
# This keeps a broad air pocket round where its angular footprint overlaps
# other grains. Mirror coordinates at the four seams on the back of the stone.
func _resolve(layer: int) -> void:
    var scores := PackedFloat32Array()
    scores.resize(SIDE*SIDE)
    scores.fill(2.56)
    var axes: Vector3 = _scale*RADII[layer]
    var offset := Vector3.ZERO
    if layer == 0:
        axes.x *= _front.w
        offset = Vector3(_front.x,_front.y,_front.z)*_scale
    for mark: Vector4 in _large[layer]:
        var r := absf(mark.w)
        var center := Vector3(mark.x,mark.y,mark.z)-offset
        var pixel := Color(mark.x,mark.y,mark.z,0.125+r if mark.w<0.0 else r)
        var p := _cell(center/axes)
        var width := ceili(SIDE*r*0.94/minf(axes.x,axes.y))+1
        var square := 1.0/(r*r)
        for row in range(p.y-width,p.y+width+1):
            var flip := row < 0 or row >= SIDE
            var y := -row-1 if row < 0 else mini(row,2*SIDE-row-1)
            var v := (2.0*y+1.0)/SIDE-1.0
            for col in range(p.x-width,p.x+width+1):
                var x := SIDE-1-col if flip else col
                var iy := y
                var t := v
                if x < 0 or x >= SIDE:
                    x = -x-1 if x < 0 else 2*SIDE-x-1
                    iy = SIDE-1-iy
                    t = -t
                var s := (2.0*x+1.0)/SIDE-1.0
                var q := Vector3(s,t,1.0-absf(s)-absf(t))
                if q.z < 0.0:
                    q.x += signf(s)*q.z
                    q.y += signf(t)*q.z
                var score := (q.normalized()*axes).distance_squared_to(center)*square
                var index := x+iy*SIDE
                if score < scores[index]:
                    scores[index] = score
                    _table.set_pixel(x,iy+layer*SIDE,pixel)
