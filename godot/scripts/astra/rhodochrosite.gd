## A seeded manganese carbonate pocket. Built entirely on the calling thread.
extends RefCounted

const TITLE := "Rhodochrosite"
const Bed = preload("res://scripts/astra/rhodo_bed.gd")
const Crystals = preload("res://scripts/astra/rhodo_crystals.gd")

var rng := RandomNumberGenerator.new()
var bed := Bed.new()
var crystals := Crystals.new()
var root := Node3D.new()
var genes := {}
var grown := {}
var grade := 0.0
var hand := 1.0

static func build(seed_v: int) -> Node3D:
    return new().grow(seed_v)

func grow(seed_v: int) -> Node3D:
    rng.seed = seed_v ^ 0x726f646f
    root.name = TITLE
    hand = -1.0 if rng.randf()<0.5 else 1.0
    grade = rng.randf()
    crystals.start(rng.randi(),grade)
    bed.create(rng.randi(),rng.randf_range(1.0,1.14),rng.randf_range(0.65,0.87),
            rng.randf_range(0.48,0.68),hand*rng.randf_range(-0.15,0.16))
    cabinet()
    bed.chart.stamp(crystals.glass,3)
    var atlas := bed.chart.texture()
    bed.finish(root,atlas)
    crystals.finish(root,bed,atlas)
    crystals.glass.set_mass(root,bed.ore,0.85,3.7)
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",grown)
    root.set_meta("glow",Color("874260").lerp(Color("652d50"),grade))
    return root

func pin(id: String, label: String, i: int) -> void:
    genes[id] = label
    grown[id] = [[crystals.anchors[i],crystals.normals[i]]]

func planted(x: float, z: float, size: float, rotation: Vector3, aspect: Vector3, sink: float) -> int:
    var h := crystals.rhomb(rng.randf_range(0.122,0.16),aspect)
    var frame := Basis.from_euler(rotation)
    h.intersect()
    var extent: float = h.support(frame.transposed()*Vector3.DOWN)
    var y := maxf(-0.14,bed.bed_at(x,z))+(extent-sink)*size
    return crystals.add(h,Vector3(x,y,z),frame,size)

func cabinet() -> void:
    var x := -hand*rng.randf_range(0.13,0.24)
    var angle := Vector3(rng.randf_range(-0.47,0.26),hand*rng.randf_range(-0.77,-0.23),
            hand*rng.randf_range(-0.85,-0.31))
    var hero := planted(x,-0.069,rng.randf_range(0.485,0.567),angle,
            Vector3(1.0,rng.randf_range(0.94,1.11),rng.randf_range(0.78,1.04)),0.54)
    pin("rhodo_rhomb","Grand rhomb",hero)
    planted(hand*0.49,0.12,rng.randf_range(0.218,0.328),Vector3(-0.48,hand*0.65,hand*0.37),
            Vector3(1.0,1.0,0.93),0.56)
    for i in rng.randi_range(2,5):
        planted(rng.randf_range(-0.62,0.62),rng.randf_range(0.32,0.49),rng.randf_range(0.077,0.18),
                Vector3(rng.randf_range(-0.26,0.4),rng.randf(),rng.randf()),Vector3.ONE,0.71)
