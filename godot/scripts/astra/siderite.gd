## Siderite, iron carbonate. The builder owns all mutable state, including
## its random streams. Can be run concurrently off the scene-tree thread.
extends RefCounted

const TITLE := "Siderite"
const Batch := preload("res://scripts/astra/batch.gd")
const Habit := preload("res://scripts/astra/siderite_habit.gd")
const Host := preload("res://scripts/astra/siderite_host.gd")
const STEPS := preload("res://assets/astra/siderite_steps.png")
const SILT := preload("res://assets/astra/siderite_silt.png")

var rng := RandomNumberGenerator.new()
var cutter := RandomNumberGenerator.new()
var specimen := Node3D.new()
var bodies := Batch.new()
var crystals: Array[Habit] = []
var genes := {}
var sites := {}
var iron: float
var rough: float
var phase: float
var oxide: float
var richness: float
var hand: float
var rock: Host
var large: int

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

static func _tilt(pitch: float, yaw: float, roll: float) -> Basis:
    return (Basis(Vector3.BACK,deg_to_rad(roll))*Basis(Vector3.UP,deg_to_rad(yaw))
            *Basis(Vector3.RIGHT,deg_to_rad(-pitch)))

func _grow(at: Vector3, axes: Basis, size: Vector3, bend: float, shade: float,
        detail: int) -> Habit:
    var body := Habit.new(cutter,at,axes,size,bend,iron+shade,rough+cutter.randf_range(-.12,.14),detail)
    crystals.append(body)
    body.emit(bodies,cutter,minf(255.,crystals.size())/255.)
    return body

func _saddles() -> void:
    var rise := _f(.75,.93)
    var width := rise*_f(.76,1.02)
    var first := _tilt(_f(6,23),hand*_f(12,37),hand*_f(4,23))
    _grow(Vector3(-.121*hand,rise*.71,-.046),first,
            Vector3(width,rise,_f(.17,.31)),rise*_f(.216,.398),.0,9)
    var h := rise*_f(.54,.77)
    var second := _tilt(_f(19,47),-hand*_f(12,40),-hand*_f(33,57))
    _grow(Vector3(.414*hand,h*.54,.124),second,
            Vector3(h*_f(.69,.94),h,h*_f(.245,.51)),-h*_f(.115,.281),-.092,7)
    var third := _tilt(_f(26,52),hand*_f(7,31),hand*_f(38,69))
    _grow(Vector3(-.421*hand,.241,.262),third,Vector3(.34,.43,.132),.07,.116,6)
    _grow(Vector3(.32*hand,.29,-.235),_tilt(9,-41*hand,-19*hand),
            Vector3(.384,.527,.174),-.104,.146,5)

# Small intergrowths inherit a parent orientation and then diverge by
# a few degrees. The bases start inside the old cleavage.
func _offsets(parent: Habit, side: float) -> void:
    var how_many := rng.randi_range(2,5)
    var run := _f(-.44,.15)
    var scale_v := _f(.23,.375)
    var lean := _f(-22.,29.)
    for j in how_many:
        var q := Vector3(_f(.764,.94),run-.122*j,_f(.33,.86))
        if side<.0: q=Vector3(q.y,q.x,q.z)
        var child := parent.axes*_tilt(_f(-12.,9.),lean+_f(-7.,6.),_f(-11.,12.))
        var length_v := parent.size.y*scale_v*_f(.84,1.18)
        var size := Vector3(length_v*_f(.69,1.07),length_v,length_v*_f(.18,.38))
        _grow(parent.point(q),child,size,-.22*length_v,.06-.047*j,3)
        scale_v *= .845

# Patchy late growth on the exposed ledges. Shallow chips, small
# satellites and granular seams each have a different size range.
func _apron() -> void:
    var wells := rng.randi_range(6,10)
    var phi := _f(-PI,PI)
    for i in wells:
        var direction := Vector2.from_angle(phi+(i+_f(-.29,.29))*TAU/wells)
        var anchor := direction*Vector2(rock.radii.x,rock.radii.z)*_f(.46,.79)
        var h := _f(.084,.216)
        var roll := _f(-31.,32.)-direction.x*26.
        var hue := _f(-.09,.22)
        var size := rng.randi_range(9,24)
        var large_count := rng.randi_range(1,4)
        for j in size:
            var xz := anchor+Vector2.from_angle(_f(-PI,PI))*_f(.0,h*1.52)
            var hit := rock.sample_at(xz.x,xz.y)
            if hit.is_empty() or hit.normal.y<.34: continue
            var r := h*_f(.44,1.1) if j<large_count else h*_f(.074,.41)
            var dim := Vector3(r*_f(.68,1.12),r,r*_f(.21,.56))
            var foot: Vector3 = hit.position+hit.normal*_f(.061,.32)*r
            var frame := _tilt(_f(-6,63),_f(-70.,70.),roll+_f(-24.,23.))
            var grade := 3 if r>.128 else (2 if r>.074 else 1)
            _grow(foot,frame,dim,_f(-.23,.33)*r,hue+_f(-.065,.11),grade)

func _make(seed_v: int) -> Node3D:
    rng.seed = seed_v ^ 0x7f31ab57
    cutter.seed = seed_v ^ 0x16916d45
    specimen.name = TITLE
    phase = _f(0,1)
    hand = -1.0 if rng.randf()<.5 else 1.0
    iron = _f(.043,.905)
    rough = _f(.16,.86)
    oxide = _f(.0,.68)
    richness = _f(.98,1.32)
    _saddles()
    rock = Host.new(seed_v,Vector3(_f(.94,1.11),_f(.37,.55),_f(.63,.78)),
            Vector2(_f(-.12,.11),_f(-.22,-.07)))
    large = crystals.size()
    _offsets(crystals[0],hand)
    _offsets(crystals[1],-hand)
    _apron()
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/siderite.gdshader")
    mat.set_shader_parameter("steps",STEPS)
    mat.set_shader_parameter("silt",SILT)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("richness",richness)
    mat.set_shader_parameter("red",oxide)
    var frames := PackedVector4Array()
    frames.resize(32)
    var amount := mini(8,large)
    for i in amount: crystals[i].pack_frame(frames,i)
    mat.set_shader_parameter("frames",frames)
    mat.set_shader_parameter("count",amount)
    rock.finish(specimen,bodies,mat)
    bodies.finish(specimen,"Saddles",mat,"crystal")
    specimen.set_meta("astra_genes",genes)
    specimen.set_meta("grown",sites)
    specimen.set_meta("glow",Color("305473"))
    return specimen
