## Smaller associates rooted on a visible lip of the same fractured rock.
extends RefCounted

const Group := preload("res://scripts/astra/olivine_group.gd")
const Crystal := preload("res://scripts/astra/olivine_crystal.gd")
const Solid := preload("res://scripts/astra/olivine_solid.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const GROWTH := preload("res://assets/astra/olivine_growth.png")
static var _guest: Shader=load("res://shaders/astra/olivine_guest.gdshader")

var batch := Batch.new()
var group: Group
var r: RandomNumberGenerator
var spinel: bool
var pin := []

func _init(layout: Group) -> void:
    group=layout
    r=group.plan.stream(0x9fe50b)
    spinel=group.plan.guest=="ol_spinel"
    var p := _shelf()
    if spinel: _octahedra(p)
    else: _blades(p)

func _shelf() -> Vector3:
    var bed := group.bed
    var best := -INF
    var found := bed.root_at(0,0.43*bed.size.z)
    var sight := Crystal.VIEW
    var preference := -1.0 if r.randf()<0.5 else 1.0
    for i in 117:
        var x := bed.size.x*r.randf_range(-0.88,0.88)
        var z := bed.size.z*r.randf_range(0.24,0.86)
        var p := bed.root_at(x,z)
        if p.y< -0.75*bed.size.y: continue
        var mid := bed.axes*(p+Vector3.UP*(0.084 if spinel else 0.139))
        var score := 0.31*preference*x+0.38*mid.z-0.64*absf(absf(mid.x)-0.58)
        var nearest := 1.0
        for gem in group.gems:
            var delta := mid-gem.centre
            var length := gem.size.length()
            var close := (delta-sight*minf(delta.dot(sight),0.0)).length()
            if close>length+0.28: continue
            nearest=minf(nearest,delta.length()-length*0.68)
            var o := gem.to_unit(mid+sight*4.0)
            var d := gem.axes.transposed()*(-sight)/gem.size
            if gem.solid.entry(o,d)<4.0:
                score-=4.0
                break
        score+=0.71*clampf(nearest,-0.36,0.22)
        for dir: Vector2 in [Vector2(0,1),Vector2(-1,0),Vector2(1,0)]:
            var diff := bed.height(p.x+dir.x*0.086,p.z+dir.y*0.086)-p.y
            score-=clampf(absf(diff)*0.63,0.0,0.16)
        score+=r.randf_range(-0.10,0.10)
        if score>best:
            best=score
            found=p
    return found

func _octahedra(p: Vector3) -> void:
    var bed := group.bed
    var size := r.randf_range(0.157,0.225)
    var angle := r.randf()*TAU
    for i in r.randi_range(4,9):
        var rad := size if i==0 else size*r.randf_range(0.24,0.67)
        var k := angle+i*2.39+r.randf_range(-0.34,0.34)
        var d := 0.0 if i==0 else (size+rad)*r.randf_range(0.65,1.14)
        var root := bed.root_at(p.x+d*cos(k),p.z+0.69*d*sin(k))
        if i>0 and (root.y< -0.82*bed.size.y or group.covered(bed.axes*root,0.012)): continue
        var center := bed.axes*(root+Vector3.UP*rad*r.randf_range(0.13,0.39))
        var basis := Basis(Vector3.UP,r.randf()*TAU)*Basis(Vector3.RIGHT,r.randf_range(0.11,0.69))
        basis*=Basis(Vector3.BACK,r.randf_range(-0.73,0.74))
        var solid := Solid.new()
        var cut := r.randf_range(1.02,1.27)
        for a: float in [-1.0,1.0]:
            for b: float in [-1.0,1.0]:
                for c: float in [-1.0,1.0]:
                    solid.slice(Vector3(a,b,c),cut)
        _emit(solid,center,basis,Vector3.ONE,rad,cut,Vector2.ZERO,i==0)
        bed.shade(root,rad*1.14)

func _blades(p: Vector3) -> void:
    var bed := group.bed
    var lean := -signf(p.x)*r.randf_range(0.23,0.64)
    var turn := r.randf_range(-0.40,0.35)
    var height := r.randf_range(0.178,0.242)
    var count := r.randi_range(13,25)
    for i in count:
        var d := 0.0 if i==0 else r.randfn(0.0,0.081)
        var root := bed.root_at(p.x+d,p.z+(r.randfn(0.0,0.057) if i else 0.0))
        if i>0 and absf(root.y-p.y)>0.21: continue
        # A slip in the top of the matrix can split off one stray pin.
        # Step back towards the parent until both share the same ledge.
        for j in 3:
            if root.distance_squared_to(p)<0.027 and absf(root.y-p.y)<0.12: break
            var nearer := p.lerp(root,0.64)
            root=bed.root_at(nearer.x,nearer.z)
        if absf(root.y-p.y)>0.14: root=p
        var h := height*(1.0 if i==0 else r.randf_range(0.38,1.02))
        var ratio := r.randf_range(0.135,0.29)
        var size := Vector3(h*ratio,h,h*ratio*r.randf_range(0.31,0.73))
        # A long blade at a free edge grows more steeply than one
        # sheltered at the centre of the spray.
        var edge := smoothstep(0.57,0.87,absf(root.x)/bed.size.x)
        var spread := 1.06-0.29*edge
        var open := clampf(lean-2.75*d+r.randfn(0.0,0.24),-spread,spread)
        var basis := bed.axes*Basis(Vector3.BACK,open)*Basis(Vector3.RIGHT,r.randf_range(-0.19,0.47))
        basis*=Basis(Vector3.UP,turn+r.randf_range(-0.77,0.77))
        var center := bed.axes*root+basis.y*h*r.randf_range(0.44,0.71)
        var solid := Solid.new()
        for a: float in [-1.0,1.0]:
            for b: float in [-1.0,1.0]:
                solid.slice(Vector3(a,0,b),1.69)
            solid.slice(Vector3(0.27*a,1.0,0.14),r.randf_range(0.91,1.24))
        solid.slice(Vector3(-0.21,1,-0.09),1.02)
        _emit(solid,center,basis,size,1.0,0.0,Vector2(size.x,h),i==0)
        bed.shade(root,size.x*1.86)

func _emit(solid: Solid, center: Vector3, basis: Basis, size: Vector3, scale: float,
        cut: float, uv: Vector2, leading: bool) -> void:
    batch.origin=center
    batch.frame=basis
    batch.rotation=basis.get_rotation_quaternion()
    batch.height=cut
    batch.scale=scale
    var seed_a := r.randf()
    var seed_b := r.randf()
    var closest := -INF
    for i in solid.faces.size():
        var loop := solid.faces[i]
        if loop.size()<3: continue
        var n := (solid.planes[i].normal/size).normalized()
        var color := Color(seed_a,seed_b,r.randf(),float(leading))
        for j in range(2,loop.size()):
            batch.local_tri(loop[0]*size,loop[j-1]*size,loop[j]*size,n,color,uv)
        if leading:
            var q := center+basis*(Solid.mean(loop)*size*scale)
            var outward := basis*n
            var score := q.z+q.y*0.67+0.14*outward.dot(Crystal.VIEW)
            if score>closest:
                closest=score
                pin=[q,outward]

func finish(root: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=_guest
    mat.set_shader_parameter("growth",GROWTH)
    mat.set_shader_parameter("bed_inv",group.bed.axes.transposed())
    mat.set_shader_parameter("bed_size",group.bed.size)
    mat.set_shader_parameter("bed_top",group.bed.height_map)
    batch.finish(root,"Spinel" if spinel else "Enstatite",mat,group.plan.guest)
