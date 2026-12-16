## A few glints fixed to real vertices. One draw call, depth tested, no screen texture.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const QUAD := [
    Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),
    Vector2(1,-1),Vector2(-1,1),Vector2(1,1)
]

var batch := Batch.new()
var rng := RandomNumberGenerator.new()

func _init(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x7f4a9d8

func glint(center: Vector3, n: Vector3, radius: float, warmth := 0.1) -> void:
    var data := Color(clampf(radius * 2.0,0.0,1.0), rng.randf(), warmth)
    for uv in QUAD:
        batch.vertex(center,n,data,uv)

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/scintillation.gdshader")
    batch.finish(parent,"Glints",mat)
