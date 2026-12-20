## Optional CPU hook. Facets are clockwise triangles in root space.
## Include every other solid, even tiny buds, bevels and surface coatings.
extends RefCounted

static var enabled := false
static var crowns := false
static var ground := false

static func publish(root: Node3D, facets: PackedVector3Array, rest: Array) -> void:
    if enabled: root.set_meta("life_geometry",[facets]+rest)

const BLOCK := 96
var vertices := PackedVector3Array()
var boxes: Array[AABB] = []
var top := -INF

func index(parts: Array) -> void:
    for part: PackedVector3Array in parts:
        vertices.append_array(part)
    for i in range(0,vertices.size(),BLOCK):
        var box := AABB(vertices[i],Vector3.ZERO)
        for j in range(i+1,mini(i+BLOCK,vertices.size())):
            box=box.expand(vertices[j])
        boxes.append(box)
        top=maxf(top,box.end.y)

# Prove that the plane at p supports every triangle in a vertical shaft.
# Bounds only reject distant groups. Even a triangle with all three corners
# OUTSIDE the shaft is tested when its projection could cross the shaft.
func clear(p: Vector3, n: Vector3, radius: float) -> bool:
    var d := p.dot(n)+0.000012
    var low := p-Vector3(radius,0,radius)
    var high := p+Vector3(radius,0,radius)
    for i in boxes.size():
        var box := boxes[i]
        if box.end.x<low.x or box.position.x>high.x or box.end.z<low.z or box.position.z>high.z: continue
        if box.get_support(n).dot(n)<=d: continue
        for j in range(i*BLOCK,mini((i+1)*BLOCK,vertices.size()),3):
            var a := vertices[j]
            var b := vertices[j+1]
            var c := vertices[j+2]
            if a.dot(n)<=d and b.dot(n)<=d and c.dot(n)<=d: continue
            if a.x<low.x and b.x<low.x and c.x<low.x: continue
            if a.x>high.x and b.x>high.x and c.x>high.x: continue
            if a.z<low.z and b.z<low.z and c.z<low.z: continue
            if a.z>high.z and b.z>high.z and c.z>high.z: continue
            return false
    return true

func perches(parts: Array, span: float, wings: float, canopy: float) -> Array:
    index(parts)
    var options := []
    var seen := {}
    for i in range(0,parts[0].size(),3):
        var a := vertices[i]
        var b := vertices[i+1]
        var c := vertices[i+2]
        var cross := (c-a).cross(b-a)
        if cross.y<0.00015*span*span: continue
        var n := cross.normalized()
        if n.y<0.38: continue
        # The first corner of a fan is the centre of its flat face.
        # On an ordinary triangle use an interior point instead.
        var p := (a+b+c)/3.0
        if (i>=9 and vertices[i-9]==a) or (i+9<parts[0].size() and vertices[i+9]==a):
            if seen.has(a): continue
            seen[a]=true
            p=a.lerp(p,0.12)
        if p.y<canopy+0.20*wings: continue
        var score := p.y+0.39*p.z+span*(0.23*n.z+0.08*n.y)+sqrt(cross.length())*0.44
        options.append([p,n,score])
    options.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    var found := []
    for option: Array in options:
        var p: Vector3 = option[0]
        var near := false
        for site: Array in found:
            if p.distance_to(site[0])<wings*0.65: near=true
        if near or not clear(p,option[1],1.29*wings): continue
        found.append([p,option[1]])
        if found.size()==4: break
    return found
