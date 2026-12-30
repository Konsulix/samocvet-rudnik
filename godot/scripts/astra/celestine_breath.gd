## One prism under tension. Leave the two ends of the parent in contact
## and bow the cleavage sheets apart between them. One flank stays rigid.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/celestine_prism.gd")
const Hull := Prism.Hull
const SECTIONS := 36
const MAX_LEAVES := 5

var main: Prism
var leaves := PackedVector4Array() # resting x interval, maximum displacement in xz
var spans := PackedVector2Array()
var middle: float
var radius: float
var bank: float
var seam: float

func _init(parent: Prism, rng: RandomNumberGenerator, side: float) -> void:
    main = parent
    # Stay below the tip and above the foot, even under a steep chip.
    # Throughout this interval the only active faces run parallel to Y.
    var lo := -main.h
    var hi := main.h
    for i in main.hull.faces.size():
        var n := main.hull.normals[i]
        if absf(n.y)<0.00001: continue
        var rim := main.t*(0.14+0.28*main.tint.r)
        var span := main.hull.faces[i][0].dot(n)-absf(n.x)-main.t*absf(n.z)+rim*minf(absf(n.x),absf(n.z))
        if n.y>0: hi = minf(hi,span/n.y)
        else: lo = maxf(lo,span/n.y)
    lo *= rng.randf_range(0.88,0.99)
    hi *= rng.randf_range(0.92,0.995)
    middle = 0.5*(hi+lo)
    radius = 0.5*(hi-lo)
    var start := rng.randf_range(-0.23,0.12)
    bank = side
    seam = side*start
    var count := rng.randi_range(2,4)
    var aperture := rng.randf_range(1.18,1.62)
    var upper := rng.randf_range(0.08,0.31)
    var lower := rng.randf_range(0.11,0.36)
    leaves.append(Vector4(minf(-side,side*start),maxf(-side,side*start),0,0))
    spans.append(Vector2(middle,radius))
    for i in count:
        var age := float(i+1)/count
        var shift := side*aperture*(age+rng.randf_range(-0.16,0.16)/count)
        var depth := rng.randf_range(-0.37,0.38)
        var end := start+(1.0-start)/(count-i)*rng.randf_range(0.73,1.32)
        if i==count-1: end = 1.0
        leaves.append(Vector4(minf(side*start,side*end),maxf(side*start,side*end),shift,depth))
        var bottom := lo*(1.0-lower*(1.0-age))
        var top := hi*(1.0-upper*(1.0-age))
        spans.append(Vector2(0.5*(top+bottom),0.5*(top-bottom)))
        start = end

func pin(u: float) -> Array:
    var x := seam-bank*(0.47 if u>0.5 else 0.098)
    var p := main.point(Vector3(x,middle+u*radius,main.t))
    return [[p,main.axes.z]]

# Younger crystals grow out of the fixed lip, into the slit. Both the
# foot and a short part of every stem stay inside the unstrained table.
func lining(rng: RandomNumberGenerator, batch: Batch) -> void:
    for band in [1.0,-1.0]:
        var mass := rng.randf_range(0.49,0.71)
        var lean := rng.randf_range(0.87,1.56)
        var reach := rng.randf_range(0.047,0.081)
        for i in rng.randi_range(27,39):
            var u := rng.randf_range(-1,1)
            var size := reach*(1.0-0.67*absf(u))*rng.randf_range(0.33,1.08)
            var length := size*rng.randf_range(2.16,3.8)
            var p := Vector3(seam-bank*0.62*size,middle+band*radius*(mass+u*0.217),
                    main.t-size*rng.randf_range(0.23,1.37))
            var y := Vector3(bank,-band*(lean+u*0.77),rng.randf_range(0.21,1.27)).normalized()
            var x := y.cross(Vector3.BACK).normalized()
            var frame := Basis(x,y,x.cross(y))*Basis(Vector3.UP,rng.randf_range(-0.55,0.57))
            var point := main.point(p+y*(length*0.41))
            var young := Prism.new(rng,Prism.DETAILED,point,main.axes*frame,size*main.width,
                    rng.randf_range(0.48,0.86),length*main.width,main.tint.g,main.tint.b)
            young.emit(batch)

func configure(material: ShaderMaterial) -> void:
    var slots := leaves.duplicate()
    slots.resize(MAX_LEAVES)
    material.set_shader_parameter("sheets",slots)
    var arcs := PackedVector2Array()
    for span in spans: arcs.append(Vector2(span.x,1.0/span.y))
    arcs.resize(MAX_LEAVES)
    material.set_shader_parameter("spans",arcs)

func emit(mesh: Batch) -> void:
    mesh.origin = main.centre
    mesh.frame = main.axes
    mesh.rotation = main.axes.get_rotation_quaternion()
    mesh.scale = main.width
    mesh.height = main.h
    var uv := Vector2(main.width,main.t)
    var habit := Vector2(main.slope,main.table)
    for i in leaves.size():
        var leaf := leaves[i]
        var hull := Hull.new(Vector3.ONE)
        hull.faces = main.hull.faces.duplicate()
        hull.normals = main.hull.normals.duplicate()
        if leaf.x > -1: hull.clip(Vector3.LEFT,-leaf.x)
        if leaf.y < 1: hull.clip(Vector3.RIGHT,leaf.y)
        # Bevel around the interior of this cut, not the old prism axis.
        var centre := Vector3.RIGHT*(leaf.x+leaf.y)*0.5
        for face in hull.faces:
            for j in face.size(): face[j] -= centre
        var tint := main.tint
        tint.a = (Prism.DETAILED+1+i)/255.0
        var local := Batch.new()
        local.origin = centre
        hull.emit(local,tint,uv,habit,0.009+0.014*tint.b)
        var start := mesh.positions.size()
        for j in range(0,local.positions.size(),3):
            var tri := local.positions.slice(j,j+3)
            if i==0: mesh.local_tri(tri[0],tri[1],tri[2],local.normals[j],tint,uv)
            else: _slice(mesh,tri,local.normals[j],tint,uv,spans[i])
        # CPU bounds enclose the largest inhalation. The optical attribute
        # keeps the original unstrained coordinates for the vertex shader.
        var offset := main.axes*Vector3(leaf.z,0,leaf.w)*main.width
        for j in range(start,mesh.positions.size()):
            var u := (mesh.optical[4*j+1]-spans[i].x)/spans[i].y
            mesh.positions[j] += offset*maxf(0.0,1.0-u*u)
            mesh.film.append(habit)

# All triangles, including the bevels, share the exact same section
# heights. Otherwise the long edges would pull apart when they curve.
func _slice(mesh: Batch, tri: PackedVector3Array, n: Vector3, tint: Color, uv: Vector2, span: Vector2) -> void:
    var low := minf(tri[0].y,minf(tri[1].y,tri[2].y))
    var high := maxf(tri[0].y,maxf(tri[1].y,tri[2].y))
    var step := 2.0*span.y/SECTIONS
    var first := maxi(0,floori((low-span.x+span.y)/step)+1)
    for k in range(first,SECTIONS+1):
        var level := span.x-span.y+k*step
        if level>=high: break
        var lower := PackedVector3Array()
        var upper := PackedVector3Array()
        var a := tri[-1]
        for b in tri:
            if (a.y<level and b.y>level) or (a.y>level and b.y<level):
                var p := a.lerp(b,(level-a.y)/(b.y-a.y))
                p.y = level
                lower.append(p)
                upper.append(p)
            if b.y<=level: lower.append(b)
            if b.y>=level: upper.append(b)
            a = b
        for j in range(2,lower.size()):
            mesh.local_tri(lower[0],lower[j-1],lower[j],n,tint,uv)
        tri = upper
    for j in range(2,tri.size()):
        mesh.local_tri(tri[0],tri[j-1],tri[j],n,tint,uv)
