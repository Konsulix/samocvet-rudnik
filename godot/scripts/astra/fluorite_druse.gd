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
var buds: Array[Cell] = []

func _init(seed_v: int, matrix: Matrix, large: Array[Cell]) -> void:
    rng.seed = seed_v ^ 0x7d339cf0
    bed = matrix
    cells = large

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _face(a: Vector3, b: Vector3, c: Vector3, pivot: Vector3, shade: Color, uv: Vector2) -> void:
    mesh.triangle(a, b, c, a - pivot, shade, uv)

func _grain(p: Vector3, axes: Basis, r: float, kind: Kind, contact: float) -> void:
    if kind == Kind.BUD:
        var bud := Cell.new(p+Vector3.UP*(r*0.44),axes,r,2.73,rng.randf(),0.054)
        bud.grade = rng.randf()*contact
        # Keep the outline of each bud. Very close transparent faces are
        # subpixel at card scale, even before the camera starts moving.
        for other in buds:
            var gap := 0.74*(other.size+r)
            if other.center.distance_squared_to(bud.center) < gap*gap:
                return
        buds.append(bud)
        return
    var height := r * _f(0.99,2.12)
    var width := _f(0.46,0.93)
    var slant := _f(-0.49,0.42)
    var c := p + axes.y * (height*0.36)
    var foot := PackedVector3Array()
    var waist := PackedVector3Array()
    var capstone := PackedVector3Array()
    var uv := Vector2(kind, rng.randf())
    var taper := _f(0.23,0.39)
    var strike := _f(-0.26,0.35)
    var h := axes.y * height
    for i in 4:
        var x := 1.0 if i==1 or i==2 else -1.0
        var z := 1.0 if i>=2 else -1.0
        var radial := axes*Vector3(r*(x+z*slant),0,r*z*width)
        var elevation := 1.0 + x*strike
        foot.append(c + radial*0.79 - h)
        waist.append(c + radial + h*(elevation-taper))
        capstone.append(c + radial*(1.0-taper) + h*elevation)
    var tint := _f(0.38,1.0)
    var edge := Color(tint,contact,0.15)
    var shoulder := Color(tint,contact,0.76)
    var cap := Color(tint,contact,1.0)
    for i in 4:
        var a := waist[i-1]
        var b := waist[i]
        _face(foot[i-1],foot[i],a,c,edge,uv)
        _face(foot[i],b,a,c,edge,uv)
        _face(a,b,capstone[i],c,shoulder,uv)
        _face(capstone[i],capstone[i-1],a,c,shoulder,uv)
    for j in [1,2]:
        _face(capstone[0],capstone[j],capstone[j+1],c,cap,uv)
        _face(foot[0],foot[j],foot[j+1],c,edge,uv)

func carpet() -> void:
    # Each pocket has a preferred cleavage direction. A sparse dusting of
    # pale rhombs catches the light between dark grains and younger fluorite.
    var patches := rng.randi_range(58,74)
    for i in patches:
        var turn := (i+rng.randf()) / patches
        var base := bed.radial(turn,_f(0.56,0.97))
        var local := Basis(Vector3.UP, _f(0.0,TAU)) * Basis(Vector3.RIGHT, _f(0.14,0.89))
        var roll := rng.randf()
        var kind := Kind.ORE
        var size := _f(0.020,0.041)
        if roll < 0.21:
            kind = Kind.BUD
            size = _f(0.032,0.062)
        elif roll < 0.58:
            kind = Kind.SPAR
            size *= 0.82
        elif roll < 0.68:
            kind = Kind.BRASS
            size *= 0.76
        var number := rng.randi_range(8,15)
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

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite_druse.gdshader")
    mat.set_shader_parameter("veils",load(Matrix.FIELDS))
    mesh.finish(parent, "Druse", mat)
