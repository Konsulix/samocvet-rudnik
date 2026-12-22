## Grow out of the surveyed shoulder. Keep one contact shadow and use
## the actual mineral faces for the copper field, labels and life.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")
const Sites := preload("res://scripts/astra/nativecu_sites.gd")
const BUILDERS := {
    "cuprite":preload("res://scripts/astra/cuprite.gd"),
    "calcite":preload("res://scripts/astra/calcite.gd"),
    "quartz":preload("res://scripts/astra/quartz.gd"),
}

var piece: Piece
var gems := Batch.new()
var pin := Vector3.ZERO

func _init(sd: int, sites: Sites, id: String, hand: float) -> void:
    if id.is_empty(): return
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x94c053b
    var turn := rng.randf_range(-0.45,0.45)
    var patch := sites.shoulder(hand)
    var axis: Vector3=patch.axis
    var base: Vector3=patch.point
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,turn)
    var radius: float=patch.size*{"cuprite":1.02,"calcite":0.74,"quartz":0.78}[id]
    piece=Piece.new(BUILDERS[id],sd,radius,Transform3D(frame,base))
    gems=piece.batch
    pin=base+axis*radius*(0.49 if id=="cuprite" else 0.93)
    sites.accessory=sites.surface(gems)
    sites.hits[sites.accessory]=gems.positions
