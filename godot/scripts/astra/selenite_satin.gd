## Closed, faceted bundles of satin spar share a longitudinal light model.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SECTION := [Vector2(-0.88,-1.0),Vector2(0.82,-1.0),Vector2(1.0,-0.61),
        Vector2(1.0,0.65),Vector2(0.86,1.0),Vector2(-0.84,1.0),
        Vector2(-1.0,0.63),Vector2(-1.0,-0.60)]

var spar := Batch.new()
var pin: Array

func add_vertex(p: Vector3,n: Vector3,t: Vector3,uv: Vector2,c: Color,edge: float) -> void:
    # The tangent uses UV2.xy and a signed component packed into alpha.
    c.a = t.z*0.5+0.5
    uv.y += edge*2.0
    spar.vertex(p,n,c,uv)
    spar.film.append(Vector2(t.x,t.y))

func finish(parent: Node3D, dye: Vector3, height: ImageTexture,
        path := "res://shaders/astra/selenite_horn.gdshader") -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load(path)
    mat.set_shader_parameter("tissue",load("res://assets/astra/selenite_silk.png"))
    if height: mat.set_shader_parameter("terrain",height)
    mat.set_shader_parameter("dye",dye)
    spar.finish(parent,"Satin spar",mat,"crystal")
