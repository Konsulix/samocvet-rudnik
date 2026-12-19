## A late coat of real microcrystals. Scatter directly on the finished
## facets, so that a broken corner or a hopper step can carry a colony.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Cell := preload("res://scripts/astra/fluorite_cell.gd")
const Matrix := preload("res://scripts/astra/fluorite_matrix.gd")
const Sites := preload("res://scripts/astra/fluorite_sites.gd")
const MAX_GRAINS := 1150
var rng := RandomNumberGenerator.new()
var patch := FastNoiseLite.new()
var mesh := Batch.new()
var grains := 0
var pin := []
var best := -INF

func _init(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x346ab0f1
    patch.seed = rng.randi()
    patch.frequency = rng.randf_range(3.1,5.3)
    patch.fractal_octaves = 3

func _point(p: Vector3, n: Vector3, along: Vector3, r: float) -> void:
    var tangent := along.rotated(n,rng.randf()*TAU)
    var cross_axis := n.cross(tangent)
    var tilt := rng.randf_range(-0.49,0.49)
    var crest := (n+tangent*tilt).normalized()
    var tip := p+crest*r*rng.randf_range(0.92,1.94)
    var foot := p-n*r*0.68
    var u := (tangent-n*tilt).normalized()*r
    var v := cross_axis*r*rng.randf_range(0.72,1.21)
    var ring := [p+u,p+v,p-u,p-v]
    var tone := rng.randf()
    var uv := Vector2(7.0,rng.randf())
    for i in 4:
        var a: Vector3 = ring[i-1]
        var b: Vector3 = ring[i]
        var shade := Color(tone,rng.randf(),1.0)
        mesh.triangle(a,b,tip,(a+b+tip)/3.0-p,shade,uv)
        mesh.triangle(b,a,foot,(a+b+foot)/3.0-p,Color(tone,0.13,0.31),uv)
    grains += 1

func grow(parent: Node3D, glass: Batch, cells: Array[Cell], lead: int, tint: Vector3, sites: Sites) -> Array:
    var wind := rng.randf_range(-0.38,0.38)
    for i in range(0,glass.positions.size(),3):
        var owner := roundi(glass.coords[i].x)
        if owner >= cells.size() or cells[owner].size < 0.195: continue
        var n := glass.normals[i]
        if n.y < -0.22 or (n.z < 0.12 and n.y < 0.36): continue
        var base := glass.positions[i]
        var u := glass.positions[i+1]-base
        var v := glass.positions[i+2]-base
        var area := u.cross(v).length()*0.5
        var count := floori(area*(510.0+710.0*maxf(0,n.y))+rng.randf())
        var c := cells[owner]
        for j in count:
            var a := sqrt(rng.randf())
            var p := base+u*a+((v-u)*a)*rng.randf()
            var h := (p.y-c.center.y+wind*(p.x-c.center.x))/c.size
            var dust := patch.get_noise_3dv(p)
            var richness := 0.85*dust+0.41*h+0.36*n.y
            if richness < 0.29+rng.randf_range(-0.13,0.18): continue
            var r := rng.randf_range(0.0075,0.021)*minf(1.0,c.size*2.9)
            if rng.randf() < 0.06: r *= 1.55
            var hidden := false
            for other in cells:
                if c != other and other.margin(p) < r*0.49:
                    hidden = true
                    break
            if hidden or not sites.allows(p,1.95*r): continue
            _point(p,n,u.normalized(),r)
            var score := p.z*0.66+n.z*0.49+p.y*0.54+richness*0.49
            if owner == lead: score += 0.25
            if score > best:
                best = score
                pin = [p,n]
            if grains == MAX_GRAINS: break
        if grains == MAX_GRAINS: break
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite_druse.gdshader")
    mat.set_shader_parameter("veils",load(Matrix.FIELDS))
    mat.set_shader_parameter("sugar_tint",tint)
    mesh.finish(parent,"Druzy",mat)
    return pin
