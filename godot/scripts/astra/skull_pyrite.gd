## Coherent blocks along a pyritised split. The sun is the species' own
## two-tier radial aggregate bent around the local slope of the bone.
extends "res://scripts/astra/skull_mineral.gd"

const Pyrite := preload("res://scripts/astra/pyrite.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
const Growth := preload("res://scripts/astra/pyrite_growth.gd")
var crystals: Array[Crystal] = []

func _sun(s: Site, growth: Growth) -> void:
    var start := batch.positions.size()
    growth.sun(Vector3.ZERO,1.0,g.integ,s.frame())
    for i in range(start,batch.positions.size()):
        var q := batch.positions[i]
        var tangent := q.slide(s.axis)
        var sag := 0.19*tangent.length_squared()
        # Deep interstices between sets of radial blades.
        var tint := batch.tints[i]
        tint.a *= (0.32 if tint.r<0.24 else 1.0)*smoothstep(0.055,0.27,tangent.length())
        batch.tints[i] = tint
        batch.positions[i] = s.p+(q+s.axis*(0.059-sag))*s.r
        var n := batch.normals[i]
        batch.normals[i] = (n+tangent*(0.38*n.dot(s.axis))).normalized()
    s.pin(batch,start,s.p+s.frame().x*s.r*0.51)
    growth._cube(s.p+s.axis*s.r*0.14,s.frame(),s.r*0.118)

func draw(root: Node3D, sites: Array[Site]) -> float:
    var traits := Pyrite.roll(seed_v)
    var growth := Growth.new(seed_v,batch,null,traits.age)
    var up := Vector3.UP
    var nucleus := Vector4.ZERO
    var lattice := Basis.from_euler(Vector3(f(-0.49,0.29),f(-0.76,0.74),f(0.24,0.75)))
    var elba := seed_v%3==1
    for s in sites:
        if s.region=="sun":
            if s.main:
                _sun(s,growth)
                up = s.axis
                nucleus = Vector4(s.p.x,s.p.y,s.p.z,s.r)
            continue
        var r := s.r*f(0.64,0.99)
        var frame := lattice.rotated(s.axis,f(-0.22,0.22))
        if not s.main:
            growth._cube(s.p+s.axis*r*0.23,frame,r)
            continue
        var habit := Crystal.Habit.ELBA if rng.randf()<0.34 else Crystal.Habit.CUBE
        if s.region=="vault":
            r *= clampf(0.63+0.21*s.h/s.r,0.83,1.76)
            if s==lead.form:
                habit = Crystal.Habit.ELBA if elba else Crystal.Habit.CUBE
                r *= 1.12
        else:
            frame = s.frame()
        var at := s.p+s.axis*r*f(0.32,0.70)
        if s.region in ["tooth","maw"]:
            r = s.r*0.98
            at = s.p+s.axis*r*0.69
        var first := batch.positions.size()
        if crystals.size()<12 or habit==Crystal.Habit.ELBA:
            var c := Crystal.new(at,frame,r,habit,traits.age*0.74,rng.randi())
            if crystals.size()<g.stage*2: c.strike(g.integ,signf(s.spin),0.93)
            c.emit(batch,mini(crystals.size(),8))
            crystals.append(c)
        else:
            growth._cube(at,frame,r)
        if s.region in ["maw","tooth"] and not s.broken:
            growth._cube(at+s.axis*r*1.22,frame,r*0.77)
        elif s.region=="vault" and s.h>2.8*s.r:
            var step := frame.y if frame.y.dot(s.axis)>0 else -frame.y
            growth._cube(at+(step*0.78+s.axis*0.42+frame.z*0.64)*r,frame,r*0.54)
        s.pin(batch,first,at)
    var metal := Crystal.metal(crystals,up,Vector3.ZERO,traits.gold,traits.peacock)
    metal.set_shader_parameter("free_crystal",true)
    metal.set_shader_parameter("nucleus",nucleus)
    batch.finish(root,"Pyrite",metal,"crystal")
    return batch.volume()
