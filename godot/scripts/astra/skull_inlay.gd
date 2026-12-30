## One indexed patch of a species, repeated at sites of the same size class.
## Bake the poses for the studio bounds and the CPU planting survey. Translucent
## minerals still see local coordinates and axes for their individual rays.
extends RefCounted

const Mineral := preload("res://scripts/astra/skull_mineral.gd")
const Site := Mineral.Site

var points: PackedVector3Array
var normals: PackedVector3Array
var faces: PackedInt32Array
var colours: PackedColorArray
var uv: PackedVector2Array
var uv2: PackedVector2Array
var section: PackedFloat32Array
var optical := false
var material: Material
var low := 0.0
var high := 0.0

var xyz := PackedVector3Array()
var ns := PackedVector3Array()
var ix := PackedInt32Array()
var tint := PackedColorArray()
var coords := PackedVector2Array()
var film := PackedVector2Array()
var cuts := PackedFloat32Array()
var local := PackedVector4Array()
var spins := PackedVector4Array()

func _init(p: PackedVector3Array, n: PackedVector3Array, index: PackedInt32Array, mat: Material) -> void:
    points=p
    normals=n
    faces=index
    material=mat

# Both the opal and amber grids have a vertex on either end of the Y axis.
# Place the actual heel, not the corner of the bounding box, inside bone.
func measure() -> void:
    for p in points:
        if p.x*p.x+p.z*p.z>0.000001: continue
        low=minf(low,p.y)
        high=maxf(high,p.y)
    assert(low<0 and high>0)

func rise(foot: Vector3, axes: Basis, width: float, depth: float, h: float, sink: float) -> Transform3D:
    var along := (h+sink)/(high-low)
    return Transform3D(axes.scaled_local(Vector3(width,along,depth)),foot-axes.y*(sink+low*along))

func stamp(t: Transform3D, s: Site=null, goal := Vector3.ZERO) -> void:
    var start := xyz.size()
    var verts := t*points
    var transform_n := Transform3D(t.basis.inverse().transposed(),Vector3.ZERO)
    var directions := transform_n*normals
    var best := -INF
    var pin := s!=null and s.main
    for i in directions.size():
        var n := directions[i].normalized()
        directions[i]=n
        if not pin or n.length_squared()<0.5: continue
        var offset := verts[i]-goal
        var score := offset.dot(Mineral.VIEW)*0.56-0.85*offset.length()+0.61*s.r*n.dot(Mineral.VIEW)
        if score>best:
            best=score
            s.hit=[verts[i],n]
    xyz.append_array(verts)
    ns.append_array(directions)
    for i in faces: ix.append(start+i)
    tint.append_array(colours)
    coords.append_array(uv)
    film.append_array(uv2)
    cuts.append_array(section)
    if optical:
        var q := t.basis.orthonormalized().get_rotation_quaternion()
        var rotation := Vector4(q.x,q.y,q.z,q.w)
        for p in points:
            local.append(Vector4(p.x,p.y,p.z,1.0))
            spins.append(rotation)

func finish(root: Node3D, label: String) -> float:
    if ix.is_empty(): return 0.0
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=xyz
    arrays[Mesh.ARRAY_NORMAL]=ns
    arrays[Mesh.ARRAY_INDEX]=ix
    if not tint.is_empty(): arrays[Mesh.ARRAY_COLOR]=tint
    if not coords.is_empty(): arrays[Mesh.ARRAY_TEX_UV]=coords
    if not film.is_empty(): arrays[Mesh.ARRAY_TEX_UV2]=film
    var flags := 0
    if optical:
        flags=Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
        flags|=Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
        arrays[Mesh.ARRAY_CUSTOM0]=local.to_byte_array().to_float32_array()
        arrays[Mesh.ARRAY_CUSTOM1]=spins.to_byte_array().to_float32_array()
    elif not cuts.is_empty():
        flags=Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
        arrays[Mesh.ARRAY_CUSTOM0]=cuts
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
    mesh.surface_set_material(0,material)
    var node := MeshInstance3D.new()
    node.mesh=mesh
    node.name=label
    node.set_meta("crystal",true)
    root.add_child(node)
    var survey := PackedVector3Array()
    survey.resize(ix.size())
    for i in ix.size(): survey[i]=xyz[ix[i]]
    if root.has_meta("survey_crystals"): root.get_meta("survey_crystals").append(survey)
    var six := 0.0
    for i in range(0,survey.size(),3):
        six+=survey[i].dot(survey[i+1].cross(survey[i+2]))
    return absf(six)/6.0
