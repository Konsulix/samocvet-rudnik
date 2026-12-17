## Aster Opal. The coloured body, bismuth scaffold and optical fields share a seed,
## but no resources are mutated across specimens.
extends RefCounted

const TITLE := "Aster Opal"
const Batch := preload("res://scripts/astra/batch.gd")
const Glints := preload("res://scripts/astra/scintillation.gd")
const Crystal := preload("res://scripts/astra/hopper.gd")

enum System { LONE, RINGS, BINARY, HALO }
enum Core { LAGOON, SUNFIRE, ORCHID, ICE }
enum Habit { CRADLE, WINGS, TOWER }
enum Light { MILKY, SWIRL, STAR }

const GLOWS := [Color("198698"),Color("c14a20"),Color("913baf"),Color("5485b8")]
var rng := RandomNumberGenerator.new()
var gems := Batch.new()
var rock := Crystal.new()
var stars: Glints
var genes := {}
var pins := {}
var way := System.LONE
var core := Core.LAGOON
var habit := Habit.CRADLE
var light := Light.MILKY
var mirror := 1.0
var radius := 0.88
var heart := Vector3.ZERO
var phase := 0.0

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _badge(id: String, title: String, at: Vector3, n := Vector3.BACK) -> void:
    genes[id] = title
    pins[id] = [[at,n.normalized()]]

func _make(seed_v: int) -> Node3D:
    rng.seed = seed_v ^ 0x7d349a67
    stars = Glints.new(seed_v)
    var a := rng.randf()
    if a < 0.31:
        way = System.RINGS
    elif a < 0.48:
        way = System.BINARY
    elif a < 0.60:
        way = System.HALO
    a = rng.randf()
    if a < 0.19:
        core = Core.SUNFIRE
    elif a < 0.34:
        core = Core.ORCHID
    elif a < 0.45:
        core = Core.ICE
    a = rng.randf()
    if a < 0.23:
        habit = Habit.WINGS
    elif a < 0.42:
        habit = Habit.TOWER
    a = rng.randf()
    if a < 0.18:
        light = Light.SWIRL
    elif a < 0.29:
        light = Light.STAR
    mirror = 1.0 if rng.randf() > 0.5 else -1.0
    phase = _f(0.0,1.0)
    radius = _f(0.82,1.015)
    if way == System.BINARY:
        radius *= 0.86
    var offset := 0.26 if way == System.BINARY else (0.18 if habit == Habit.TOWER else 0.0)
    heart = Vector3(mirror * offset,radius + _f(-0.19,-0.072),0.075)
    var root := Node3D.new()
    root.name = "AsterOpal"
    rock.begin(seed_v,stars,mirror)
    rock.nest(heart,radius)
    if habit == Habit.WINGS:
        _badge("wings","Wings",rock.wings())
    elif habit == Habit.TOWER:
        _badge("tower","Citadel",rock.tower())
    _pearl(heart,radius,core,light,96)
    var patch := Vector3(0.48,0.29,0.83).normalized()
    match core:
        Core.SUNFIRE: _badge("sunfire","Sunfire",heart+radius*patch,patch)
        Core.ORCHID: _badge("orchid","Orchid",heart+radius*patch,patch)
        Core.ICE: _badge("ice","Glacier",heart+radius*patch,patch)
    if light == Light.SWIRL:
        _badge("swirl","Spiral",heart + Vector3.BACK*radius)
    if light == Light.STAR:
        _badge("star","Pole star",heart + Vector3.BACK*radius)
    match way:
        System.RINGS:
            _orbit()
        System.HALO:
            _badge("halo","Sun crown",rock.halo(heart,radius))
        System.BINARY:
            var other := _f(0.41,0.56) * radius
            var flank := mirror if habit == Habit.TOWER else -mirror
            var vector := Vector3(flank * 0.87,_f(0.49,0.83),0.24).normalized()
            var pos := heart + vector * (radius + other + 0.068)
            var hue := Core.LAGOON if core != Core.LAGOON else Core.SUNFIRE
            _pearl(pos,other,hue,Light.MILKY,52)
            _badge("binary","Binary",pos + Vector3.BACK * other)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/opal.gdshader")
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("phase",phase)
    gems.finish(root,"Opal",mat)
    rock.finish(root)
    stars.finish(root)
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",pins)
    root.set_meta("glow",GLOWS[core])
    return root

func _pearl(center: Vector3, r: float, hue: int, shine: int, steps: int) -> void:
    # Manually smooth spherical normals, shared shader and per-pearl attributes.
    var color := Color(hue / 4.0,shine / 4.0,rng.randf(),clampf(r,0.0,1.0))
    var previous := PackedVector3Array()
    var rings := steps >> 1
    for j in rings + 1:
        var theta := PI * (float(j) / rings - 0.5)
        var row := PackedVector3Array()
        for i in steps:
            var p := TAU * i / steps
            row.push_back(Vector3(cos(p)*cos(theta),sin(theta),sin(p)*cos(theta)))
        if j > 0:
            for i in steps:
                var a := previous[i-1]
                var b := previous[i]
                var c := row[i-1]
                var d := row[i]
                if j > 1:
                    gems.vertex(center + a*r,a,color)
                    gems.vertex(center + b*r,b,color)
                    gems.vertex(center + c*r,c,color)
                if j < rings:
                    gems.vertex(center + c*r,c,color)
                    gems.vertex(center + b*r,b,color)
                    gems.vertex(center + d*r,d,color)
        previous = row
    if r > 0.24:
        var n := Vector3(-0.384,0.567,0.729).normalized()
        stars.glint(center+n*r,n,r * 0.24,0.22)

func _orbit() -> void:
    var angle := mirror * _f(0.32,0.60)
    var x := Vector3(cos(angle),sin(angle),0)
    var y := Vector3(-sin(angle),cos(angle),0)
    var z := Vector3.BACK.rotated(x,_f(0.1,0.26))
    var axis := z.cross(x).normalized()
    var r := radius * _f(1.38,1.59)
    for i in 2:
        var band := r + i * 0.101
        var tube := 0.020 if i == 0 else 0.008
        var last := Vector3.ZERO
        for j in 121:
            var a := j * TAU / 120.0
            var p := heart + (x*cos(a) + z*sin(a)) * band
            if j > 0 and (i == 0 or sin(a*3.0+phase) > -0.36):
                rock.gold_link(last,p,axis,tube)
            last = p
    for i in 33:
        var a := _f(0,TAU)
        var dir := (x*cos(a) + z*sin(a))
        var pos := heart + dir * (r + _f(-0.059,0.16)) + y * _f(-0.06,0.06)
        rock.nugget(pos,_f(0.014,0.046))
    var moon := heart + x * (mirror*r)
    _pearl(moon,radius*0.155,Core.ICE,Light.MILKY,28)
    _pearl(heart - x * (mirror*r),radius*0.084,Core.SUNFIRE,Light.MILKY,20)
    _badge("orbit","Orbit",moon+Vector3.BACK*radius*0.15)
    stars.glint(moon + Vector3(-0.04,0.08,0.108),Vector3.BACK,0.131,0.8)
