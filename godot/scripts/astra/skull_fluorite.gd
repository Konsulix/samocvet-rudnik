## Colour bands pass through the entire intergrowth. The first generation
## shares a lattice, the little cubes nucleate independently in the cracks.
extends "res://scripts/astra/skull_mineral.gd"

const Fluorite := preload("res://scripts/astra/fluorite.gd")
const Cell := preload("res://scripts/astra/fluorite_cell.gd")

func draw(root: Node3D, sites: Array[Site]) -> float:
    var vein := Fluorite.new()
    vein.bed = Fluorite.Matrix.new(seed_v,1.0,0.78)
    vein.floating = true
    vein.hand = signf(lead.form.axis.x)
    vein.hopper = g.vault_window
    vein.window = Fluorite.Planet.OpticalWindow.new({})
    var lattice := Basis.from_euler(Vector3(f(-0.49,0.33),f(0.25,0.63),f(-0.53,0.59)))
    var buds: Array[Cell] = []
    var diamond := seed_v%4==0
    for s in sites:
        var first: bool = s==lead.form
        var big := s.main and vein.cells.size()<Fluorite.LIMIT
        var oct := big and (diamond if first else rng.randf()<0.35)
        var r := s.r*f(0.69,0.99)
        var axes := s.frame() if not big else lattice.rotated(s.axis,f(-0.31,0.31))
        var reach := r*0.41
        if s.region=="vault" and s.main:
            var ratio := clampf(s.h/s.r,0.8,6.0)
            r = s.r*(0.62+0.19*ratio)
            if first: r *= 1.17
            reach = r*f(0.28,0.71)
        if s.region=="tooth" or s.region=="maw":
            r = s.r*(1.09 if s.region=="tooth" else 0.9)
            reach = 0.61*r if s.broken else 0.88*r
        if s.region=="eye" and s.main:
            r = s.r*1.14
            reach = 0.72*r
        if first and vein.hopper:
            oct = false
            axes = Basis.from_euler(Vector3(-0.35,vein.hand*0.43,f(-0.48,0.48)))
            r *= 1.12
            reach = 0.79*r
        var cut := f(1.09,1.28) if oct else (f(2.62,2.95) if big else 2.77)
        var c := Cell.new(s.p+s.axis*reach,axes,r,cut,rng.randf(),0.022 if big else 0.036)
        if big:
            c.hopper = first and vein.hopper
            if not c.hopper and g.stage>0: c.impact(rng,g.stage,VIEW)
            vein.cells.append(c)
        else:
            buds.append(c)
        if s.main: s.hit = c.surface(VIEW)
        # Interlocked steps climb the high rim of an open vault. Teeth
        # are columns of small cubes rather than long cubic prisms.
        if s.main and s.region in ["tooth","maw","vault"] and not c.hopper and not oct:
            var steps := 0 if s.broken else (1 if s.region=="maw" else 2)
            for i in steps:
                var b := r*(0.52 if i==0 else 0.32)
                var p := c.center+s.axis*r*(1.07+i*0.54)+axes.x*r*0.28
                buds.append(Cell.new(p,axes,b,2.77,rng.randf(),0.036))
    vein._palette(f(0.64,0.759) if seed_v%3!=0 else 0.11,rng.randf(),rng.randf())
    vein.badges.zoned = "Zoned"
    vein._finish(root,seed_v,0.0,buds)
    return vein.embedded_volume
