## Pegmatite. The top used by the roots, the optical height map and the
## exposed lip all come from the same triangles. Units are specimen space.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/aquamarine_roll.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SURFACE := preload("res://shaders/astra/aquamarine_bed.gdshader")
const SIDES := 84
const TOP := 16
const SOLE := 9
const SCALE := 128.0
const RES := 112
const ROCK := ["graphic_granite","iron_pegmatite","albite"]
const FRESH := [Vector3(0.052,0.045,0.041),Vector3(0.124,0.083,0.072),Vector3(0.284,0.261,0.214)]
const RIND := [Vector3(0.141,0.123,0.098),Vector3(0.238,0.144,0.071),Vector3(0.142,0.096,0.067)]
const FELDSPAR := [Vector3(0.36,0.33,0.28),Vector3(0.44,0.31,0.20),Vector3(0.53,0.51,0.46)]
const STONE := preload("res://assets/textures/rock_04/rock_04_diff_1k.jpg")
const RELIEF := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const FIELD := preload("res://assets/astra/inclusions.png")

var rock := Batch.new()
var plates := Batch.new()
var extent: Vector2
var dip: Vector2
var lip := PackedVector3Array()
var outline := PackedVector2Array()
var cap := TriangleMesh.new()
var top_count: int
var pigment: Vector3
var crust: Vector3
var cleave: Vector3
var fabric: Vector4
var shift: float
var relief_map: ImageTexture
var thickness: float
var _rng: RandomNumberGenerator
var _grain := FastNoiseLite.new()
var _joints := PackedVector3Array()
var _shadow := PackedFloat32Array()
var _spine: Vector2
var _rise: float
var _pinch: float
var _break: float

func _init(sd: int, recipe: Roll) -> void:
    _rng=Roll.stream(sd,0x697abf)
    _grain.seed=sd ^ 0x17a991
    _grain.frequency=2.76
    _grain.fractal_octaves=3
    _grain.fractal_gain=0.46
    var fracture:=Roll.stream(sd,0x195621)
    _spine=Vector2(fracture.randf_range(0.45,0.95)*recipe.hand,fracture.randf_range(-0.88,0.035)).normalized()
    _rise=fracture.randf_range(0.039,0.36)
    _pinch=fracture.randf_range(0.01,0.31)
    _break=fracture.randf_range(0.07,0.41)
    if recipe.form==Roll.Form.TRAVERSE:
        _spine.x*=-1.0
        _rise=0.31
    shift=_f(0.0,6.0)
    var scale_v: float = {"compact":0.83,"medium":1.045,"wide":1.245}[recipe.share.kind]
    if recipe.form in [Roll.Form.BANK,Roll.Form.TRAVERSE,Roll.Form.FAN]: scale_v*=1.087
    elif recipe.form==Roll.Form.TABLE: scale_v*=1.265
    elif recipe.form==Roll.Form.WELL: scale_v*=1.135
    extent=Vector2(scale_v*_f(1.02,1.19),scale_v*_f(0.70,0.90))
    dip=Vector2(_f(-0.171,0.171),_f(-0.36,-0.11))
    thickness=_f(0.308,0.565)+0.067*scale_v
    var joint:=_f(-1.28,1.28)
    fabric=Vector4(sin(joint)*0.82,_f(0.54,1.03),cos(joint)*0.65,_f(-0.23,0.22))
    pigment=FRESH[recipe.matrix]*_f(0.81,1.15)
    crust=RIND[recipe.matrix]*_f(0.79,1.12)
    cleave=FELDSPAR[recipe.matrix]
    var count:=_rng.randi_range(7,11)
    for i in count:
        var n:=Vector2.from_angle(shift+i*TAU/count+_f(-0.16,0.16))
        _joints.append(Vector3(n.x,n.y,_f(0.75,1.02)))
    _shell()
    _shadow.resize(RES*RES)

func _f(a: float,b: float) -> float:
    return _rng.randf_range(a,b)

func _plateau(q: Vector2) -> float:
    var g:=_grain.get_noise_2dv(q)
    var line:=fabric.x*q.x+fabric.z*q.y+fabric.w+0.067*g
    var ledge:=0.073*smoothstep(-0.031,0.041,line)+0.044*smoothstep(0.15,0.172,line)
    var trough:=1.0-smoothstep(0.002,0.107,absf(line+0.27))
    var v:=q.y*0.88-q.x*0.46+0.12
    var rise:=minf(0.105,absf(v)*0.18)
    var erosion:=0.041*_grain.get_noise_2dv(q*4.68)
    var run:=(q/extent).dot(_spine)
    var scarp:=_rise*smoothstep(0.24,0.79,run+0.125*g)
    var bevel:=0.084*smoothstep(0.66,1.08,(q/extent).length())
    return q.dot(dip)+0.141*g+ledge+rise+erosion+scarp-bevel-0.093*trough-0.095

func _shell() -> void:
    # Each side of the silhouette follows a joint rather than a circle.
    var rim := PackedVector2Array()
    var roots := PackedVector2Array()
    var lower := PackedVector3Array()
    var skew:=Vector2(_f(-0.22,0.22),_f(-0.12,0.12))
    var knife:=Vector2.from_angle(_f(0.0,TAU))
    var bite:=_f(0.43,0.68)
    var pitch:=Vector2(_f(-0.18,0.18),_f(-0.21,0.12))
    for i in SIDES:
        var d:=Vector2.from_angle(TAU*(i+_f(-0.19,0.19))/SIDES)
        var r:=1.25
        for plane in _joints:
            r=minf(r,plane.z/maxf(0.01,d.dot(Vector2(plane.x,plane.y))))
        var fracture:=_grain.get_noise_2dv(d*0.93)
        var cut:=maxf(0,0.85-absf(d.dot(_spine)+_break)*4.1)
        r+=0.104*fracture+_f(-0.026,0.026)-_pinch*cut
        r=maxf(0.516,r)
        var q:=d*r*extent
        rim.append(q)
        var depth:=clampf(0.88-1.11*maxf(0,d.dot(knife)-bite)+0.21*fracture,0.31,0.99)
        var heel:=q*depth
        roots.append(heel)
        var y:=-thickness+pitch.dot(heel)+0.16*fracture+0.076*absf(heel.x)
        lower.append(Vector3(heel.x,y+dip.dot(heel)*0.63,heel.y))
    var prev:=PackedVector3Array()
    var center:=Vector3(0,_plateau(Vector2.ZERO),0)
    for j in range(1,TOP+1):
        var ring:=PackedVector3Array()
        for i in SIDES:
            var u:=(j+(_f(-0.31,0.31) if j<TOP else 0.0))/TOP
            var q:=rim[i]*u
            var y:=_plateau(q)
            if j==TOP: y-=_f(0.012,0.073)
            ring.append(Vector3(q.x,y,q.y))
        _join(prev,ring,center,Vector3.UP)
        prev=ring
    lip=prev
    outline=rim
    top_count=rock.positions.size()
    cap.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock.positions)
    for i in SIDES: lower[i].y=minf(lower[i].y,lip[i].y-0.18)
    # A shoulder, a ragged rind and a shear to the broken back.
    for j in range(1,10):
        var ring:=PackedVector3Array()
        for i in SIDES:
            var s:=(j+(_f(-0.28,0.28) if j<9 else 0.0))/9.0
            var p:=lip[i].lerp(lower[i],s)
            var across:=rim[i].normalized()
            var bite_v:=_grain.get_noise_3dv(p*1.6)
            var angle:=minf(s*5.0,1.0-s)
            var cut:=maxf(0.0,rim[i].dot(knife)-0.25)
            var r:=(0.06+0.093*bite_v+0.081*cut+_f(-0.018,0.018))*angle
            var q:=across*r+skew*(s*(1.0-s))
            p+=Vector3(q.x,0,q.y)
            ring.append(p if j<9 else lower[i])
        _join(prev,ring,Vector3.ZERO,Vector3.ZERO)
        prev=ring
    prev=PackedVector3Array()
    center=Vector3(0,-thickness-0.177,0)
    for j in range(1,SOLE+1):
        var ring:=PackedVector3Array()
        for i in SIDES:
            if j==SOLE:
                ring.append(lower[i])
                continue
            var s:=(j+_f(-0.27,0.27))/SOLE
            var p:=center.lerp(lower[i],s)
            var q:=roots[i]*s
            var split:=q.dot(knife)+0.097*_grain.get_noise_2dv(q)
            p.y+=(0.16*_grain.get_noise_3dv(p)-0.09*smoothstep(-0.079,0.01,split))*minf(s*4.0,1.0-s)*1.46
            ring.append(p)
        _join(prev,ring,center,Vector3.DOWN)
        prev=ring

func _join(prev: PackedVector3Array, ring: PackedVector3Array, hub: Vector3, n: Vector3) -> void:
    for i in ring.size():
        var outward:=n
        var shade:=Color(0.0,0.0,0.0,0.46+0.39*_grain.get_noise_3dv(ring[i]*2.2))
        if prev.is_empty():
            rock.triangle(hub,ring[i-1],ring[i],outward,shade)
        else:
            if n==Vector3.ZERO:
                # Undercuts can point back towards the middle. Preserve
                # the oriented boundary even on their returning faces.
                outward=(ring[i]-prev[i-1]).cross(ring[i-1]-prev[i-1])
            rock.triangle(prev[i-1],ring[i-1],ring[i],outward,shade)
            if n==Vector3.ZERO:
                outward=(prev[i]-prev[i-1]).cross(ring[i]-prev[i-1])
            rock.triangle(prev[i-1],ring[i],prev[i],outward,shade)

func hit(q: Vector2) -> Dictionary:
    var p:=Vector3(q.x,0,q.y)*SCALE
    return cap.intersect_segment(p+Vector3.UP*2.0*SCALE,p-Vector3.UP*2.0*SCALE)

func point(q: Vector2) -> Vector3:
    var row:=hit(q)
    return row.position/SCALE if not row.is_empty() else Vector3.INF

# The plane a crystal's foot is cut along: level with the ground there, under the lowest of it round the foot.
func footing(foot: Vector3, r: float) -> Plane:
    var up:=Vector3(-dip.x,1.0,-dip.y).normalized()
    var low:=INF
    for k in 25:
        var u:=Vector2.ZERO if k==0 else Vector2.from_angle(k*TAU/12.0)*r*(1.05 if k>12 else 0.6)
        var p:=point(Vector2(foot.x,foot.z)+u)
        if p!=Vector3.INF: low=minf(low,up.dot(p))
    if low==INF: return Plane()
    return Plane(-up,-(low-0.05))

# The rock under that foot pushed down where it was too thin to hide it. The rim and the upper face stay.
func close_under(foot: Vector3, r: float, ground: Plane) -> void:
    if ground.normal==Vector3.ZERO: return
    var held:={}
    for p in lip: held[p]=true
    for i in range(top_count,rock.positions.size()):
        var p:=rock.positions[i]
        if held.has(p): continue
        var k:=1.0-smoothstep(1.0,1.75,Vector2(p.x-foot.x,p.z-foot.z).length()/r)
        var over:=0.10-ground.distance_to(p)   # (beyond the plane is down)
        if k>0.0 and over>0.0: rock.positions[i]=p-Vector3.UP*over*k
    for i in range(top_count-top_count%3,rock.positions.size(),3):
        var n:=(rock.positions[i+2]-rock.positions[i]).cross(rock.positions[i+1]-rock.positions[i])
        if n.length_squared()<1e-14: continue
        n=n.normalized()
        for j in 3: rock.normals[i+j]=n

# Thin feldspar cleavages belong to the host. A sheaf follows one local
# joint, with outlying splinters rotated out of the parent cleavage.
func feldspar(recipe: Roll, contacts: Array) -> void:
    var veil:=_rng.randf()
    var runs:=_rng.randi_range(3,6)
    if veil<0.18: runs=1
    elif veil>0.82: runs+=4
    var id:=0
    for j in runs:
        var q: Vector2
        if j==0:
            var p: Vector3=contacts[0][0]
            q=Vector2(p.x,p.z)+Vector2.from_angle(_f(0.25,2.9))*float(contacts[0][1])*0.94
        else:
            q=Vector2.from_angle(shift+j*2.39+_f(-0.2,0.2))*extent*_f(0.37,0.84)
        var az:=_f(0.0,TAU)
        var u:=Vector2.from_angle(az)
        var v:=u.orthogonal()
        var size:=_f(0.049,0.119)*(1.09 if recipe.matrix==0 else 1.0)
        var lean:=_f(0.25,1.14)
        var count:=_rng.randi_range(6,16)
        for i in count:
            var t:=float(i)/count-0.5
            var where:=q+size*(u*_f(-0.90,0.90)+v*(t*3.6+_f(-0.36,0.36)))
            var p:=point(where)
            if p==Vector3.INF: continue
            var r:=size*_f(0.49,1.25)
            var axis:=Basis(Vector3.UP,-az+_f(-0.36,0.36))*Basis(Vector3.RIGHT,lean+t*0.69+_f(-0.21,0.21))
            var h:=r*_f(1.31,3.12)
            _flake(id,p-axis.y*r*0.53,axis,r,h)
            shade(p,r*1.72,0.51)
            id+=1

func _flake(id: int, p: Vector3, axes: Basis, r: float, h: float) -> void:
    var a:=axes.x*r*0.88
    var b:=axes.z*r*_f(0.116,0.36)
    var c:=axes.y*h
    var skew:=a*_f(-0.26,0.26)
    var slope:=c*_f(-0.25,0.25)
    var q:=p+c+skew
    var tint:=Color(1.0,_rng.randf(),0.18,0.67)
    # A thin tabular crystal broken obliquely on both corners. Vary the
    # lengths of the two truncations without changing the colony's seed.
    var right:=0.079+0.57*tint.g
    var left:=0.047+0.48*fposmod(tint.g*7.38,1.0)
    var lip:=a+slope
    var outline:=PackedVector3Array([p-a,p+a,q+lip-c*right*0.49,
        q+lip*(1.0-right),q-lip*(1.0-left),q-lip-c*left*0.73])
    var uv:=Vector2(id,atan2(axes.x.z,axes.x.x))
    var low:=PackedVector3Array()
    var high:=PackedVector3Array()
    for i in outline.size():
        var taper:=1.0 if i<2 else 0.72+0.24*tint.g
        low.append(outline[i]-b*taper)
        high.append(outline[i]+b*taper)
    tint.b=0.93
    for i in range(2,outline.size()):
        plates.triangle(low[0],low[i-1],low[i],-b,tint,uv)
        plates.triangle(high[0],high[i-1],high[i],b,tint,uv)
    for i in outline.size():
        var n:=(outline[i]-outline[i-1]).cross(b)
        tint.b=0.45 if i==4 else 0.19
        plates.triangle(low[i-1],low[i],high[i],n,tint,uv)
        plates.triangle(low[i-1],high[i],high[i-1],n,tint,uv)

# A smooth, local contact shadow on the upper surface. It also tints the
# exact spot seen when a refracted ray ends in the rock below the beryl.
func shade(p: Vector3, radius: float, opacity: float) -> void:
    var center:=(Vector2(p.x,p.z)/(2.65*extent)+Vector2.ONE*0.5)*RES-Vector2.ONE*0.5
    var r:=Vector2.ONE*radius*RES/(2.65*extent)
    for y in range(maxi(0,floori(center.y-r.y)),mini(RES,ceili(center.y+r.y))):
        for x in range(maxi(0,floori(center.x-r.x)),mini(RES,ceili(center.x+r.x))):
            var d:=((Vector2(x,y)-center)/r).length_squared()
            if d>=1.0: continue
            var a:=(1.0-smoothstep(0.06,1.0,d))*opacity
            var k:=y*RES+x
            _shadow[k]+=a*(1.0-_shadow[k])

func bake() -> void:
    var pixels:=Image.create_empty(RES,RES,false,Image.FORMAT_RG8)
    for y in RES:
        for x in RES:
            var q:=(Vector2(x+0.5,y+0.5)/RES-Vector2.ONE*0.5)*2.65*extent
            var p:=point(q)
            if p==Vector3.INF: continue
            var level:=clampf(0.5+0.87*(p.y-q.dot(dip)),0.02,0.996)
            pixels.set_pixel(x,y,Color(level,_shadow[y*RES+x],0.0))
    relief_map=ImageTexture.create_from_image(pixels)

func _disk(center: Vector2, radius: float) -> PackedVector2Array:
    var outline_v:=PackedVector2Array()
    for i in 32: outline_v.append(center+Vector2.from_angle(i*TAU/32)*radius*1.006)
    return outline_v

# Give moss the complete projection, even below an overhanging high tip.
# Preserve gaps between distinct crystals, books and feldspar lamellae.
func _hulls(batch: Batch, outlines: Array) -> void:
    var corners:=PackedVector2Array()
    for i in batch.positions.size():
        if i>0 and batch.coords[i].x!=batch.coords[i-1].x:
            outlines.append(Geometry2D.convex_hull(corners))
            corners.clear()
        var p:=batch.positions[i]
        corners.append(Vector2(p.x,p.z))
    if not corners.is_empty(): outlines.append(Geometry2D.convex_hull(corners))

# Leave one outside ridge clear for the game pilot. Ask the same survey
# that certifies the actual landings, before crowns occupy the good seats.
func _perch(root: Node3D) -> Vector3:
    if not Survey.enabled or not root.has_meta("life_geometry"): return Vector3.ZERO
    var span: float=root.get_meta("mass").span
    var parts: Array=root.get_meta("life_geometry")
    var seats:=Survey.new().perches(parts,span,span*0.1155,[],[])
    for seat: Array in seats:
        if seat[2]=="rock":
            return Vector3(seat[0].x,seat[0].z,span*0.155)
    return Vector3.ZERO

func survey(root: Node3D, glass: Batch, guests: Batch) -> void:
    # Sample actual top triangles, then ask the shared survey for the
    # radius of a clear shaft through all final growths above each point.
    var rows: Array = []
    for i in range(0,top_count,3):
        if rock.normals[i].y<0.58: continue
        var p:=(rock.positions[i]+rock.positions[i+1]+rock.positions[i+2])/3.0
        rows.append([p,rock.normals[i]])
    var extra: Array = []
    for batch: Batch in [plates,guests]:
        if batch.positions.is_empty(): continue
        extra.append(batch)
    # Zero reservation until the measurements identify a fitting disk.
    root.set_meta("companion_slot",{pos=Vector3.ZERO,size=0.0})
    var pool: Array
    if Survey.crowns or Survey.ground:
        # Downsample only after rejecting blocked columns. Otherwise a
        # small open shelf on a compact slab may get almost no candidates.
        Grains.publish_life(root,[],rows,glass,extra,lip,rock)
        pool=root.get_meta("life_area")
    else:
        # The shared module measures only the sparse pool in this mode.
        Grains.publish_life(root,rows,[],glass,extra,lip,rock)
        pool=root.get_meta("life_spots")
    var perch:=_perch(root)
    if perch.z>0:
        var left:=0
        for row: Array in pool:
            var delta:=Vector2(row[0].x-perch.x,row[0].z-perch.y)
            if delta.length()>perch.z+0.026: left+=1
        # A dwarf shelf must still carry roots. The pilot can use a
        # flower or another support if a whole flight disk will not fit.
        if left<42: perch=Vector3.ZERO
    var slot := {}
    var best := -INF
    for row: Array in pool:
        var radius: float = minf(0.19,row[2]*0.79)
        if perch.z>0:
            var dist:=Vector2(row[0].x-perch.x,row[0].z-perch.y).length()
            radius=minf(radius,dist-perch.z)
        if radius<=0.0: continue
        var score: float = radius*(0.68+0.32*row[1].y+0.28*row[0].z/extent.y)
        if score<=best: continue
        best=score
        slot={pos=row[0],normal=row[1],size=radius}
    var area := []
    var center:=Vector2.ZERO
    if not slot.is_empty():
        center=Vector2(slot.pos.x,slot.pos.z)
    for row: Array in pool:
        var q:=Vector2(row[0].x,row[0].z)
        var space: float=row[2]
        if not slot.is_empty(): space=minf(space,q.distance_to(center)-slot.size)
        if perch.z>0: space=minf(space,q.distance_to(Vector2(perch.x,perch.y))-perch.z)
        if space>0.0: area.append([row[0],row[1],space])
    if root.has_meta("life_field"):
        var outlines: Array=[]
        for batch: Batch in [glass,plates,guests]: _hulls(batch,outlines)
        if not slot.is_empty(): outlines.append(_disk(center,slot.size))
        if perch.z>0: outlines.append(_disk(Vector2(perch.x,perch.y),perch.z))
        root.set_meta("life_field",{outlines=outlines})
    area.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    var sparse := []
    for step: float in [0.21,0.135,0.082,0.045,0.015,0.004]:
        for row: Array in area:
            if row[2]<step*0.14: break
            var available:=true
            for other: Array in sparse:
                if row[0].distance_squared_to(other[0])<step*step:
                    available=false
                    break
            if available: sparse.append(row)
            if sparse.size()>=38: break
        if sparse.size()>=32: break
    root.set_meta("life_spots",sparse)
    root.set_meta("life_area",area)
    root.set_meta("companion_slot",slot)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("bed",Vector4(extent.x*2.65,extent.y*2.65,dip.x,dip.y))
    mat.set_shader_parameter("profile",relief_map)
    mat.set_shader_parameter("stone",STONE)
    mat.set_shader_parameter("pigment",pigment)
    mat.set_shader_parameter("crust",crust)
    mat.set_shader_parameter("bed_shift",shift)

func finish(root: Node3D) -> void:
    var mat:=ShaderMaterial.new()
    mat.shader=SURFACE
    bind(mat)
    mat.set_shader_parameter("fabric",fabric)
    mat.set_shader_parameter("cleave",cleave)
    mat.set_shader_parameter("relief",RELIEF)
    mat.set_shader_parameter("grain",FIELD)
    rock.finish(root,"Pegmatite",mat,"base")
    plates.finish(root,"Cleavelandite",mat,"base")
