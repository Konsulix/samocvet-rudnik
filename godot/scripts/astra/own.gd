## Aster Opal. The coloured body, bismuth scaffold and optical fields share a seed,
## but no resources are mutated across specimens.
extends RefCounted

const TITLE := "Aster Opal"
const Batch := preload("res://scripts/astra/batch.gd")
const Glints := preload("res://scripts/astra/scintillation.gd")
const Crystal := preload("res://scripts/astra/hopper.gd")

enum System { LONE, RINGS, BINARY, HALO, NAUTILUS }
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
var form := Basis.IDENTITY
var normal_form := Basis.IDENTITY
var taper := 0.0
var pigment := 0.5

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
    var system_roll := rng.randf()
    var a := system_roll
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
    # Reserve part of the unadorned cradle group for a large open spiral.
    if habit == Habit.CRADLE and way == System.LONE and system_roll < 0.72:
        way = System.NAUTILUS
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
    if way == System.NAUTILUS:
        radius *= 0.82
        offset = 0.5 * radius
    heart = Vector3(mirror * offset,radius + _f(-0.19,-0.072),0.075)
    _profile(seed_v)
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
        Core.SUNFIRE: _badge("sunfire","Sunfire",heart+radius*_shell(patch),_normal(patch))
        Core.ORCHID: _badge("orchid","Orchid",heart+radius*_shell(patch),_normal(patch))
        Core.ICE: _badge("ice","Glacier",heart+radius*_shell(patch),_normal(patch))
    if light == Light.SWIRL:
        _badge("swirl","Spiral",heart + _shell(Vector3.BACK)*radius)
    if light == Light.STAR:
        _badge("star","Pole star",heart + _shell(Vector3.BACK)*radius)
    match way:
        System.RINGS:
            _orbit()
        System.NAUTILUS:
            _nautilus()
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
    mat.set_shader_parameter("nucleus",Vector4(heart.x,heart.y,heart.z,0.48 if way == System.LONE else 0.0))
    gems.finish(root,"Opal",mat)
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",pins)
    var glow: Color = GLOWS[core]
    if core == Core.LAGOON:
        glow = Color("168056").lerp(Color("214acb"),pigment)
    rock.finish(root,heart,radius,glow.srgb_to_linear())
    stars.finish(root)
    root.set_meta("glow",glow)
    return root

# Orbits and satellites keep a spherical centre. Free growth gives a
# continuous range from a low cabochon to a tilted, tapered crystal drop.
func _profile(sd: int) -> void:
    var cut := RandomNumberGenerator.new()
    cut.seed = sd ^ 0x1348afbd
    pigment = cut.randf()
    if way != System.LONE:
        return
    var style := cut.randf_range(-1,1)
    var h := 1.04 + 0.35*style
    var w := 1.0 - 0.21*style
    var depth := cut.randf_range(0.82,1.04)
    var turn := mirror * cut.randf_range(0.04,0.42)
    if habit == Habit.TOWER:
        turn = -turn * 0.45
    taper = 0.44 * smoothstep(-0.19,0.97,style) + cut.randf_range(-0.135,0.086)
    form = Basis(Vector3.BACK,turn) * Basis.from_scale(Vector3(w,h,depth))
    normal_form = form.inverse().transposed()
    var support := Vector3(form.x.y,form.y.y,form.z.y).length()
    heart.y += radius * (support-1.0)
    heart.x += radius * form.y.x * 0.47

func _shell(p: Vector3) -> Vector3:
    var width := 1.0-taper*p.y
    return form * Vector3(p.x*width,p.y,p.z*width)

func _normal(p: Vector3) -> Vector3:
    # Differentiate the profile before applying the inverse transpose.
    var ny := p.y + taper*(1.0-2.0*p.y*p.y)
    return (normal_form * Vector3(p.x,ny,p.z)).normalized()

func _pearl(center: Vector3, r: float, hue: int, shine: int, steps: int) -> void:
    var color := Color(hue / 4.0,shine / 4.0,rng.randf(),pigment)
    var previous := PackedVector3Array()
    var prev_normals := PackedVector3Array()
    var rings := steps >> 1
    for j in rings + 1:
        var theta := PI * (float(j) / rings - 0.5)
        var row := PackedVector3Array()
        var normals := PackedVector3Array()
        for i in steps:
            var a := TAU * i / steps
            var point := Vector3(cos(a)*cos(theta),sin(theta),sin(a)*cos(theta))
            row.push_back(center + _shell(point)*r)
            normals.push_back(_normal(point))
        if j > 0:
            for i in steps:
                if j > 1:
                    gems.vertex(previous[i-1],prev_normals[i-1],color)
                    gems.vertex(previous[i],prev_normals[i],color)
                    gems.vertex(row[i-1],normals[i-1],color)
                if j < rings:
                    gems.vertex(row[i-1],normals[i-1],color)
                    gems.vertex(previous[i],prev_normals[i],color)
                    gems.vertex(row[i],normals[i],color)
        previous = row
        prev_normals = normals
    if r > 0.24:
        var n := Vector3(-0.384,0.567,0.729).normalized()
        stars.glint(center+_shell(n)*r,_normal(n),r*0.24,0.22)

# A logarithmic spiral of satellite pearls. The chord lengths shrink at the
# same rate as the radii, giving each pair a narrow gap for the gold filament.
func _nautilus() -> void:
    var tilt := _f(-0.33,0.33)
    var x := Vector3(mirror*cos(tilt),0,sin(tilt))
    var y := Vector3.UP.rotated(x,_f(-0.13,0.16))
    var front := x.cross(y)*mirror
    var ratio := _f(0.805,0.822)
    var turn := _f(0.638,0.657)
    var angle := _f(1.59,1.67)
    var p := heart - x * (1.64*radius) + y * (0.418*radius)
    var r := radius * 0.58
    var hues := [Core.LAGOON,Core.ICE,Core.ORCHID,Core.SUNFIRE]
    var start := (hues.find(core) + (1 if mirror > 0 else 3)) % 4
    var previous := heart
    var edge := PackedVector3Array()
    for i in 15:
        var hue: int = hues[(start + (i >> 1)) % 4]
        var tangent := x * cos(angle) + y * sin(angle)
        var out := y * cos(angle+0.5*turn) - x * sin(angle+0.5*turn)
        var anchor := p + out * r * 1.06
        edge.append(anchor)
        _pearl(p,r,hue,Light.MILKY,clampi(2*roundi(7.0+r*37.0),14,54))
        rock.gold_link(previous,p,front,minf(0.023,0.12*r))
        rock.gold_link(p,anchor,front,minf(0.013,0.14*r))
        if i%2 == 0:
            rock.nugget(anchor,minf(0.045,r*0.25))
        if i == 2:
            _badge("nautilus","Nautilus",p + front*r,front)
        if i == 1 or i == 4:
            stars.glint(anchor,front,0.146,0.74)
        previous = p
        p += tangent * (r*(1.0+ratio)*1.07)
        angle -= turn
        r *= ratio
    # Trace the outside with a curved gold spine, tapered at the centre.
    for i in edge.size()-1:
        var last := edge[i]
        for j in range(1,9):
            var next := edge[i].cubic_interpolate(edge[i+1],edge[maxi(0,i-1)],
                    edge[mini(edge.size()-1,i+2)],j/8.0)
            rock.gold_link(last,next,front,0.018*pow(0.923,i))
            last = next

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
