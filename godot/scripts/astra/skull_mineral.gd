## A site belongs to a vertex of the scan, including the displacement of
## the broken lip. Species decide how far into that vertex to bury a solid.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const VIEW := Vector3(0,0.22,1)

class Site:
    const Point := preload("res://scripts/astra/amethyst2_point.gd")
    var p: Vector3
    var axis: Vector3
    var focus: Vector3
    var r: float
    var h: float
    var spin: float
    var region: String
    var main := false
    var broken := false
    var hit := []
    var violet: Point

    func _init(place: Vector3, dir: Vector3, radius: float, length: float, roll: float, part: String) -> void:
        p = place
        axis = dir
        r = radius
        h = length
        spin = roll
        region = part

    func frame() -> Basis:
        return Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,spin)

    # A card thread ends on a camera-facing facet of this particular solid.
    func pin(batch: Batch, start: int, centre: Vector3) -> void:
        var best := -INF
        for i in range(start,batch.positions.size(),3):
            var q := (batch.positions[i]+batch.positions[i+1]+batch.positions[i+2])/3.0
            var n := batch.normals[i]
            var score := (q-centre).dot(VIEW)+r*n.dot(VIEW)*0.46-0.64*q.distance_to(centre)
            if score>best:
                best = score
                hit = [q,n]

var seed_v: int
var g: Dictionary
var lead: Dictionary
var rng := RandomNumberGenerator.new()
var batch := Batch.new()

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func draw(root: Node3D, sites: Array[Site]) -> float:
    return 0.0

func grow(root: Node3D, sd: int, traits: Dictionary, pins: Dictionary, sites: Array[Site]) -> float:
    seed_v = sd
    rng.seed = sd ^ 0x739ab
    g = traits
    lead = pins
    # Reserve the first optical slots for the badge, then the big forms.
    var ordered: Array[Site] = [lead.form]
    var rest: Array[Site] = []
    for s in sites:
        if s == lead.form: continue
        if s.main: ordered.append(s)
        else: rest.append(s)
    rest.sort_custom(func(a: Site,b: Site) -> bool: return a.r>b.r)
    ordered.append_array(rest.slice(0,115))
    return draw(root,ordered)
