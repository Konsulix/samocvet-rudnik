## Companion minerals for the lip and lower slopes of a pocket.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")
const Agate := preload("res://scripts/astra/agate.gd")

var rng := RandomNumberGenerator.new()
var solid := Batch.new()
var seats := PackedVector4Array()
var brass := false

func crowded(at: Vector3) -> bool:
    for s in seats:
        if Vector2(s.x - at.x,s.z - at.z).length_squared() < s.w * s.w:
            return true
    return false

func _init(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x4ab12049

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, data: Color, grain: Vector3) -> void:
    var start := solid.positions.size()
    solid.triangle(a, b, c, normal, data)
    solid.triangle(c, d, a, normal, data)
    var across := (d - a).normalized() * grain.length()
    for j in range(start, solid.positions.size()):
        var rel := solid.positions[j] - a
        solid.coords[j] = Vector2(rel.dot(grain), rel.dot(across))

func cube(center: Vector3, frame: Basis, size: float, light: float = 1.0) -> void:
    # Each corner is cut back by three long facets and a triangular truncation.
    var bevel := _f(0.023,0.061) if brass else _f(0.055,0.15)
    var cut := 1.0 - bevel
    var c := Color(0, rng.randf(), 0, light)
    var rim := Color(0, c.g, 1, light)
    var half := [frame.x * size, frame.y * size * _f(0.85,1.14), frame.z * size * _f(0.86,1.13)]
    for i in 3:
        var n: Vector3 = half[i]
        var x: Vector3 = half[(i + 1) % 3]
        var y: Vector3 = half[(i + 2) % 3]
        var grain := x.normalized() / size
        for sign_n in [-1.0,1.0]:
            var face: Vector3 = n * sign_n
            var p := center + face
            _quad(p - (x+y)*cut, p + (x-y)*cut, p + (x+y)*cut, p + (y-x)*cut, face, c, grain)
            for sign_x in [-1.0,1.0]:
                var side: Vector3 = x * sign_x
                var a := p + side * cut
                var b := center + side + face * cut
                _quad(a-y*cut,a+y*cut,b+y*cut,b-y*cut,face+side,rim,grain)
                if i == 0:
                    for sign_y in [-1.0,1.0]:
                        var up: Vector3 = y * sign_y
                        solid.triangle(a + up * cut, b + up * cut, center + up + (face + side)*cut,
                                face+side+up, rim)

func _spray(stone: Agate, angle: float, radius: float, size: float) -> Vector3:
    var root := stone.surface(angle, radius) + Vector3.UP * size * 0.73
    var out := Vector3(cos(angle),0,sin(angle))
    var along := out.cross(Vector3.UP)
    var frame := Quartz.basis((Vector3.UP + out * _f(0.39,1.1) + along * _f(-0.65,0.56)),_f(0,TAU))
    cube(root, frame, size)
    seats.append(Vector4(root.x,root.y,root.z,size * 1.92))
    for j in 3:
        var facet := frame.x if j == 0 else frame.y
        var center := root + facet * size * 0.91 + frame.z * _f(-0.74,0.64) * size
        center += (frame.y if j == 0 else frame.x) * _f(-0.81,0.87) * size
        var offset_frame := frame.rotated(frame.z,0.19*cos(2.1*j+angle)).rotated(frame.x,0.14*sin(j+angle))
        cube(center,offset_frame,size * _f(0.21,0.39),_f(0.77,1.0))
    for i in 6:
        var a := i * TAU / 6.0
        var offset := (along * cos(a) + out * sin(a)) * size
        var sub := size * _f(0.39,0.77)
        var lean := frame.rotated(out, _f(-0.42,0.53))
        cube(root + offset * 1.22 + Vector3.UP * _f(-0.73,0.26) * size, lean, sub, _f(0.61,1.0))
    for i in 24:
        var r := size * _f(0.12,0.37)
        var site := stone.surface(angle + rng.randfn(0,0.31), _f(0.65,0.93))
        var local := Quartz.basis((Vector3.UP + out * _f(0.14,1.2) + along * _f(-1,1)),_f(0,TAU))
        cube(site + Vector3.UP * r * 0.40, local, r, _f(0.51,0.87))
    return root + frame.y * size

func pyrite(stone: Agate, side: float) -> Vector3:
    brass = true
    var pos := _spray(stone, PI * 0.5 + side * _f(0.32,0.64), 0.79, _f(0.16,0.203))
    _spray(stone, PI * 0.5 - side * _f(0.76,1.36), 0.82, _f(0.088,0.126))
    _spray(stone, PI * 1.5 - side * _f(0.43,0.93), 0.81, _f(0.152,0.19))
    return pos

func _blade(root: Vector3, axis: Vector3, side: Vector3, length: float, width: float, bias: float, data: Color) -> void:
    var n := side.cross(axis).normalized()
    var thick := width * _f(0.21,0.39)
    var lead := n * thick
    var line := PackedVector3Array([
        root - side * width * 0.30,
        root + axis * length * 0.57 - side * width,
        root + axis * length * (0.89 + bias) - side * width * 0.81,
        root + axis * length + side * width * bias,
        root + axis * length * (0.86 - bias) + side * width * 0.81,
        root + axis * length * 0.44 + side * width,
        root + side * width * 0.28])
    var center := root + axis * length * 0.53
    var grain := axis / length
    var start := solid.positions.size()
    for i in line.size():
        var a := line[i - 1]
        var b := line[i]
        solid.triangle(a+lead,b+lead,center+lead*1.72,n,data)
        solid.triangle(a-lead,b-lead,center-lead,-n,data)
        var rim := data
        rim.b = 1.0
        _quad(a+lead,b+lead,b-lead,a-lead,(a+b)*0.5-center,rim,grain)
    for j in range(start, solid.positions.size()):
        var rel := solid.positions[j] - root
        solid.coords[j] = Vector2(rel.dot(side) / width, rel.dot(grain))

func _rosette(site: Vector3, out: Vector3, radius: float) -> Vector3:
    var frame := Quartz.basis(out, _f(0,TAU))
    seats.append(Vector4(site.x,site.y,site.z,radius * 0.87))
    var tint := _f(0.12,0.82)
    for i in 3:
        var count := 12 - i * 3
        for j in count:
            var a := (j + _f(-0.18,0.18)) * TAU / count + 0.41 * i
            var ray := frame.x * cos(a) + frame.z * sin(a)
            var across := ray.cross(out).normalized()
            var elev := _f(-0.03,0.38) + i * 0.48
            var axis := ray * cos(elev) + out * sin(elev)
            var side := across.rotated(axis, _f(-0.57,0.59))
            var length := radius * _f(0.83,1.12) * (1.0 - 0.173 * i)
            var start := site + ray * 0.071 * length + 0.051 * i * radius * out
            var data := Color(1,clampf(tint + _f(-0.18,0.18),0,1),0,0.81 + i * 0.09)
            _blade(start,axis,side,length,length * _f(0.223,0.326),_f(-0.08,0.08),data)
    for i in 9:
        var a := i * TAU / 9.0
        var offset := frame.x * cos(a) + frame.z * sin(a)
        cube(site + out * radius * 0.48 + offset * radius * 0.12,
                frame.rotated(offset, _f(-1.1,1.1)), radius * _f(0.055,0.104))
    return site + out * radius * 0.53

func rosettes(stone: Agate, side: float) -> Vector3:
    var a := PI * 0.5 + side * _f(0.40,0.64)
    var pos := stone.surface(a,0.78) + Vector3.UP * 0.072
    var out := Vector3(0.58 * cos(a),0.60,1).normalized()
    var loc := _rosette(pos,out,_f(0.36,0.44))
    for i in 4:
        var b := a + side * (0.36 + 0.31 * i)
        if i == 0:
            b = a - side * 0.46
        if i == 3:
            b = a + 2.67
        var site := stone.surface(b,0.82) + Vector3.UP * 0.029
        _rosette(site,Vector3(cos(b),_f(0.47,1.05),sin(b)).normalized(),_f(0.15,0.26))
    return loc

func rose_on_rim(site: Vector3, mirror: float) -> Vector3:
    var loc := _rosette(site,Vector3(0.29 * mirror,0.12,1).normalized(),0.346)
    _rosette(site - Vector3(0.32 * mirror,0.17,0.04),Vector3.BACK,0.213)
    return loc

func pyrite_on_rim(site: Vector3, mirror: float) -> Vector3:
    brass = true
    var frame := Quartz.basis(Vector3(0.41 * mirror,0.7,1),_f(0,PI))
    cube(site,frame,0.163)
    for i in 20:
        var d := _f(-0.4,0.31)
        var p := site + Vector3(mirror * d * 0.88, d * 0.63 + _f(-0.12,0.12),_f(-0.04,0.077))
        cube(p,frame.rotated(Vector3.BACK,_f(-0.52,0.87)),_f(0.034,0.112))
    return site + frame.y * 0.16

func spirit(crystals: Batch, foot: Vector3, shaft: Vector3, height: float, radius: float, roll: float) -> Vector3:
    var frame := Quartz.basis(shaft, roll)
    var phase := _f(0, TAU)
    var best := -INF
    var mark := Vector3.ZERO
    for i in 162:
        var a := i * 2.39996323
        var around := frame.x * cos(a) + frame.z * sin(a)
        var r := radius * _f(0.092,0.186)
        var slope := 0.50 * sin(2.0 * a + phase) + _f(-0.88,0.66)
        var h := minf(0.51 * height + radius * slope, height - 1.53 * radius)
        var start := foot + shaft * maxf(0.59 * radius,h) + around * radius * 0.724
        var d := (around + _f(0.37,1.31) * shaft).normalized()
        var tint := Color(rng.randf(),0.375,_f(0.59,0.97),_f(0.71,0.98))
        var tip := Quartz.grow(crystals,rng,start,d,r * _f(2.85,4.27),r,_f(0,TAU),tint,false)
        var score := tip.z + r * 2.6
        if score > best:
            best = score
            mark = tip
    return mark

func finish(parent: Node3D) -> void:
    if solid.positions.is_empty():
        return
    var material := ShaderMaterial.new()
    material.shader = load("res://shaders/astra/pyrite.gdshader" if brass else "res://shaders/astra/associates.gdshader")
    material.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    solid.finish(parent, "Companions", material,"pyrite" if brass else "rosettes")
