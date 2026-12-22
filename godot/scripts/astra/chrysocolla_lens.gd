## An optical window is a patch in the actual siliceous layer, never
## in the surrounding gangue. Bury its centre, then fit a disk to the
## remaining thickness. Coordinates in the shader are measured in radii.
extends RefCounted

const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Sites := preload("res://scripts/astra/chrysocolla_sites.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const K := Bed.SCALE
const MANGANESE := {
    tones=[Dendrite.Tone.BLACK,Dendrite.Tone.MANGANESE],
    habits=[Dendrite.Habit.PLUME,Dendrite.Habit.LACE,Dendrite.Habit.CORAL],
    scale=Vector2(3.33,1.08)
}
const KEYS := ["","chrysocolla_reflux","inkspots","chrysocolla_loom","chrysocolla_night"]
const NAMES := ["","Copper reflux",Dendrite.LABEL,"Keeper's loom","Drowned sky"]

var center: Vector3
var axis: Basis
var radius := 0.30
var target: Vector3

static func choose(sd: int, palette: int, chips: Dictionary) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x34678212
    var u := rng.randf()
    var choice := 0
    if u<0.151: choice = 1
    elif palette==2:
        if u<0.369: choice = 2
        elif u<0.571: choice = 3
        elif u<0.767: choice = 4
    if choice: chips[KEYS[choice]] = NAMES[choice]
    return choice

func _init(sites: Sites) -> void:
    var bed := sites.bed
    var view := Bed.VIEW
    var to_bed := bed.frame.transposed()
    target = bed.frame*bed.peak
    center = target-view*0.121
    axis = Basis(Vector3.RIGHT,Sites.UP,view)
    var best := -INF
    # Compare visible facets by measuring both the chord into the stone
    # and the width available across it. No readback of drawn geometry.
    for i in range(0,bed.ore_end,81):
        var n := bed.blue.normals[i]
        if n.dot(view)<0.39: continue
        var p := bed.blue.positions[i]
        if sites.blocked(p,view): continue
        var front := (view*0.77+n*0.23).normalized()
        var right := Vector3.UP.cross(front).normalized()
        var sky := front.cross(right)
        var inward := -front
        var chord := bed.deposit.intersect_segment((p+inward*0.002)*K,(p+inward*3.0)*K)
        if chord.is_empty(): continue
        var depth := p.distance_to(chord.position/K)
        if depth<0.075: continue
        var q := p+inward*minf(0.18,depth*0.40)
        var radii := PackedFloat32Array()
        for k in 8:
            var dir := Vector2.from_angle(k*PI*0.25)
            var hit := bed.deposit.intersect_segment(q*K,(q+right*dir.x+sky*dir.y)*K)
            radii.append(minf(0.72,q.distance_to(hit.position/K)) if not hit.is_empty() else 0.72)
        radii.sort()
        var size := 0.29*radii[0]+0.35*radii[2]+0.24*radii[4]+0.12*radii[6]
        var value := size+minf(0.48,depth)*0.41+n.dot(view)*0.119
        value -= 0.109*Vector2(p.x,p.dot(Sites.UP)).length()
        if value>best:
            best = value
            radius = clampf(size*1.13,0.235,0.58)
            center = q
            axis = Basis(right,sky,front)
            target = p
    axis = to_bed*axis
    center = to_bed*center

func bind(mat: ShaderMaterial,sd: int,mode: int) -> void:
    mat.set_shader_parameter("effect",mode)
    mat.set_shader_parameter("focus",Vector4(center.x,center.y,center.z,radius))
    mat.set_shader_parameter("lens",axis)
    if mode==2: Dendrite.bind(mat,sd,MANGANESE)
