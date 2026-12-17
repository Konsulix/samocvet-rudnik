## Mixed contact minerals. All the tiny opaque grains share a single surface.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Cell := preload("res://scripts/astra/fluorite_cell.gd")
const Matrix := preload("res://scripts/astra/fluorite_matrix.gd")
enum Kind { SPAR, ORE, BUD, BRASS }

var rng := RandomNumberGenerator.new()
var bed: Matrix
var cells: Array[Cell]
var mesh := Batch.new()

func _init(seed_v: int, matrix: Matrix, large: Array[Cell]) -> void:
    rng.seed = seed_v ^ 0x7d339cf0
    bed = matrix
    cells = large

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _face(a: Vector3, b: Vector3, c: Vector3, pivot: Vector3, shade: Color, uv: Vector2) -> void:
    mesh.triangle(a, b, c, a - pivot, shade, uv)

func _grain(p: Vector3, axes: Basis, r: float, kind: Kind, contact: float) -> void:
    var height := r * _f(0.81,1.77)
    var width := _f(0.54,1.01)
    var slant := _f(-0.49,0.42)
    if kind == Kind.BUD:
        height = r
        width = 1.0
        slant = 0.0
    var c := p + axes.y * (height*0.36)
    var points := PackedVector3Array()
    var uv := Vector2(kind, rng.randf())
    for i in 4:
        var x := 1.0 if i==1 or i==2 else -1.0
        var z := 1.0 if i>=2 else -1.0
        points.append(c + axes*Vector3(r*(x+z*slant),0,r*z*width))
    var h := axes.y * height
    var tint := _f(0.38,1.0)
    var edge := Color(tint,contact,0.35)
    var cap := Color(tint,contact,1.0)
    for i in 4:
        var a := points[i-1]
        var b := points[i]
        _face(a-h,b-h,a+h,c,edge,uv)
        _face(b-h,b+h,a+h,c,edge,uv)
    for j in [1,2]:
        _face(points[0]+h,points[j]+h,points[j+1]+h,c,cap,uv)
        _face(points[0]-h,points[j]-h,points[j+1]-h,c,edge,uv)

func carpet() -> void:
    # Each pocket has a preferred cleavage direction. A sparse dusting of
    # pale rhombs catches the light between dark grains and younger fluorite.
    var patches := rng.randi_range(38,54)
    for i in patches:
        var turn := (i+rng.randf()) / patches
        var base := bed.radial(turn,_f(0.53,0.95))
        var local := Basis(Vector3.UP, _f(0.0,TAU)) * Basis(Vector3.RIGHT, _f(0.14,0.89))
        var roll := rng.randf()
        var kind := Kind.ORE
        var size := _f(0.023,0.048)
        if roll < 0.21:
            kind = Kind.BUD
            size = _f(0.038,0.071)
        elif roll < 0.58:
            kind = Kind.SPAR
            size *= 0.82
        elif roll < 0.68:
            kind = Kind.BRASS
            size *= 0.76
        var number := rng.randi_range(6,14)
        for j in number:
            var delta := Vector2.from_angle(_f(0.0,TAU))*_f(0.0,0.142)
            var p := bed.pin(base + Vector3(delta.x,0,delta.y))
            if not p.is_finite():
                continue
            var r := size * _f(0.37,1.14) * (1.0 - 3.2*delta.length())
            var margin := INF
            var nearest := cells[0]
            for c in cells:
                var gap := c.margin(p)
                if gap < margin:
                    margin = gap
                    nearest = c
            if margin < 0.34*r:
                continue
            var axis := nearest.basis if kind==Kind.BUD else local
            var v := 0.042 if kind==Kind.BUD else 0.51
            var frame := axis * Basis(Vector3.BACK, _f(-v,v)) * Basis(Vector3.RIGHT, _f(-v,v))
            _grain(p,frame,r,kind,0.32+0.68*smoothstep(-0.02,0.18,margin))

func finish(parent: Node3D, water: Vector3, rim: Vector3) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite_druse.gdshader")
    mat.set_shader_parameter("water",water)
    mat.set_shader_parameter("rim",rim)
    mat.set_shader_parameter("veils",load(Matrix.FIELDS))
    mesh.finish(parent, "Druse", mat)
