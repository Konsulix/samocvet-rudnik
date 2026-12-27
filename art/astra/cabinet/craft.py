"""Movable joinery, soft goods and metalwork. Z up, X to the right as
seen from the room. A local -Y face looks out of a cabinet. All sizes
are in metres. The primitives go through the house's own light baker.
"""
from math import cos, sin, tau, pi, sqrt, atan2, exp
from carpenter import (V, Frame, X, Y, Z, WORLD, rng, axis_frame, uv_basis, tint,
                       box, beam, solid, panel, profile, turned, rod, bridge, rivet,
                       sweep, socket, thing, source, OAK, RUSSET, HEART, BROWN, LIGHT,
                       IRON, BLACK, COPPER, BRONZE, BLUED, STONE, GLASS as LIT)

VELLUM = ("Paper", (.936,.836,.614))
SADDLE = ("Hide", (.397,.242,.137))
CORDOVAN = ("Hide", (.343,.205,.135))
COCOA = ("Hide", (.238,.129,.086))
VELVET = ("Velvet", (.204,.186,.162))
INK = ("Velvet", (.059,.062,.083))
SILK = ("Wool", (.593,.528,.436))
PUTTY = ("Wool", (.647,.573,.473))
STEEL = ("Iron", (.399,.389,.353))
SILVER = ("Brass", (.642,.672,.687))
PATINA = ("Iron", (.277,.228,.186))
GLASS = ("Glass", (1.,1.,1.))
PRINT = ("Print", (1.,1.,1.))
HORN = ("Bone", (.859,.747,.552))
LEAF = ("Leaf", (.228,.315,.174))
MOSS = ("Leaf", (.132,.239,.123))
MOROCCO = [CORDOVAN,SADDLE,("Hide",(.174,.187,.178)),COCOA,
           ("Hide",(.271,.128,.088)),("Hide",(.109,.150,.175))]


def pitched(f, p, a):
    """X hinge. Positive pitch raises the rear edge."""
    return Frame(f(p), f.x, f.y*cos(a)+f.z*sin(a), f.z*cos(a)-f.y*sin(a))


def lean(f, p, a):
    return Frame(f(p), f.x*cos(a)-f.z*sin(a), f.y, f.z*cos(a)+f.x*sin(a))


def rect(f, w, d, z, h, m, b=.004, **kw):
    box(f,(-w/2,w/2),(-d/2,d/2),(z,z+h),m,b,**kw)


def lip(f, w, d, z, m, pattern):
    """Stack the steps of a cornice without leaving open joints."""
    for extra, height in pattern:
        rect(f,w+2*extra,d+2*extra,z,height,m,.004)
        z += height
    return z


def moulding(f, x, y, z, w, h, b, d, m, bevel=.0025):
    """Rebated rectangular frame in elevation, mitred over the panel."""
    u,v = w*.5, h*.5
    for s in (-1,1):
        a,bx = x+s*(u-b),x+s*u
        box(f,tuple(sorted((a,bx))),(y-d,y),(z-v,z+v),m,bevel,density=.86)
        a,bz = z+s*(v-b),z+s*v
        box(f,(x-u+b,x+u-b),(y-d,y),tuple(sorted((a,bz))),m,bevel,density=.86)


def rounded(hw, hd, r, k=3):
    r = min(r,hw*.99,hd*.99)
    return [(u*(hw-r)+r*cos((i+j/k)*pi*.5),v*(hd-r)+r*sin((i+j/k)*pi*.5))
            for i,(u,v) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))) for j in range(k+1)]


def join_rings(f, rings, mat, density=.48, caps=True, cast=True, smooth=None, uv=None):
    """Rings run CCW and upwards. Winding stays correct inside a lip."""
    n = len(rings[0])
    if caps:
        for i,loop in [(0,rings[0][::-1]),(-1,rings[-1])]:
            panel(f,loop,mat,X,density=density,cast=cast)
    for i,(a,b) in enumerate(zip(rings,rings[1:])):
        for j in range(n):
            l = (j+1)%n
            p = [a[j],a[l],b[l],b[j]]
            ns = None
            if smooth:
                s,t = smooth[i]
                ns = [s[j],s[l],t[l],t[j]]
            tex = uv(i,j) if uv else None
            panel(f,p,mat,V(b[l])-V(a[l]),uv=tex,density=density,cast=cast,normals=ns)


def lathe(f, section, mat=BLUED, n=16, smooth=True, density=.54, cast=True,
          caps=True, phase=0., flutes=0.):
    """Section in actual (height, radius). Permit a second, reversed
    turning on the inside. Keep abrupt changes in slope sharp."""
    directions = [V((cos((j+phase)*tau/n), sin((j+phase)*tau/n),0)) for j in range(n)]
    rings = [[(r*(1.-flutes*(j%2)))*v + h*Z for j,v in enumerate(directions)] for h,r in section]
    ns = None
    if smooth:
        diffs = [(V(b)-V(a)).normalized() for a,b in zip(section,section[1:])]
        ns = []
        for i,t in enumerate(diffs):
            def normal(j):
                d = diffs[min(max(j,0),len(diffs)-1)]
                if t.dot(d) < .57:
                    d = t
                x,y = (t+d).normalized()
                return [x*v-Z*y for v in directions]
            ns.append((normal(i-1),normal(i+1)))
    join_rings(f,rings,mat,density,caps,cast,ns)


def disc(f, z, h, r, mat=BLUED, n=14, **kw):
    lathe(f,[(z,r),(z+h,r)],mat,n,**kw)


def bead(f, p, r, mat=STEEL, k=8, depth=1., cast=False):
    """A domed stud facing the room. No hidden back or shank."""
    g = Frame(f(p), f.x, f.z, -f.y)
    lathe(g,[(-.07*r,r),(.34*r*depth,.89*r),(.67*r*depth,.45*r)],mat,k,
          density=.26,cast=cast)


def ball(f, p, r, mat=BLUED, n=10, cast=True):
    lathe(f.at(p),[(-.978*r,.21*r),(-.74*r,.67*r),(0,r),(.74*r,.67*r),(.978*r,.21*r)],
          mat,n,cast=cast,density=.44)


def curve(pts, n):
    """Samples of a quadratic or cubic Bezier, including both ends."""
    out = []
    for i in range(n+1):
        a = list(map(V,pts))
        while len(a)>1:
            a = [u.lerp(v,i/n) for u,v in zip(a,a[1:])]
        out.append(a[0])
    return out


def tube(f, path, r, mat=BLUED, n=6, closed=False, cast=False,
         density=.43, side=Y, smooth=True, caps=False):
    """A thin wire, carved reed or leather welt. Parallel transport
    keeps the section from twisting when the line goes over a summit."""
    pts = list(map(V,path))
    rings, normals = [],[]
    u = V(side)
    for i,p in enumerate(pts):
        before = pts[i-1] if i or not closed else pts[-2]
        after = pts[(i+1)%len(pts)] if i+1<len(pts) else (pts[1] if closed else p)
        if i==0 and not closed:
            before = p
        w = (after-before).normalized()
        u,v = uv_basis(w,u)
        d = [u*cos(tau*j/n)+v*sin(tau*j/n) for j in range(n)]
        radius = r[i] if isinstance(r,(tuple,list)) else r
        rings.append([p+e*radius for e in d])
        normals.append(d)
    ns = list(zip(normals,normals[1:])) if smooth else None
    join_rings(f,rings,mat,density,caps,cast,ns)


def circle(f, p, radius, gauge, mat=BLUED, n=20, wires=5, **kw):
    path = [(p[0]+radius*cos(tau*j/n),p[1]+radius*sin(tau*j/n),p[2]) for j in range(n+1)]
    tube(f,path,gauge,mat,wires,True,side=Z,**kw)


def welt(f,w,d,z,r,t,m,k=3):
    p = [(x,y,z) for x,y in rounded(w/2,d/2,r,k)]
    tube(f,p+[p[0]],t,m,5,True,side=Z)


def cushion(f, w, d, h, m=VELVET, cord=BLUED, dome=.14, corner=.09):
    """Several rings of upholstery roll over a seam. The origin is at
    the bottom of the fabric and the very centre of the top reaches h."""
    rim = min(w,d)*corner
    loops = [(0,.948),(.15,.994),(.52,1.),(.78,.979),(.91,.929),(1.,1.-dome*1.65)]
    rings = [[(x,y,h*t) for x,y in rounded(w*.5*s,d*.5*s,rim)] for t,s in loops]
    slopes = [(-.68,.74),(.0,1.),(.0,1.),(.59,.805),(.902,.43),(.996,.071)]
    normals = []
    for (nz,nr),loop in zip(slopes,rings):
        ns = []
        for i,p in enumerate(loop):
            q = V(loop[(i+1)%len(loop)])-V(loop[i-1])
            ns.append(q.cross(Z).normalized()*nr+Z*nz)
        normals.append(ns)
    join_rings(f,rings,m,.94,smooth=list(zip(normals,normals[1:])))
    if cord:
        welt(f,w,d,h*.26,rim,.0048,cord)


def shell_pull(f, w=.167, mat=BLUED):
    """Cup pull. The scallop has a hollow dark underside, a rolled
    front lip, a flatter backplate and two pinned ears."""
    hw = w*.5
    for i in range(10):
        a,b = pi*i/10,pi*(i+1)/10
        s = V((hw*cos(a),0,hw*.64*sin(a)))
        t = V((hw*cos(b),0,hw*.64*sin(b)))
        def p(v,u):
            return v*cos(u)-Y*hw*.60*sin(u)
        for j in range(3):
            u,v = j*.47,(j+1)*.47
            pts = [p(s,u),p(t,u),p(t,v),p(s,v)]
            ns = [V((e.x,e.y*1.74,e.z*1.64)).normalized() for e in pts]
            panel(f,pts,mat,X,normals=ns,density=.63)
        panel(f,[p(s,1.41),p(t,1.41),(0,-hw*.60,0)],mat,X,density=.45)
    panel(f,[(hw*cos(tau*j/20),hw*.6*sin(tau*j/20),.001) for j in reversed(range(10,21))],
          BLACK,X,density=.5)
    path = [(hw*cos(pi*j/10),-.6*hw*sin(pi*j/10),.001) for j in range(11)]
    tube(f,path,.0055,mat,5,side=Z)
    for s in (-1,1):
        bead(f,(s*hw*.905,-.007,.014),.012,COPPER,7)


def drawer(f,w,h,d=.39, rim=.009, bow=False):
    """Local origin at the pull, +Y into the carcase."""
    box(f,(-w*.5,w*.5),(0,.037),(-h*.5,h*.5),OAK,.005,density=1.38)
    moulding(f,0,.002,0,w-.017,h-.015,rim,.008,HEART)
    box(f,(-w*.5+.013,w*.5-.013),(.037,d),(-h*.5+.01,-h*.5+.026),HEART,.002,density=.15)
    for s in (-1,1):
        x = s*(w*.5-.023)
        box(f,(x-.009,x+.009),(.037,d),(-h*.5+.022,h*.5-.008),HEART,.002,density=.16)
    box(f,(-w*.5+.03,w*.5-.03),(d-.015,d),(-h*.5+.022,h*.5-.008),HEART,.001,density=.12)
    if bow:
        t = min(w*.157,.087)
        for s in (-1,1):
            bead(f,(s*t,-.003,.014),.021,BLUED,10)
        tube(f,[(-t,-.021,.014),(-t,-.048,.012),(-t*.95,-.052,-.014),
                (-t*.73,-.052,-.031),(t*.72,-.052,-.031),(t*.94,-.052,-.014),
                (t,-.048,.012),(t,-.021,.014)],.0097,BLUED,7,side=Y,cast=True)
    else:
        shell_pull(f.at((0,-.007,-.019)),min(.177,w*.326))


def leaflet(f,a,b,width,m=STEEL,relief=.004):
    """Four facets to each pointed leaf of a piece of chasing."""
    a,b = V(a),V(b)
    d = (b-a).normalized()
    w = V((d.z,0,-d.x))*width
    mid = a.lerp(b,.47)
    c = mid-Y*relief
    loop = [a,mid+w,b,mid-w]
    for i,(p,q) in enumerate(zip(loop,loop[1:]+loop[:1])):
        panel(f,[p,q,c],tint(m,1.11 if i%2 else .81),d,density=.3,cast=False)


def spray(f, path, count, spread, m=STEEL, gauge=.003, relief=.005, hands=(-1,1)):
    """Chased fern, growing along a moulding. Smaller leaves near the tip."""
    p = curve(path,count+1)
    tube(f,p,gauge,m,4,cast=False,density=.21)
    for i in range(1,len(p)-1):
        t = (p[i+1]-p[i-1]).normalized()
        w = V((t.z,0,-t.x))
        l = spread*(1.-.48*i/count)
        for hand in hands:
            a = p[i]-t*(l*.15 if hand==1 else 0)
            b = a+t*l+w*(hand*l*.83)
            leaflet(f,a,b,l*.257,m,relief)


def book(f,w,d,h,m=COCOA):
    """Bound volume. Spine faces the reader, pages open towards +Y."""
    b = min(.006,w*.103)
    u = w*.5
    for side in (-1,1):
        a = side*(u-b*.5)
        box(f,(a-b*.5,a+b*.5),(-d*.5,d*.5),(0,h),m,.002,density=.52)
    box(f,(-u+b,u-b),(-d*.48,d*.46),(.007,h-.007),tint(VELLUM,.88),.003,density=.47)
    box(f,(-u,u),(-d*.5-.007,-d*.5+.015),(.001,h-.001),m,.008,density=1.)
    for t in (.064,.28,.757,.929):
        box(f,(-u+.001,u-.001),(-d*.5-.011,-d*.5-.006),(h*t-.004,h*t+.004),
            tint(m,1.42),.001,density=.34,cast=False)
        panel(f,[(-u*.88,-d*.5-.012,h*t-.002),(u*.88,-d*.5-.012,h*t-.002),
                 (u*.88,-d*.5-.012,h*t+.002),(-u*.88,-d*.5-.012,h*t+.002)],
              STEEL,X,density=.42,cast=False)
    leaflet(f,(0,-d*.5-.009,h*.79),(0,-d*.5-.009,h*.89),u*.27,BLUED)


def books(f,name,sizes,order,tilt=None):
    """Stand books along X, with a deliberately uneven fore-edge."""
    shift = 0.
    for j,(w,d,h) in enumerate(sizes):
        a = tilt[j] if tilt else 0.
        x = shift+w*.5+max(0.,-h*sin(a))
        b = lean(f,(x,rng.uniform(-.021,.025),abs(sin(a))*w*.5),a)
        with thing(name+"_%02d"%(j+1),b):
            book(b,w,d,h,MOROCCO[order[j]])
        shift = x+w*.5+.003+max(0.,h*sin(a))
    return shift


def stack(f, name, sizes, order):
    """Horizontal pile. A little twist to each closed book."""
    z = 0.
    for j,(w,d,h) in enumerate(sizes):
        b = lean(f.at((rng.uniform(-.019,.01),rng.uniform(-.014,.016),z+w*.5),
                      rng.uniform(-.16,.16)),(0,0,0),pi*.5)
        b = b.at((0,0,-h*.5))
        with thing(name+"_%02d"%(j+1),b):
            book(b,w,d,h,MOROCCO[order[j]])
        z += w
    return z


def downlight(f, title, strength, reach, r=.059):
    """Origin on the underside of a shelf."""
    lathe(f,[(-.036,r),(-.028,r*1.14),(-.019,r*1.04),(-.016,r*.84),(0,r*.78)],
          PATINA,16,cast=False)
    disc(f,-.039,.008,.94*r,BLUED,16,cast=False)
    lathe(f,[(-.05,r*.39),(-.047,r*.66),(-.040,r*.81)],LIT,16,cast=False)
    source(title+"_lamp",f((0,0,-.059)),strength,r*.87,.226,1,reach)
