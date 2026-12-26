## Aragonite. Only the two periodic fields are shared between specimens.
## All growth, optical frames and contact points belong to this worker.
extends RefCounted

const TITLE := "Aragonite"
const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const SILK := preload("res://assets/astra/aragonite_silk.png")
const CLOUD := preload("res://assets/astra/aragonite_cloud.png")
const HONEY := 0
const SEA := 1
const FROST := 2
const LILAC := 3
const ROSE := 4
const IDS := ["ar_honey","ar_sea","ar_frost","ar_lilac","ar_rose"]
const COLOURS := ["Honeycomb","Sea silk","Hoarfrost","Lilac smoke","Wild peach"]
const DYE := [Vector3(0.13,1.34,3.54), Vector3(3.21,0.42,0.47), Vector3(0.82,0.42,0.22),
    Vector3(0.96,2.2,0.16), Vector3(0.12,1.57,1.91)]
const PEARL := [Vector3(1.0,0.94,0.83),Vector3(0.83,1.0,0.97),Vector3(0.98,0.98,1.0),
    Vector3(1.0,0.91,1.0),Vector3(1.0,0.91,0.86)]
const HEART := [Vector3(0.98,0.48,0.14),Vector3(0.11,0.78,0.86),Vector3(0.60,0.78,0.95),
    Vector3(0.56,0.32,0.86),Vector3(1.0,0.37,0.19)]
const GLOW := [Color("bd7648"),Color("36a2ac"),Color("7196bd"),Color("9773bd"),Color("b4756b")]

var stone := Node3D.new()
var rng := RandomNumberGenerator.new()
var growth: Prism
var tone: int
var badges := {}
var pins := {}
var hand := 1.0
var rust := false

static func build(seed_v: int) -> Node3D:
    return new()._grow(seed_v)

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _mark(id: String,label: String,where: Vector3,n: Vector3) -> void:
    badges[id]=label
    pins[id]=[[where,n.normalized()]]

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/aragonite.gdshader")
    mat.set_shader_parameter("striae",SILK)
    mat.set_shader_parameter("cloud",CLOUD)
    mat.set_shader_parameter("phase",rng.randf())
    mat.set_shader_parameter("rust",rust)
    mat.set_shader_parameter("dye",DYE[tone]*_r(0.87,1.29))
    mat.set_shader_parameter("pearl",PEARL[tone])
    mat.set_shader_parameter("core_tint",HEART[tone])
    return mat

func _grow(sd: int) -> Node3D:
    stone.name=TITLE
    stone.set_meta("aragonite_seed",sd)
    rng.seed=sd ^ 0x6732b70
    growth=Prism.new(sd)
    var lot := RandomNumberGenerator.new()
    lot.seed = sd ^ 0x370c5f8
    rust = lot.randf()<0.24
    tone=rng.randi_range(0,4)
    hand=-1.0 if rng.randf()<0.5 else 1.0
    _rosette()
    growth.finish(stone,_material())
    stone.set_meta("astra_genes",badges)
    stone.set_meta("grown",pins)
    stone.set_meta("glow",GLOW[tone])
    stone.set_meta("face",true)
    stone.set_meta("sway",0.58)
    stone.set_meta("composition","rosette")
    return stone

# A nucleus split into a ring of long penetration twins and two offset
# flights of stockier prisms. The three do not share a plane or a centre.
func _rosette() -> void:
    var main := rng.randi_range(6,12)
    var roll := _r(0.0,TAU)
    var spin := _r(-0.49,0.49)
    var inclination := _r(-0.26,0.15)
    var plane := Basis(Vector3(0,1,0),spin)*Basis(Vector3(1,0,0),inclination)
    var long := _r(1.05,1.46)
    var broad := _r(0.165,0.265)
    var drift := _r(0.0,0.18)
    var slope := _r(0.0,TAU)
    var tallest := 0.0
    var seeds := []
    for layer in 3:
        var count := main if layer==0 else rng.randi_range(3,7)
        var phase := roll+layer*2.39
        for i in count:
            var a := phase+TAU*(i+_r(-0.25,0.25))/count
            var z := _r(-0.32,0.33) if layer==0 else _r(0.55,1.39)*(1.0 if layer==1 else -1.0)
            var axis := (plane*Vector3(cos(a),sin(a),z)).normalized()
            var reach := _r(0.77,1.18)*(long if layer==0 else 0.96)*(1.0+drift*cos(a-slope))
            var radius := minf(0.44*reach,broad*_r(0.54,1.31))
            var foot := plane*Vector3(_r(-0.11,0.11),_r(-0.09,0.09),_r(-0.084,0.08))
            var twist := _r(0.0,TAU)
            seeds.append([foot,axis,reach,radius,twist])
            growth.grow(foot,axis,reach,radius,twist,Prism.TWIN if radius>0.127 else Prism.SPAR)
            var score := reach*(1.0+axis.z*0.52+axis.y*0.17)
            if layer==0 and score>tallest:
                tallest=score
                _mark("ar_star","Starburst",foot+axis*reach*0.95,axis)
                if rust: _mark("ar_russet","Iron tide",foot+axis*reach*0.71,Vector3.BACK)
            if layer==1 and i==1: _mark(IDS[tone],COLOURS[tone],foot+axis*reach*0.82,axis)
    for recipe in seeds:
        var axis: Vector3 = recipe[1]
        var spin_v: float = recipe[4]
        var r: float = recipe[3]
        var frame := Prism.basis(axis,spin_v)
        var side := _r(0.0,TAU)
        for i in rng.randi_range(1,6):
            var a := side+2.35*i
            var radial := frame.x*cos(a)+frame.z*sin(a)
            var foot: Vector3 = recipe[0]+radial*r*_r(0.50,0.76)+axis*_r(0.04,0.19)
            var dir := (axis+radial*_r(0.02,0.42)).normalized()
            var reach: float = recipe[2]*_r(0.39,0.91)
            var sapling := minf(reach*0.33,r*_r(0.14,0.58))
            growth.grow(foot,dir,reach,sapling,spin_v+_r(-0.14,0.15),Prism.SPAR,0.55)
        # Second-generation laths along the edges of a mother crystal.
        if rng.randf()<0.74:
            var delta := rng.randi_range(0,5)*PI/3.0
            var width := _r(0.12,0.31)
            var from: float = recipe[2]*_r(0.19,0.52)
            var portion := _r(0.51,0.92)
            for i in rng.randi_range(3,9):
                var a := delta+_r(-0.61,0.61)
                var radial := frame.x*cos(a)+frame.z*sin(a)
                var foot: Vector3 = recipe[0]+radial*r*_r(0.67,0.81)+axis*from
                var dir := (axis+radial*_r(0.073,0.26)).normalized()
                var reach: float = (recipe[2]-from)*portion*_r(0.71,1.18)
                var w := minf(0.29*reach,r*width*_r(0.45,1.23))
                growth.grow(foot,dir,reach,w,spin_v+_r(-0.08,0.07),Prism.SPAR,0.83)
