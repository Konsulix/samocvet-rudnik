## A conchoidal break reveals the thin lips of a succession of flows.
## The two horns are long knives, the ring a stack of curved petals.
extends "res://scripts/astra/skull_fire.gd"

const Obsidian := preload("res://scripts/astra/obsidian.gd")
const Shape := Obsidian.Layout.Shape
const Form := Obsidian.Layout.Form
const SLOTS := 12 # 21 cuts per flake in the native optical buffer
var glass: Obsidian
var tone: int
var turn: float
var form: int
var pages := 0

func _finish(root: Node3D) -> float:
    var pack := glass._glass
    pack.finish(root,"Glass%d"%pages,glass._material(),"crystal")
    pages+=1
    return survey(root,pack._positions,pack._indices)

func _flake(s: Site) -> void:
    var axis := outward(s)
    var width := s.r*f(1.05,1.42)
    var reach := s.h*0.93
    var thick := width*f(0.54,0.87)
    var twist := s.spin
    var shape := Shape.BLOCK
    var steps := 1
    var vault := s.main and s.region=="vault"
    if vault:
        shape=Shape.KNIFE
        if g.form=="halo" or form==Form.ROSE: shape=Shape.PETAL
        elif form in [Form.CLEFT,Form.FLOW]: shape=Shape.SLICE
        twist=turn+axis.x*0.48+f(-0.31,0.31)
        if g.form=="seam": axis=axis.slerp(lead.form.axis,0.48)
        width*=1.24 if shape!=Shape.PETAL else 1.08
        thick*=0.83 if shape==Shape.PETAL else 1.05
        steps=9 if s==lead.form else (5 if s.h>0.23 else 3)
    elif s.focus!=Vector3.ZERO:
        # A spalled tear, still gripped by the back wall of the orbit.
        width*=1.19
        thick=width*0.94
        reach=s.p.distance_to(s.focus)+s.r*0.71
        shape=Shape.NODULE
        steps=5
    elif s.region in ["tooth","maw"]:
        width*=0.69 if s.region=="tooth" else 0.82
        thick=width*0.81
        reach*=0.5 if s.broken else (f(0.71,0.96) if s.region=="tooth" else f(0.88,1.12))
        shape=Shape.SLICE if s.broken else Shape.KNIFE
        twist=f(-0.87,0.87)
        steps=2
    elif s.main:
        shape=Shape.NODULE if form==Form.TEARS else Shape.SLICE
        steps=2 if width>0.046 else 1
    else:
        reach*=0.64
    var half := maxf(width*0.71,reach*0.74)
    var center := s.p+axis*half*0.44
    var shell := glass._glass
    var first := shell._indices.size()
    glass._flake(center,facing(axis,twist),Vector3(width,half,thick),steps,shape)
    # The native optical lengths are in specimen units. Short fragments
    # have a much smaller path through glass than the parent boulder.
    glass._sizes[-1].w*=clampf(0.26/thick,1.25,7.0)
    if s.main: pin_faces(s,center+axis*half*0.31,shell._positions,shell._indices,first)

func draw(root: Node3D, sites: Array[Site]) -> float:
    tone=Obsidian.variety(seed_v)
    if tone>Obsidian.Body.BACKFLOW: tone=Obsidian.Body.PITCH
    form=Obsidian.Layout.choose(seed_v)
    if form==Form.BLISTER: form=Form.CLEFT
    elif form==Form.FLOAT: form=Form.FLAKE
    root.set_meta("palette","obsidian" if tone==Obsidian.Body.PITCH else Obsidian.VARIETIES[tone])
    turn=f(-0.56,0.56)
    var volume := 0.0
    var chips := 0
    for s in sites:
        if not s.main:
            if chips>=32 or s.r<0.021: break
            chips+=1
        if not glass or glass._centers.size()==SLOTS:
            if glass: volume+=_finish(root)
            glass=Obsidian.new()
            glass._glass.coarse=true
            glass._rng.seed=seed_v ^ 0x5EBC7A5 ^ (pages*27341)
            glass._body=Obsidian.Body.PITCH if pages>0 and tone==Obsidian.Body.MOON else tone
            glass._patina=clampf(f(0.08,0.44)+g.stage*0.18,0.0,1.0)
        _flake(s)
    return volume+_finish(root)
