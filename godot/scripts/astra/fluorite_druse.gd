## Mixed contact minerals. All the tiny opaque grains share a single surface.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Cell := preload("res://scripts/astra/fluorite_cell.gd")
const Matrix := preload("res://scripts/astra/fluorite_matrix.gd")
const Sites := preload("res://scripts/astra/fluorite_sites.gd")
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

func _grain(p: Vector3, axes: Basis, r: float, kind: Kind, contact: float, sites: Sites) -> void:
    if kind == Kind.BUD:
        var bud := Cell.new(p+Vector3.UP*(r*0.44),axes,r,2.73,rng.randf(),0.054)
        bud.grade = rng.randf()*contact
        if not sites.allows(p,1.74*r): return
        # Keep the outline of each bud. Very close transparent faces are
        # subpixel at card scale, even before the camera starts moving.
        for other in buds:
            var gap := 0.74*(other.size+r)
            if other.center.distance_squared_to(bud.center) < gap*gap:
                return
        buds.append(bud)
        bed.shade_root(p,2.4*r,0.87)
        return
    # A skew rhomb and a squat truncated cube show different habits even
    # at the same size. Bury the lower vertices so the root never balances
    # on a single point of the matrix.
    var spar := kind == Kind.SPAR
    var height := r * (_f(0.94,1.53) if spar else _f(0.72,1.06))
    var width := _f(0.62,0.93) if spar else _f(0.83,1.04)
    var slant := _f(0.29,0.52) if spar else 0.0
    var c := p + axes.y * (height*0.12)
    var foot := PackedVector3Array()
    var waist := PackedVector3Array()
    var capstone := PackedVector3Array()
    var uv := Vector2(kind, rng.randf())
    var taper := _f(0.053,0.14) if spar else _f(0.07,0.22)
    var strike := _f(0.28,0.51) if spar else 0.0
    var h := axes.y * height
    for i in 4:
        var x := 1.0 if i==1 or i==2 else -1.0
        var z := 1.0 if i>=2 else -1.0
        var radial := axes*Vector3(r*(x+z*slant),0,r*z*width)
        var rise := (x-z*0.44)*strike
        foot.append(c + radial - h)
        waist.append(c + radial + h*(1.0+rise-taper))
        capstone.append(c + radial*(1.0-taper) + h*(1.0+rise*(1.0-taper)))
    var tint := _f(0.46,1.0)
    # Consume the original draws, then reserve the exact projected
    # footprint. Other clusters keep their size, colour and position.
    var span := 0.0
    for ring: PackedVector3Array in [foot,waist,capstone]:
        for v in ring:
            var delta := Vector2(v.x-p.x,v.z-p.z)
            span = maxf(span,delta.length_squared())
    if not sites.allows(p,sqrt(span)): return
    bed.shade_root(p,2.3*r,0.76)
    var edge := Color(tint,contact,0.26)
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

func carpet(sites: Sites) -> void:
    # Each pocket has a preferred cleavage direction. A sparse dusting of
    # pale rhombs catches the light between dark grains and younger fluorite.
    var patches := rng.randi_range(58,74)
    for i in patches:
        var turn := (i+rng.randf()) / patches
        var base := bed.radial(turn,_f(0.51,0.96))
        # Prefer the intersection of the filled joint with the weathered
        # lip. Leave quiet patches between clusters on the exposed rock.
        var gap_to_joint := absf(bed.fissure.dot(Vector4(base.x,base.y,base.z,1.0)))
        var seam := 1.0 - smoothstep(0.018,0.17,gap_to_joint)
        var local := Basis(Vector3.UP, _f(0.0,TAU)) * Basis(Vector3.RIGHT, _f(0.14,0.89))
        var roll := rng.randf()
        var kind := Kind.ORE
        var size := _f(0.013,0.030) * (0.90+0.27*seam)
        if roll < 0.19:
            kind = Kind.BUD
            size = _f(0.026,0.055)
        elif roll < 0.63+0.13*seam:
            kind = Kind.SPAR
        elif roll > 0.94:
            kind = Kind.BRASS
            size *= 0.69
        if kind != Kind.BUD and rng.randf() > 0.73+0.26*seam:
            continue
        var number := rng.randi_range(9,19)
        var reach := 0.14 if kind==Kind.BUD else size*_f(2.9,5.1)
        for j in number:
            var delta := Vector2.from_angle(_f(0.0,TAU))*_f(0.0,reach)
            var p := bed.pin(base + Vector3(delta.x,0,delta.y))
            if not p.is_finite():
                continue
            var r := size * _f(0.35,1.17) * (1.0 - 0.54*delta.length()/reach)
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
            var v := 0.042 if kind==Kind.BUD else 0.27
            var frame := axis * Basis(Vector3.BACK, _f(-v,v)) * Basis(Vector3.RIGHT, _f(-v,v))
            _grain(p,frame,r,kind,0.32+0.68*smoothstep(-0.02,0.18,margin),sites)

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite_druse.gdshader")
    mat.set_shader_parameter("veils",load(Matrix.FIELDS))
    mesh.finish(parent, "Druse", mat, "druse")
