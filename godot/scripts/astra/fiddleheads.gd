## (24.12, owner: "the young ferns, the rolled ones") A fern's young shoots: the frond of the same scan the grown bushes
## are made of (assets/plants/fern_02, Poly Haven), its rib thickened into a stalk and rolled into a log spiral, its own
## pinnae folded in along both sides. Three ages: rolled tight, rolled lower and rounder, and a young frond with only its
## tip still rolled. In the frame of the grown blades (life_plants.gd FERN_PACK): foot at the origin, one unit along +Z,
## the roll in the YZ plane — so frond_pose, the crowding and the cutout material take them as they are.
extends RefCounted

# the rib of the scan's right-hand frond, tip to foot, in pixels of the 1024 picture
const RIB := [Vector2(799,113),Vector2(800,167),Vector2(808,233),Vector2(811.7,300),Vector2(810.7,333),Vector2(808,383),Vector2(803,467),Vector2(801.7,510)]
const SKIN := Vector2(826.5,478)   # the middle of a broad pinna: the stalk's skin
# stem: its straight part; coil: the roll's first radius; turns; fall: how much smaller each turn; thick: the stalk;
# wing: how wide the pinnae stand off the roll (of its radius) and off the straight part; bare: the share without any
const AGES := [
    {stem=0.62, coil=0.215, turns=2.45, fall=0.50, thick=0.036, wing=0.62, leaf=0.0, bare=0.88, bow=0.05},
    {stem=0.40, coil=0.245, turns=2.25, fall=0.47, thick=0.043, wing=0.66, leaf=0.0, bare=0.80, bow=0.09},
    {stem=0.80, coil=0.105, turns=1.75, fall=0.46, thick=0.024, wing=0.95, leaf=0.125, bare=0.26, bow=0.16},
]
static var _all := []
static var _lock := Mutex.new()

static func all() -> Array:
    _lock.lock()
    if _all.is_empty():
        for age: Dictionary in AGES: _all.append(_roll(age))
    var out := _all
    _lock.unlock()
    return out

static func _rib(t: float) -> Vector2:   # t: 0 the tip, 1 the foot of what is used
    var y := lerpf(RIB[0].y+3.0,RIB[-1].y,t)
    for i in RIB.size()-1:
        if y<=RIB[i+1].y: return RIB[i].lerp(RIB[i+1],(y-RIB[i].y)/(RIB[i+1].y-RIB[i].y))
    return RIB[-1]

static func _roll(a: Dictionary) -> Dictionary:
    # the way of the rib: up the stem with a slight bow, then round and in
    var way := []   # [point (y,z), inward, radius of the roll here (INF on the stem), share of the whole length]
    var stem: float = a.stem
    var coil: float = a.coil
    for i in 9:
        var t := i/9.0   # (upright at the foot and into the roll)
        way.append([Vector2(-a.bow*sin(t*PI)*sin(t*PI),t*stem),Vector2.RIGHT,INF])
    var steps := ceili(a.turns*18.0)
    var c := Vector2(coil,stem)
    for i in steps+1:
        var th: float = i/float(steps)*a.turns*TAU
        var r: float = coil*pow(a.fall,th/TAU)
        var d := Vector2(-cos(th),sin(th))
        way.append([c+d*r,-d,r])
    var run := [0.0]
    for i in range(1,way.size()): run.append(run[-1]+way[i][0].distance_to(way[i-1][0]))
    var high := 0.0
    for w: Array in way: high=maxf(high,w[0].y)
    var k := 1.0/high
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var n := way.size()
    var at := func(i: int) -> Vector3: return Vector3(0,way[i][0].x,way[i][0].y)*k
    var total: float = run[-1]
    # the stalk: a tube of five sides, thinning with the roll to a point
    for i in n:
        var p: Vector3 = at.call(i)
        var fwd: Vector3 = (at.call(mini(i+1,n-1))-at.call(maxi(i-1,0))).normalized()
        var side := Vector3.RIGHT
        var up := side.cross(fwd).normalized()
        var thick: float = a.thick*(1.12-0.30*run[i]/total)
        if way[i][2]<INF: thick=minf(thick,way[i][2]*0.27)
        for j in 6:
            var q := j/5.0*TAU
            var out := side*cos(q)+up*sin(q)
            st.set_normal(out)
            st.set_uv((SKIN+Vector2(cos(q)*2.2,fposmod(run[i]*30.0,5.0)-2.5))/1024.0)
            st.add_vertex(p+out*thick*k)
    for i in n-1:
        for j in 5:
            var v := i*6+j
            for x: int in [v,v+6,v+1,v+1,v+6,v+7]: st.add_index(x)
    # the pinnae: two strips of the scan either side of the rib, folded towards the roll's middle
    var base := n*6
    var first := 0
    while run[first]/total<(a.bare if a.leaf>0.0 else stem*a.bare/total): first+=1
    for s: float in [-1.0,1.0]:
        for i in range(first,n):
            var u: float = (total-run[i])/(total-run[first])
            var rolled: float = 0.0 if way[i][2]==INF else 1.0
            var inward := Vector3(0,way[i][1].x,way[i][1].y)
            var wide: float = a.leaf*sin(clampf((1.0-u)*5.0,0.0,1.0)*PI*0.5) if rolled==0.0 else way[i][2]*a.wing
            if rolled>0.0 and a.leaf>0.0: wide=minf(a.leaf,way[i][2]*a.wing)
            var out := (Vector3(s,0,0)*(0.80 if rolled>0.0 else 0.93)+inward*(0.60 if rolled>0.0 else 0.36)).normalized()
            var p: Vector3 = at.call(i)
            var nn := out.cross((at.call(mini(i+1,n-1))-at.call(maxi(i-1,0))).normalized()).normalized()*-s
            var rib := _rib(u)
            var edge := 30.0*clampf(0.25+u*1.9,0.0,1.0)
            for e in 2:
                st.set_normal(nn)
                st.set_uv((rib+Vector2(s*edge*e,0))/1024.0)
                st.add_vertex(p+out*wide*k*e)
    var m := n-first
    for s in 2:
        for i in m-1:
            var v := base+s*m*2+i*2
            for x: int in [v,v+1,v+2,v+2,v+1,v+3]: st.add_index(x)
    st.generate_tangents()
    var mesh := st.commit()
    # (the cutout is told by its pack's name — life_sway.gd for_card)
    mesh.resource_path="res://assets/astra/life/fern_fiddle_%d.res" % AGES.find(a)
    var pts := PackedVector3Array()
    for i in range(0,n,3): pts.append(at.call(i))
    for i in range(9,n,4):
        for s: float in [-1.0,1.0]: pts.append(at.call(i)+Vector3(s*minf(coil,way[i][2])*0.5*k,0,0))
    return {mesh=mesh, points=pts, reach=1.0, tris=mesh.surface_get_array_index_len(0)/3}
