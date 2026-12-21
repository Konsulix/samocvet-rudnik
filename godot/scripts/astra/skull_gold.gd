## Native gold: a continuous, knotted wire in the crack, then thicker
## nuggets, skeletal branches and torn leaf where the vault opens.
extends "res://scripts/astra/skull_mineral.gd"

const Smith := preload("res://scripts/astra/gold_smith.gd")
const Branches := preload("res://scripts/astra/gold_branches.gd")
const Leaf := preload("res://scripts/astra/gold_leaf.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
var smith: Smith
var tree: Branches

func _vein(a: Site,b: Site) -> void:
    var d := a.p.distance_to(b.p)
    if d>0.145 or d<0.003: return
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    var size := minf(a.r,b.r)
    for i in 6:
        var t := i*0.2
        var n := a.axis.lerp(b.axis,t)
        var q := a.p.lerp(b.p,t)+n*size*f(0.01,0.27)
        path.append(q+(b.p-a.p).cross(n)*f(-0.15,0.15))
        widths.append(size*f(0.24,0.59))
    smith.sweep(path,widths,a.axis,0.61,1.22,0.49,7,0.31)

func draw(root: Node3D, sites: Array[Site]) -> float:
    smith = Smith.new(seed_v,null)
    tree = Branches.new(seed_v,smith,null,1.0)
    var last: Site
    var n := 0
    var torn := seed_v%3==0
    for s in sites:
        var first := smith.positions.size()
        var r := s.r
        var h := s.h
        var ax := s.axis
        var at := s.p+ax*r*0.19
        var target := at
        if s.main and s.region in ["scar","vault"]:
            if last and last.region==s.region: _vein(last,s)
            last = s
        if s.main and s.region=="vault" and r>0.032:
            var side := ax.cross(VIEW).normalized()
            var axes := Basis(side,ax,side.cross(ax))
            h *= (1.0-0.085*g.stage)
            target += ax*h*0.52
            if g.gold_locks and n<3:
                tree._curl(s.p,side,ax,maxf(4.0*r,h)*1.1,r*0.21,f(6.7,12.0),0.64,n==0)
                smith.stem_id = 0.0
            elif torn and n<2:
                var leaf := Leaf.new(seed_v+n,tree)
                leaf._leaf(s.p-ax*0.47*r,axes,h+r*0.61,f(0.58,0.84),25,null)
            elif n<7:
                tree._shaft(s.p-ax*r*0.61,ax,axes.z,h+r*0.72,r*f(0.27,0.44),2)
            n += 1
        var bulk := Vector3(1.0,f(0.57,1.19),0.81)
        if s.region in ["tooth","maw"]:
            bulk.y = (0.94 if s.broken else 0.58*h/r)
            at = s.p+ax*r*bulk.y*0.71
            target = at
        elif s.region=="eye" and s.main:
            at += ax*r*0.67
            bulk *= 1.24
            target = at
        if s.main or rng.randf()<0.38:
            smith.clot(at,s.frame(),bulk*r,smith.age)
        else:
            smith.bud(at,s.frame(),bulk*r,smith.age)
        if s.main: s.pin(smith,first,target)
    var field := Field.new(smith.positions,PackedVector3Array(),PackedVector3Array())
    var metal := smith.material(field)
    smith.finish(root,"NativeGold",metal,"crystal")
    return smith.volume()
