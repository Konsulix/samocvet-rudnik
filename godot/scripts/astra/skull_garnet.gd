## Dodecahedra in a matrix. Growth stops below the surface for some
## grains. Others break right through it, exposing a ring of small facets.
extends "res://scripts/astra/skull_mineral.gd"

const Garnet := preload("res://scripts/astra/garnet.gd")
const Crystal := preload("res://scripts/astra/garnet_crystal.gd")

func draw(root: Node3D, sites: Array[Site]) -> float:
    var vein := Garnet.new()
    vein.traits.seed = seed_v ^ 0x7fe45903
    vein._palette()
    if g.blood_star:
        # Force the wine variety without re-rolling the geometry.
        vein.extinction = Vector3(0.76,4.04,3.13).lerp(Vector3(1.23,3.82,4.07),vein.traits.randf())
    var centers := PackedVector4Array()
    var spins := PackedVector4Array()
    var cuts := PackedVector4Array()
    var chips := PackedVector4Array()
    for s in sites:
        var r := s.r*f(0.81,1.13)
        var exposure := f(-0.25,0.31)
        if s.region=="vault" and s.main:
            exposure = clampf((s.h/s.r-2.5)*0.18,-0.18,0.56)
        if s.region in ["eye","maw","tooth"]:
            r = s.r*(1.37 if s.region!="eye" else 1.12)
            exposure = 0.09 if s.broken else 0.63
        if s.region=="matrix" and g.blood_star:
            r = s.r*1.13
            exposure = 0.37
        var big := centers.size()<Garnet.LIMIT
        var c := Crystal.new(s.p+s.axis*exposure*r,s.frame(),r,2.0,f(0.04,0.27) if big else 0.0,rng)
        if big:
            if g.stage>0: c.break_corner(g.integ,VIEW.normalized(),1.0,Vector3.ZERO,Vector3.ZERO,Basis.IDENTITY)
            var q := c.frame.get_rotation_quaternion().inverse()
            centers.append(Vector4(c.center.x,c.center.y,c.center.z,c.radius))
            spins.append(Vector4(q.x,q.y,q.z,q.w))
            cuts.append(Vector4(c.cut,c.wear,c.tone,c.planes.size()-c.intact))
            chips.append_array(c.scars)
        var first := batch.positions.size()
        var glitter: bool = g.blood_star and s.region=="matrix" and s.main
        c.draw(batch,centers.size()-1 if big else (-2 if glitter else -1))
        if s.main: s.pin(batch,first,c.center)
    var glass := ShaderMaterial.new()
    glass.shader = load("res://shaders/astra/garnet.gdshader")
    glass.set_shader_parameter("count",centers.size())
    centers.resize(Garnet.LIMIT)
    spins.resize(Garnet.LIMIT)
    cuts.resize(Garnet.LIMIT)
    chips.resize(Garnet.LIMIT*Crystal.MAX_SCARS)
    glass.set_shader_parameter("floating",true)
    glass.set_shader_parameter("cores",centers)
    glass.set_shader_parameter("habit",cuts)
    glass.set_shader_parameter("spins",spins)
    glass.set_shader_parameter("chips",chips)
    glass.set_shader_parameter("strata",Basis.IDENTITY)
    glass.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    glass.set_shader_parameter("growth",load("res://assets/astra/garnet_growth.png"))
    glass.set_shader_parameter("extinction",vein.extinction*1.06)
    batch.finish(root,"Garnets",glass,"crystal")
    return batch.volume()
