## Optional CPU hook. Facets are clockwise triangles in root space.
## Include every other solid, even tiny buds, bevels and surface coatings.
extends RefCounted

# The card calls grow_rolled *after* building the first stone. Preserve
# its survey too. Explicit test packs can still opt out of individual maps.
static var enabled := true
static var crowns := true
static var ground := true
static var prefetch := Callable()

static func publish(root: Node3D, facets: PackedVector3Array, rest: Array) -> void:
    if enabled or crowns: root.set_meta("life_geometry",[facets]+rest)

# Optional narrow phase for species with a known rim. Each array in
# life_geometry except the rock is a solid or a soup of small solids.
# Keyed batches have a body id per vertex, so a gap between two crystals
# stays a gap. The generator gets oriented boxes in its usual format.
class Field:
    var measured_base := false
    var shelves := false
    var flower_limit := 0
    var rim := PackedVector2Array()
    var blockers := []
    # The gold batch contains thousands of small patches in growth order.
    # Skip a whole group when its union cannot reach a candidate crown.
    const GROUP := 32
    var groups: Array[Rect2] = []
    var bounds: Array[Rect2] = []
    var outlines: Array[PackedVector2Array] = []
    var peaks := PackedFloat32Array()
    var low_outlines := {}
    var raised := {}
    var ceiling := INF
    var chart := Basis.IDENTITY

    # The low bed can grow under a high overhang. Intersect every
    # crossing edge with its maximum height before taking the outline.
    func solid(points: PackedVector2Array, peak: float, vertices: PackedVector3Array, end: int) -> void:
        var index := bounds.size()
        add(points,peak)
        if chart!=Basis.IDENTITY and bounds.size()!=index:
            var sheet := PackedVector2Array()
            for i in range(end-points.size(),end):
                var p := vertices[i]
                sheet.append(Vector2(p.x,p.dot(chart.z)))
            low_outlines[index]=Geometry2D.convex_hull(sheet)
            return
        if peak<=ceiling or bounds.size()==index: return
        var below := PackedVector2Array()
        for i in range(end-points.size(),end,3):
            var a := vertices[i+2]
            for j in 3:
                var b := vertices[i+j]
                if b.y<=ceiling: below.append(Vector2(b.x,b.z))
                if (b.y<=ceiling)!=(a.y<=ceiling):
                    var q := a.lerp(b,(ceiling-a.y)/(b.y-a.y))
                    below.append(Vector2(q.x,q.z))
                a=b
        if below.is_empty(): low_outlines[index]=below
        elif below.size()>=3:
            var outline := Geometry2D.convex_hull(below)
            if outline.size()>=4: low_outlines[index]=outline

    func add(points: PackedVector2Array, peak := INF) -> void:
        var hull := Geometry2D.convex_hull(points)
        if hull.size()<4: return
        var box := Rect2(hull[0],Vector2.ZERO)
        for p in hull: box=box.expand(p)
        if bounds.size()%GROUP==0: groups.append(box)
        else: groups[-1]=groups[-1].merge(box)
        bounds.append(box)
        outlines.append(hull)
        peaks.append(peak)

    func collect(root: Node3D) -> void:
        if not root.has_meta("life_field"): return
        var data: Dictionary = root.get_meta("life_field")
        root.remove_meta("life_field")
        if data.has("outlines"):
            for poly: PackedVector2Array in data.outlines: add(poly)
            return
        measured_base=data.get("measured_base",false)
        shelves=data.get("shelves",false)
        flower_limit=data.get("flower_limit",0)
        rim=data.rim
        blockers=data.boxes
        var parts: Array = root.get_meta("life_geometry")
        for i in parts.size():
            if i==1: continue
            var vertices: PackedVector3Array = parts[i]
            var ids: PackedVector2Array = data.keys_by_part.get(i,PackedVector2Array())
            var points := PackedVector2Array()
            var peak := -INF
            for k in range(0,vertices.size(),3):
                # A batch boundary need not coincide with a grain boundary.
                # Never wrap distant grains in one giant convex obstacle.
                var split := false
                if k:
                    if not ids.is_empty() and ids[k].x!=ids[k-1].x: split=true
                    elif ids.is_empty() or ids[k].x<0:
                        split=points.size()>=36 or vertices[k].distance_squared_to(vertices[k-1])>0.04
                if split:
                    solid(points,peak,vertices,k)
                    points.clear()
                    peak=-INF
                for j in 3:
                    var v := vertices[k+j]
                    points.append(Vector2(v.x,v.z))
                    peak=maxf(peak,v.y)
            if not points.is_empty(): solid(points,peak,vertices,vertices.size())
        var slot: Dictionary = root.get_meta("companion_slot",{})
        if not slot.is_empty():
            var disk := PackedVector2Array()
            for j in 32:
                disk.append(Vector2(slot.pos.x,slot.pos.z)+Vector2.from_angle(j*TAU/32)*slot.size*1.006)
            add(disk)

    # Only the root must fit on the ledge. The entire plant, including
    # every overhanging leaf, still has to clear solids and the guest slot.
    func fits(hull: PackedVector2Array, root: Vector3, local: PackedVector3Array, factor: float) -> bool:
        var box := Rect2(Vector2(root.x,root.z),Vector2.ZERO)
        for p in hull: box=box.expand(p)
        var top := -INF
        for k in groups.size():
            if not box.intersects(groups[k]): continue
            for i in range(k*GROUP,mini((k+1)*GROUP,bounds.size())):
                if not box.intersects(bounds[i]): continue
                if raised.has(i):
                    if top==-INF:
                        for v in local: top=maxf(top,root.y+v.y*factor)
                    if top+0.002<raised[i]: continue
                if not Geometry2D.intersect_polygons(hull,outlines[i]).is_empty():
                    if not above(i,root,local,factor): return false
        return true

    func above(i: int, root: Vector3, local: PackedVector3Array, factor: float) -> bool:
        var h := (peaks[i]-root.y)/factor
        if is_inf(h): return false
        var q := Vector2(root.x,root.z)
        var poly := outlines[i]
        var dir := (bounds[i].get_center()-q).normalized()
        var edge := INF
        for p in poly: edge=minf(edge,(p-q).dot(dir)/factor)
        for slope: float in [0.45,1.1,2.4,6.0]:
            var n := Vector3(dir.x,-slope,dir.y)
            var support := edge-slope*h
            var free := true
            for v in local:
                if n.dot(v)>=support-0.002:
                    free=false
                    break
            if free: return true
        return false

# Conservative mask in the bed plane. Fill the full interval swept by
# each convex outline in each row, including thin slivers between samples.
class Mask:
    const SIDE := 160
    var origin: Vector2
    var scale_v: float
    var ceiling: float
    var axis: Vector3
    var reserved: Array[Rect2] = []
    var occupied := PackedByteArray()

    func _init(field: Field, middle: Vector3, width: float) -> void:
        axis=field.chart.z
        origin=Vector2(middle.x,middle.dot(axis))-Vector2.ONE*width*0.65
        scale_v=SIDE/(1.30*width)
        ceiling=field.ceiling
        occupied.resize(SIDE*SIDE)
        for i in field.bounds.size():
            # Keep the guest slot, moving beads and growing crystals
            # in their original vertical columns, even on a tilted bed.
            if axis!=Vector3.BACK and not field.low_outlines.has(i):
                reserved.append(field.bounds[i])
                continue
            var poly: PackedVector2Array = field.low_outlines.get(i,field.outlines[i])
            if poly.is_empty(): continue
            var box := field.bounds[i]
            if field.low_outlines.has(i):
                box=Rect2(poly[0],Vector2.ZERO)
                for p in poly: box=box.expand(p)
            var lo := (box.position-origin)*scale_v
            var hi := (box.end-origin)*scale_v
            if hi.x<0 or hi.y<0 or lo.x>=SIDE or lo.y>=SIDE: continue
            for y in range(maxi(0,floori(lo.y)),mini(SIDE,floori(hi.y)+1)):
                var left := lo.x
                var right := hi.x
                if hi.x-lo.x>2 and hi.y-lo.y>2:
                    left=INF
                    right=-INF
                    var a := (poly[0]-origin)*scale_v
                    for j in range(1,poly.size()):
                        var b := (poly[j]-origin)*scale_v
                        if maxf(a.y,b.y)>=y and minf(a.y,b.y)<=y+1:
                            var u := a.x
                            var v := b.x
                            if absf(b.y-a.y)>0.00001:
                                var slope := (b.x-a.x)/(b.y-a.y)
                                u=a.x+slope*(clampf(a.y,y,y+1)-a.y)
                                v=b.x+slope*(clampf(b.y,y,y+1)-b.y)
                            left=minf(left,minf(u,v))
                            right=maxf(right,maxf(u,v))
                        a=b
                if right<left: continue
                for x in range(maxi(0,floori(left)),mini(SIDE,floori(right)+1)):
                    occupied[y*SIDE+x]=1

    func clear(low: Vector3, high: Vector3) -> bool:
        if high.y>=ceiling: return false
        for box in reserved:
            if low.x<=box.end.x and high.x>=box.position.x and low.z<=box.end.y and high.z>=box.position.y:
                return false
        var a := (Vector2(low.x,low.z*axis.z+high.y*axis.y)-origin)*scale_v
        var b := (Vector2(high.x,high.z*axis.z+low.y*axis.y)-origin)*scale_v
        if a.x<0 or a.y<0 or b.x>=SIDE or b.y>=SIDE: return false
        for y in range(int(a.y),int(b.y)+1):
            for x in range(int(a.x),int(b.x)+1):
                if occupied[y*SIDE+x]: return false
        return true

const BLOCK := 96
var vertices := PackedVector3Array()
var boxes: Array[AABB] = []
var top := -INF
var plants: Array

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
func clear(p: Vector3, n: Vector3, radius: float, own := -1) -> bool:
    var d := p.dot(n)+0.000012
    var q := Vector2(p.x,p.z)
    var r2 := radius*radius
    var low := p-Vector3(radius,0,radius)
    var high := p+Vector3(radius,0,radius)
    for k in plants.size():
        if k==own: continue
        var item: AABB = plants[k]
        if item.end.x<low.x or item.position.x>high.x or item.end.z<low.z or item.position.z>high.z: continue
        var closest := p.clamp(item.position,item.end)
        if Vector2(closest.x,closest.z).distance_squared_to(q)>r2: continue
        if item.get_support(n).dot(n)>d: return false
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
            var u := Vector2(a.x,a.z)
            var v := Vector2(b.x,b.z)
            var w := Vector2(c.x,c.z)
            if Geometry2D.is_point_in_polygon(q,PackedVector2Array([u,v,w])): return false
            if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,u,v))<=r2: return false
            if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,v,w))<=r2: return false
            if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,w,u))<=r2: return false
    return true

# A supporting plane at an exposed ridge vertex can tilt outwards, so
# the approach need not pass between the crystals above the centre.
func support(first: int, last: int, n: Vector3) -> Vector3:
    var p := vertices[first]
    var best := p.dot(n)
    for k in range(first/BLOCK,ceili(float(last)/BLOCK)):
        if boxes[k].get_support(n).dot(n)<=best: continue
        for j in range(maxi(first,k*BLOCK),mini(last,(k+1)*BLOCK)):
            var d := vertices[j].dot(n)
            if d>best:
                p=vertices[j]
                best=d
    return p

func separate(found: Array, p: Vector3, wings: float) -> bool:
    for site: Array in found:
        if p.distance_to(site[0])<wings*0.65: return false
    return true

func perches(parts: Array, span: float, wings: float, tips: Array, obstacles: Array, bone := false) -> Array:
    index(parts)
    plants=obstacles
    for box: AABB in plants: top=maxf(top,box.end.y)
    var radius := 1.21*wings
    var green := []
    # Try the scarce low cushions before filling the circuit with flowers.
    tips.sort_custom(func(a: Array,b: Array) -> bool:
        if (a[2]=="moss")!=(b[2]=="moss"): return a[2]=="moss"
        return a[0].z>b[0].z)
    for tip: Array in tips:
        if not separate(green,tip[0],wings): continue
        var tilt := Vector2(tip[1].x,tip[1].z).length()
        if clear(tip[0],tip[1],wings*(0.88+0.34*tilt),tip[3]):
            green.append(tip.slice(0,3))
            if green.size()==3: break
    var rock := []
    if parts.size()>1 and not parts[1].is_empty():
        var first: int = parts[0].size()
        var last: int = first+parts[1].size()
        for i in 40:
            var az := (1 if i%2 else -1)*ceili((i%20)*0.5)*TAU/20.0
            var n := Vector3(sin(az),0.86 if i<20 else 0.46,cos(az)).normalized()
            var p := support(first,last,n)
            if not separate(rock,p,wings): continue
            if clear(p,n,radius):
                rock.append([p,n,"rock"])
                if rock.size()==3: break
    var found := []
    for i in maxi(rock.size(),green.size()):
        if i<green.size(): found.append(green[i])
        if i<rock.size(): found.append(rock[i])
    # For skulls the first surface is the cranium. Keep all other
    # triangles in the clearance test, without offering crystal seats.
    if bone:
        var seats := 0
        for i in 80:
            if i>=48 and not found.is_empty(): break
            var az := (1 if i%2 else -1)*ceili((i%16)*0.5)*TAU/16
            if i>=48: az+=TAU/32
            var n := Vector3(sin(az),[0.84,0.44,1.66,0.19,0.74][i/16],cos(az)).normalized()
            var p := support(0,parts[0].size(),n)
            if separate(found,p,wings) and clear(p,n,radius):
                found.append([p,n,"bone"])
                seats+=1
                if seats==3: break
        return found
    # Visit a crystal once per circuit, even when the rock has only one
    # exposed ledge. Alternate rock and plants before returning to the peak.
    if not found.is_empty():
        var distinct := found.size()
        while found.size()<4: found.append(found[found.size()%distinct])
    var want := 4 if found.is_empty() else found.size()+1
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
        var score := p.y+0.39*p.z+span*(0.23*n.z+0.08*n.y)+sqrt(cross.length())*0.44
        options.append([p,n,score])
    options.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    # A geode can have thousands of inward-facing facets. Prefer the
    # best exposed faces, then use the ridge fallback below if needed.
    for option: Array in options.slice(0,192):
        var p: Vector3 = option[0]
        if not separate(found,p,wings) or not clear(p,option[1],radius): continue
        found.append([p,option[1],"crystal"])
        if found.size()==want: break
    # A thin wire or a geode rim may have no sufficiently large flat
    # facet. As for rock ridges, test the actual support vertex instead.
    if found.is_empty() and not parts[0].is_empty():
        for i in 12:
            var az := TAU*i/12.0
            var n := Vector3(sin(az),1.25,cos(az)).normalized()
            var p := support(0,parts[0].size(),n)
            if separate(found,p,wings) and clear(p,n,radius):
                found.append([p,n,"crystal"])
                if found.size()==3: break
    return found
