## A bed has room for one sizeable companion and sometimes a second
## mineral deposit. Reserve their actual area before the shale splits.
extends RefCounted

const Bedding = preload("res://scripts/astra/fern_bedding.gd")
const Frond = preload("res://scripts/astra/fern_frond.gd")
const Piece = preload("res://scripts/astra/copper_piece.gd")
const Pyrite = preload("res://scripts/astra/pyrite.gd")
const Dendrite = preload("res://scripts/astra/common/dendrite.gd")
const Facets = preload("res://scripts/astra/common/facets.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const Druzy = preload("res://scripts/astra/common/druzy.gd")
const Grains = preload("res://scripts/astra/common/grains.gd")

const SUGAR := {scale=1.36,density=0.16,slope=-1.0,front=0.04,tint=Vector3(0.86,0.94,1.0),bounce=0.26}

var bed: Bedding
var rng: RandomNumberGenerator
var site: Vector2
var size: float
var towards: Vector2
var kind: int
var insect: Frond
var seed_v: int
var bend: float
var width: float

func _init(strata: Bedding, random: RandomNumberGenerator) -> void:
    bed = strata
    rng = random

func r(a: float, b: float) -> float:
    return rng.randf_range(a,b)

func reserve(which: int, sd: int) -> void:
    kind = which
    seed_v = sd
    size = [0.0,0.376,0.244,0.380,0.327][kind]*r(0.95,1.12)
    var hull := Geometry2D.convex_hull(bed.widths)
    var score := -INF
    var phase := r(0,TAU)
    for i in 28:
        var ray := Vector2.from_angle(phase+TAU*i/28.0)
        var support := 0.0
        for p in hull: support = maxf(support,p.dot(ray))
        for j in 6:
            var test := ray*(support*(0.39+j*0.114)+size*(0.13+0.138*j))
            var room := 4.0
            for pk in bed.pockets:
                room = minf(room,test.distance_to(Vector2(pk.x,pk.y))-pk.z)
            if room<size*1.01: continue
            var free := INF
            for leaf in bed.specimens:
                for k in range(0,leaf.samples.size(),3):
                    free = minf(free,test.distance_squared_to(leaf.samples[k]))
                    if free<0.003: break
            var clearance := minf(1.0,sqrt(free)/size)
            var gain := clearance*1.16-0.64*test.length()-0.44*maxf(0.0,test.length()-support)
            gain -= 0.39*bed.density(test)
            gain += r(-0.05,0.05)
            if gain>score:
                score = gain
                site = test
    towards = (-site).normalized().rotated(r(-0.75,0.75))
    if kind==1:
        var axis := towards.orthogonal().rotated(r(-0.56,0.56))
        insect = Frond.new("dfly",site,axis,2.0*size,-1.16)
    bend = r(-0.41,0.38)
    width = r(0.34,0.54)
    bed.reserve(site,size*1.04)

func _frame() -> Basis:
    var n := bed.normal(site)
    var x := Vector3(towards.y,-towards.x,0)
    x = x.slide(n).normalized()
    return Basis(x,n,x.cross(n))

func _pyrite(root: Node3D, solids: PackedVector3Array) -> Array:
    var axes := _frame()
    var pose := Transform3D(axes,bed.at(site)-axes.y*size*0.13)
    # Use the very same intergrown cubes, bevels and metal as the mine.
    var piece := Piece.new(Pyrite,seed_v,size,pose)
    piece.finish(root,"Pyrite cubes","fern_cubes")
    var batch := piece.facets()
    solids.append_array(batch.positions)
    var best := -INF
    var pin := []
    for i in range(0,batch.positions.size(),3):
        var a := batch.positions[i]
        var b := batch.positions[i+1]
        var c := batch.positions[i+2]
        var n := batch.normals[i]
        var center := (a+b+c)/3.0
        var gain := n.z*0.42 + center.z + (b-a).cross(c-a).length()*2.9
        if gain>best:
            best = gain
            pin = [center,n]
    return pin

func _outside(p: Vector3, _radius: float) -> bool:
    var q := Vector2(p.x,p.y)-site
    var x := q.dot(towards.orthogonal())/size
    var y := q.dot(towards)/size
    return absf(y-bend*x*x+0.12*sin(x*5.0))>width-0.29*absf(x)

func _exposed(p: Vector3) -> bool:
    return Vector2(p.x,p.y).distance_squared_to(site)<size*size

func _druzy(root: Node3D, solids: PackedVector3Array) -> Array:
    var batch := Batch.new()
    var axes := _frame()
    var face := Facets.new(bed.at(site),Basis(axes.x,-axes.z,axes.y),0.72)
    var shape := PackedVector3Array()
    for i in 15:
        var a := TAU*i/15.0
        shape.append(Vector3(cos(a),0.60*sin(a),0.0)*(size*r(0.89,1.09)/face.radius))
    face.add(shape,Vector3.BACK)
    var tiles: Array[Facets] = [face]
    var sugar := Druzy.new(seed_v,batch,tiles,{},SUGAR,_outside,_exposed)
    # Conform each crystal as a rigid unit to the real, folded host.
    # Common druzy emits 6 sides x 4 triangles per grain.
    var peak := -INF
    var pin := sugar.pin
    for start in range(0,batch.positions.size(),72):
        var foot := batch.positions[start+6]
        var q := Vector2(foot.x,foot.y)
        var dz := bed.height(q)-foot.z-0.012
        for i in range(start,mini(start+72,batch.positions.size())):
            batch.positions[i].z += dz
            if batch.normals[i].z>0.45 and batch.positions[i].z>peak:
                peak = batch.positions[i].z
                pin = [batch.positions[i],batch.normals[i]]
    var mat := Grains.material(PackedVector4Array(),Vector3(0.79,0.53,0.30),SUGAR,
        {shine=0.86,bounce=0.32})
    Grains.finish(root,batch,mat)
    solids.append_array(batch.positions)
    return pin

func apply(root: Node3D, mat: ShaderMaterial, solids: PackedVector3Array) -> Array:
    var d := towards*size
    var seat := Vector4(site.x,site.y,d.x,d.y)
    match kind:
        1:
            insect.bind(mat,"insect")
            mat.set_shader_parameter("has_insect",true)
            return [bed.at(insect.frame*Vector2(0.5,0.68)),bed.normal(site)]
        2:
            mat.set_shader_parameter("pocket",seat)
            return _pyrite(root,solids)
        3:
            mat.set_shader_parameter("ink",seat)
            Dendrite.bind(mat,seed_v,{tones=[Dendrite.Tone.MANGANESE,Dendrite.Tone.BLACK],
                habits=[Dendrite.Habit.LACE,Dendrite.Habit.CORAL,Dendrite.Habit.PLUME,Dendrite.Habit.MOSS],
                scale=Vector2(2.07,2.14)})
        4:
            mat.set_shader_parameter("pocket",seat)
            return _druzy(root,solids)
    return [bed.at(site),bed.normal(site)]
