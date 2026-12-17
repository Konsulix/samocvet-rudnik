extends RefCounted

const TITLE := "Amethyst"
const Batch := preload("res://scripts/astra/batch.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")
const Associates := preload("res://scripts/astra/associates.gd")
const Crescent := preload("res://scripts/astra/crescent.gd")
const Agate := preload("res://scripts/astra/agate.gd")
const Garden := preload("res://scripts/astra/garden.gd")

enum Habit { FAN, TWINS, CATHEDRAL, SCEPTRE, CRESCENT }
enum Zone { VIOLET, AMETRINE, AURORA, PHANTOM, RUTILE }

var associates: Associates
var companion := 1.0
var rng := RandomNumberGenerator.new()
var buds := RandomNumberGenerator.new()
var stone: Agate
var clear := Batch.new()
var glass := Batch.new()
var shards := Batch.new()
var genes := {}
var grown := {}
var habit := Habit.FAN
var zone := Zone.VIOLET
var grape := 0.5
var mirror := 1.0
# Capsules of the larger crystals for local contact shading.
var ends := PackedInt32Array()
var source := PackedVector3Array()
var spine := PackedVector3Array()
var radii := PackedFloat32Array()

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _badge(key: String, title: String, p: Vector3, n: Vector3) -> void:
    genes[key] = title
    grown[key] = [[p, n.normalized()]]

func _make(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = "Amethyst"
    rng.seed = seed_v ^ 0x45ca3d25
    buds.seed = seed_v ^ 0x7d1b5472
    var a := rng.randf()
    if a < 0.16:
        habit = Habit.TWINS
    elif a < 0.33:
        habit = Habit.CATHEDRAL
    elif a < 0.44:
        habit = Habit.SCEPTRE
    elif a < 0.515:
        habit = Habit.CRESCENT
    a = rng.randf()
    if a < 0.14:
        zone = Zone.AMETRINE
    elif a < 0.24:
        zone = Zone.AURORA
    elif a < 0.38:
        zone = Zone.PHANTOM
    elif a < 0.42:
        zone = Zone.RUTILE
    grape = _f(0.0, 0.95)
    mirror = 1.0 if rng.randf() > 0.5 else -1.0
    associates = Associates.new(seed_v)
    companion = associates.rng.randf()
    var garden: Garden
    if habit == Habit.CRESCENT:
        _cavity(root)
    else:
        stone = Agate.new(rng, _f(1.11, 1.34))
        _spires()
        _contacts()
        if companion < 0.19:
            _badge("pyrite", "Pyrite", associates.pyrite(stone,mirror),Vector3(0,0.65,1))
        elif companion < 0.34:
            _badge("rosettes", "Snow roses", associates.rosettes(stone,mirror),Vector3(0,0.52,1))
        stone.make(root, rng)
        garden = Garden.new(seed_v,stone,associates,source,spine,radii)
        garden.grow(root)
        if garden.id != "":
            _badge(garden.id,garden.label,garden.marker,garden.normal)
        if garden.with_moss and garden.id == "mushrooms":
            var cover := Garden.new(seed_v ^ 0x593a,stone,associates,source,spine,radii)
            cover.grow(root,garden.reserved)
            if cover.id=="moss":
                _badge(cover.id,cover.label,cover.marker,cover.normal)
        _druse(garden)
    associates.finish(root)
    var mask := PackedVector4Array()
    var axes := PackedVector4Array()
    for i in 12:
        if i < radii.size():
            var p := source[i]
            var d := spine[i]
            mask.push_back(Vector4(p.x,p.y,p.z,radii[i]))
            axes.push_back(Vector4(d.x,d.y,d.z,1.0/maxf(0.0001,d.length_squared())))
        else:
            mask.push_back(Vector4.ZERO)
            axes.push_back(Vector4.ZERO)
    if garden and garden.marble:
        garden.marble.set_shader_parameter("bases",mask)
        garden.marble.set_shader_parameter("axes",axes)
        garden.marble.set_shader_parameter("count",mini(12,radii.size()))
        garden.marble.set_shader_parameter("grape",grape)
        garden.marble.set_shader_parameter("zone",zone)
    var mat := _stone_material("amethyst")
    mat.set_shader_parameter("bases",mask)
    mat.set_shader_parameter("axes",axes)
    mat.set_shader_parameter("count",mini(12,radii.size()))
    mat.set_shader_parameter("geode",habit == Habit.CRESCENT)
    mat.set_shader_parameter("rock_map",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    if stone:
        mat.set_shader_parameter("incline",stone.tilt)
    shards.finish(root,"Druse",_stone_material("shards"))
    glass.finish(root,"Quartz",mat)
    root.set_meta("astra_genes", genes)
    root.set_meta("grown", grown)
    root.set_meta("glow", Color("774acb").lerp(Color("ac418a"), grape * 0.72))
    return root

func _stone_material(key: String) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/" + key + ".gdshader")
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("grape",grape)
    mat.set_shader_parameter("zone",zone)
    return mat

func _tint(kind := 0, depth := 0.93, light := 1.0) -> Color:
    return Color(rng.randf(), kind / 8.0, depth, light)

func _spire(site: Vector3, direction: Vector3, length: float, radius: float, leader := false) -> void:
    var shaft := direction.normalized()
    var buried := minf(0.31, radius * 0.67 + 0.027)
    var start := site - shaft * buried
    length += buried
    var roll := _f(0.0, TAU)
    var foot := start
    var h := length
    var mantle := habit == Habit.SCEPTRE and (leader or radius > 0.24 and length > 1.3)
    if mantle:
        Quartz.grow(clear, rng, start, shaft, length * 0.81, radius * 0.59, roll, _tint(1,0.89))
        h = minf(length * 0.68, radius * 3.65)
        foot = start + shaft * (length - h)
    var skin := _tint(2 if leader else 0, _f(0.84, 1.0))
    var tip := Quartz.grow(clear, rng, foot, shaft, h, radius, roll, skin, true, mantle)
    if mantle:
        _collar(foot,shaft,radius,roll)
    if leader and companion >= 0.34 and companion < 0.45:
        var point := associates.spirit(clear,foot,shaft,h,radius,roll)
        _badge("spirit","Spirit",point,Vector3.BACK)
    ends.push_back(clear.positions.size())
    source.push_back(start)
    spine.push_back(tip - shaft * radius * 0.82 - start)
    radii.push_back(radius)
    if leader:
        var front := Vector3.BACK.slide(shaft).normalized()
        var mark := foot + shaft * (h * 0.58) + front * radius * 0.91
        match habit:
            Habit.TWINS: _badge("twins", "Twins", tip, shaft)
            Habit.CATHEDRAL: _badge("cathedral", "Cathedral", tip, shaft)
            Habit.SCEPTRE: _badge("sceptre", "Sceptre", foot + shaft * radius * 0.7 + front * radius * 0.9, front)
        match zone:
            Zone.AMETRINE: _badge("ametrine", "Ametrine", mark - shaft * h * 0.18, front)
            Zone.AURORA: _badge("aurora", "Aurora", mark + shaft * h * 0.26, front)
            Zone.PHANTOM: _badge("phantom", "Phantom", mark, front)
            Zone.RUTILE: _badge("rutile", "Sun silk", mark, front)

func _collar(foot: Vector3, shaft: Vector3, radius: float, roll: float) -> void:
    var frame := Quartz.basis(shaft,roll)
    var start := buds.randf_range(0, TAU)
    for i in buds.randi_range(3,5):
        var a := start + 0.77 * i
        var ray := frame.x * cos(a) + frame.z * sin(a)
        var r := radius * buds.randf_range(0.18,0.34)
        var site := foot + ray * 0.43 * radius - shaft * radius * buds.randf_range(0.32,0.85)
        var axis := (shaft + ray * buds.randf_range(0.35,0.62)).normalized()
        var tint := Color(buds.randf(),0,buds.randf_range(0.41,0.77),0.84)
        Quartz.grow(clear,buds,site,axis,radius * buds.randf_range(1.34,2.0),r,roll,tint)

# A crowd of slender neighbours fans out over a shallow arc. With more
# space the central prism grows wider, and the lateral shoots stay low.
func _fan(height: float, breadth: float) -> void:
    var density := _f(0.0,1.0)
    var incline := _f(-0.49,0.65)
    var opening := _f(0.48,1.02)
    var rise := _f(0.84,1.18) * lerpf(1.13,0.75,density)
    var wide := lerpf(1.31,0.55,density)
    var width := clampf(breadth * wide,0.207,0.58)
    # A rim of frost needs a broad shoulder above, and clear of, the side tips.
    var frosted := companion >= 0.34 and companion < 0.45
    if frosted:
        incline *= 0.47
        opening = 0.79 + opening*0.39
        rise = lerpf(1.05,1.14,density)
        density = lerpf(0.66,0.93,density)
    var center := mirror * incline
    var x := -center * 0.53
    var root := stone.point(x,_f(-0.2,0.04))
    var axis := Vector3(sin(center),cos(center),_f(-0.11,0.17))
    _spire(root,axis,height * rise,maxf(0.447,width) if frosted else width,true)
    var shoots := roundi(1.35 + 7.5*density)
    var slope := 0.19 * sin(stone.phase * 4.7)
    var left := clampi(roundi(shoots*(0.5+0.38*center)),1,maxi(1,shoots-1))
    for j in shoots:
        var sign_x := -1.0 if j < left else 1.0
        var k := j+1 if j < left else j-left+1
        var steps := left if j < left else shoots-left
        var u := (k+_f(-0.21,0.13))/steps
        var bearing := center + (sign_x*opening - 0.56*center)*u
        var stem := x + (sign_x*0.62 - x)*u
        var site := stone.point(stem,-0.188 + _f(-0.235,0.22) + 0.074*u)
        var dir := Vector3(sin(bearing),cos(bearing),_f(-0.38,0.16))
        var share := lerpf(0.38,1.04,smoothstep(0.0,0.76,density))
        var h := height*rise*share*_f(0.58,1.12)*(1.0-(0.22+sign_x*slope)*u)
        var r := minf(0.29*h,width*_f(0.58,0.97))
        if frosted:
            h *= 0.81
            r = minf(r,0.214)
        _spire(site,dir,h,r)
    # A shorter, receding growth keeps the group interesting from behind.
    var back := stone.point(_f(-0.2,0.19),-0.46)
    _spire(back,Vector3(_f(-0.45,0.45),1,-_f(0.44,0.89)),height*_f(0.35,0.67),width*0.61)

func _spires() -> void:
    var height := _f(1.91, 2.58)
    var breadth := _f(0.33, 0.52)
    var main := stone.point(-mirror * _f(0.10, 0.27), _f(-0.25, 0.04))
    var axis := Vector3(-mirror * _f(0.04, 0.37), 1.0, _f(-0.13, 0.15)).normalized()
    match habit:
        Habit.TWINS:
            var turn := _f(0.53, 0.74)
            axis = Vector3(-mirror * sin(turn), cos(turn), _f(-0.17, 0.06))
            _spire(stone.point(-0.034 * mirror, -0.07), axis, height * 0.91, breadth, true)
            _spire(stone.point(0.038 * mirror, 0.015), Vector3(mirror * cos(turn), sin(turn), 0.09),
                    height * _f(0.69,0.95), breadth * _f(0.77,1.08))
            _spire(stone.point(0.04, -0.43), Vector3(0.09,1,-0.33), height * 0.53, breadth * 0.60)
        Habit.CATHEDRAL:
            height *= 1.12
            breadth = _f(0.45,0.62)
            main = stone.point(0, -0.08)
            _spire(main, axis, height, breadth, true)
            for i in 7:
                var a := TAU * (i + _f(-0.15,0.15)) / 7.0
                var away := Vector3(cos(a),0,sin(a))
                var foot := main + away * breadth * _f(0.74,1.03)
                foot = stone.point(foot.x,foot.z)
                var extent := _f(0.45,0.85) - 0.22 * maxf(0,away.z)
                _spire(foot, axis + away * _f(0.015,0.14), extent * height, breadth * _f(0.34,0.63))
        # Rutile needs a clear view of one tall prism.
        Habit.FAN when zone != Zone.RUTILE:
            _fan(height,breadth)
        _:
            _spire(main, axis, height, breadth, true)
            _spire(stone.point(mirror * 0.29, -0.12), Vector3(mirror * _f(0.27,0.82), 1, _f(-0.22,0.26)),
                    height * _f(0.56,0.91), breadth * _f(0.66,1.03))
            _spire(stone.point(-0.48 * mirror, 0.03), Vector3(-mirror * _f(0.69,1.58), 1, 0.3),
                    height * _f(0.36,0.60), _f(0.18,0.29))
            _spire(stone.point(mirror * 0.14, -0.46), Vector3(mirror * _f(-0.2,0.3), 1, -0.5),
                    height * _f(0.39,0.72), breadth * 0.65)
    var count := rng.randi_range(5,9)
    for i in count:
        var a := (i + _f(-0.31,0.31)) * TAU / count
        var root := stone.rim(a, _f(0.31,0.60))
        var d := Vector3(cos(a),_f(0.80,1.69),sin(a))
        var size := _f(0.42, 0.98) * (1.0 - 0.23 * maxf(0,sin(a)))
        _spire(root, d, size, size * _f(0.16,0.31))

func _exposure(p: Vector3, n: Vector3, ignore: int = -1) -> float:
    var shade := 0.0
    for i in radii.size():
        if ignore == i:
            continue
        var v := p - source[i]
        var s := spine[i]
        var delta := s * clampf(s.dot(v) / s.length_squared(), 0.0, 1.0) - v
        var radius := radii[i]
        var width := 0.13 + radius * 0.75
        if delta.length_squared() > (radius + width) * (radius + width):
            continue
        var dist := delta.length()
        var falloff := 1.0 - smoothstep(radius * 0.72, radius + width, dist)
        var toward := maxf(0.0, n.dot(delta) / maxf(0.001,dist))
        shade += falloff * (0.84 + 1.75 * toward)
    return 0.22 + 0.78 / (1.0 + shade)

func _contacts() -> void:
    var owner := 0
    var colors := clear.tints
    for i in clear.positions.size():
        if i >= ends[owner]:
            owner += 1
        colors[i].a *= _exposure(clear.positions[i], clear.normals[i], owner)

    # Only the largest cells transmit light. Keep the opaque carpet and
    # secondary prisms in the depth buffer, with one surface for clear quartz.
    var start := 0
    var translucent := 0
    for i in ends.size():
        var last := ends[i]
        var target := shards
        if i == 0 or (radii[i] > 0.206 and spine[i].length() > 0.91 and translucent < 5):
            target = glass
            translucent += 1
            for j in range(start,last):
                clear.coords[j].x += 2.0*i
        target.positions.append_array(clear.positions.slice(start,last))
        target.normals.append_array(clear.normals.slice(start,last))
        target.tints.append_array(clear.tints.slice(start,last))
        target.coords.append_array(clear.coords.slice(start,last))
        target.optical.append_array(clear.optical.slice(4*start,4*last))
        target.rotations.append_array(clear.rotations.slice(4*start,4*last))
        start = last

func _cavity(parent: Node3D) -> void:
    var moon := Crescent.new(rng, mirror)
    moon.make(parent,rng)
    _badge("crescent","Crescent",moon.profile(moon.first + 0.61,PI * 0.5),Vector3.BACK)
    var a := PI * 1.5 - _f(0.17,0.49)
    _spire(moon.seat(a,0.12),Vector3(mirror * _f(0.31,0.55),1,_f(0.12,0.23)),
            _f(1.36,1.67),_f(0.265,0.383),true)
    _spire(moon.seat(a + 0.52,-0.23),Vector3(mirror * 0.96,1,-0.32),_f(0.76,1.29),_f(0.175,0.247))
    _spire(moon.seat(a - 0.47,0.24),Vector3(-mirror * 0.1,1,0.61),_f(0.42,0.84),0.146)
    for i in 9:
        var angle := lerpf(moon.first+0.18,moon.last-0.18,(i+_f(0.03,0.97))/9.0)
        var toward := _f(-0.49,0.49)
        var axis := moon.inward(angle) + Vector3(mirror * 0.32,_f(-0.44,0.47),toward)
        var r := _f(0.079,0.148)
        _spire(moon.seat(angle,toward),axis,r * _f(2.4,4.0),r)
    _contacts()
    if companion < 0.34:
        var mark := moon.profile(5.36,PI * 0.59)
        if companion < 0.19:
            _badge("pyrite","Pyrite",associates.pyrite_on_rim(mark,mirror),Vector3.BACK)
        else:
            _badge("rosettes","Snow roses",associates.rose_on_rim(mark,mirror),Vector3.BACK)
    for i in 407:
        var angle := _f(moon.first+0.07,moon.last-0.08)
        var near := _f(-0.93,0.94)
        var site := moon.seat(angle,near)
        var r := _f(0.026,0.082) * (1.0 - 0.31 * absf(near))
        var d := (moon.inward(angle) + Vector3(_f(-0.32,0.32),_f(-0.31,0.31),near*1.35)).normalized()
        var tint := _tint(0,_f(0.4,0.99), _exposure(site + d * 1.53 * r,d) * _f(0.76,1))
        Quartz.grow(shards,rng,site-d*0.99*r,d,r*_f(2.49,4.37),r,_f(0,TAU),tint,false)

    # Shallow crystal pockets interrupt the seam on the far side of the rind.
    for i in 5:
        var anchor := PI + (i - 2) * 0.61 + _f(-0.2,0.2)
        for j in rng.randi_range(16, 29):
            var angle := anchor + clampf(rng.randfn(0.0,0.084),-0.18,0.18)
            var site := moon.seam(angle,_f(-0.088,0.088))
            var r := _f(0.019,0.059)
            var d := (-moon.inward(angle) + Vector3(_f(-0.61,0.61),_f(-0.61,0.61),_f(-0.46,0.56))).normalized()
            Quartz.grow(shards,rng,site-d*0.063,d,0.066+r*_f(1.47,2.4),r,_f(0,TAU),
                    _tint(0,_f(0.51,0.97),_f(0.66,0.94)),false)

func _druse(garden: Garden) -> void:
    var patches := rng.randi_range(4, 7)
    for i in patches:
        var sector := (i + rng.randf()) * TAU / patches
        var scale := _f(0.68,1.26)
        for j in rng.randi_range(17, 36):
            var a := sector + rng.randfn(0,0.32)
            var root := stone.surface(a, _f(0.51,0.91))
            if associates.crowded(root):
                continue
            var r := scale * _f(0.031,0.105)
            var axis := Vector3(cos(a) * _f(0,1.15),1,sin(a) * _f(0,1.15)).normalized()
            var length := _f(2.4,4.9) * r
            if garden.blocks(root,axis,length,r):
                continue
            Quartz.grow(shards, rng, root - axis * (r + 0.055), axis, length + 0.066, r, _f(0,TAU),
                    _tint(0, _f(0.38,1.0), _f(0.76,0.98) * _exposure(root + axis * length * 0.6, axis)), false)
    for i in 230:
        var a := _f(0,TAU)
        var r := _f(0.018,0.055)
        var root := stone.surface(a, _f(0.60,0.94))
        if associates.crowded(root):
            continue
        var axis := Vector3(0.57 * cos(a),1,0.57 * sin(a)).normalized()
        if garden.blocks(root,axis,0.09+2.0*r,r):
            continue
        Quartz.grow(shards, rng, root - axis * 0.076, axis, 0.09 + 2.0 * r, r, _f(0,TAU),
                _tint(1,0.92,_f(0.6,0.97) * _exposure(root, axis)), false)
