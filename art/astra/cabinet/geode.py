"""The small quartz light beside the hanging, from ref/2_back and house.py.
It is a fixed piece of furniture. The player's minerals live on wall 1.
"""
from craft import *
from hearth import fieldstone

RIND = ("Slate", (.265,.249,.215))
CHALCEDONY = ("Slate", (.679,.632,.502))
VEIN = ("Slate", (.487,.356,.226))
CAVITY = ("Slate", (.204,.165,.124))
SCALE = .68


def nodule(f):
    # The cut is normal to -Y. Construct from the rough back of the rock
    # to its cut, round the lip, then deep into the hollow lined with druse.
    n = 39
    angles = [(j+rng.uniform(-.32,.32))*tau/n for j in range(n)]
    drift = [rng.uniform(.954,1.022)+.026*sin(5*t)+.015*sin(7*t) for t in angles]
    vein = [rng.uniform(.972,1.02)+.022*sin(3*t) for t in angles]
    def contour(i,d,y,rough,inside):
        t = angles[i]
        a = d*drift[i]*(vein[i] if inside else 1.)+rng.uniform(-rough,rough)
        x,z = cos(t)*a,sin(t)*a
        x *= 1.-.198*z
        u = .341*x+.034*z
        v = .277+.388*z
        depth = y+.044*z+.027*x+rng.uniform(-rough,rough)
        if v<.038:
            v = max(-.009,.038+(v-.038)*.434)
        return V((u,depth,v))

    loop = [V((0,.229,.278))]*n
    for j,(scale,y,w,m) in enumerate((
        (.525,.175,.038,RIND),(.888,.109,.047,RIND),
        (1.,-.033,.036,RIND),(.983,-.124,.016,tint(RIND,1.29)),
        (.902,-.147,.009,VEIN),(.848,-.148,.005,CHALCEDONY),
        (.819,-.149,.003,VEIN),(.778,-.149,.006,tint(CHALCEDONY,1.2)),
        (.761,-.145,.009,tint(CAVITY,1.627)),
        (.72,-.092,.029,CAVITY),(.61,.002,.031,tint(CAVITY,.773)),
        (.43,.084,.019,CAVITY),(.16,.104,.014,CAVITY),(.0,.116,0.,CAVITY))):
        new = [contour(i,scale,y,w,j>=4) for i in range(n)]
        for i in range(n):
            a,b,c,d = loop[i-1],loop[i],new[i],new[i-1]
            for tri in ((a,b,d),(d,b,c)) if i%2 else ((a,b,c),(a,c,d)):
                if not all((u-v).length>.0001 for u,v in zip(tri,tri[1:]+tri[:1])):
                    continue
                panel(f,[v*SCALE for v in tri],tint(m,rng.uniform(.66,1.38)),X,density=1.09)
        if j in (8,9,10,11):
            for i,p in enumerate(new):
                # Chisel the edge with many much smaller terminations.
                for k in range(2 if j in (8,9) else 1):
                    q = p.lerp(new[i-1],rng.random())
                    axis = V((0,-.157,.266))-q
                    axis += V((rng.uniform(-.18,.18),-.061,rng.uniform(-.14,.14)))
                    axis.normalize()
                    h = rng.uniform(.018,.054)
                    crystal(f,q-axis*.012,q+h*axis,h*.39,rng.uniform(.18,.70))
        loop = new


def crystal(f,a,b,r,gain):
    g,h = axis_frame(f,a*SCALE,b*SCALE,X)
    r *= SCALE
    angle = rng.uniform(-pi,pi)
    height = .84 if h>r*6 else .66
    pts,top = [],[]
    for k in range(6):
        t = angle+tau*k/6
        v = V((cos(t),sin(t),0))*r
        pts.append(v*rng.uniform(.84,1.03))
        top.append(v+Z*(h*(height+rng.uniform(-.05,.05))))
    apex = h*Z+r*.184*X
    for k in range(6):
        color = tint(("Jewel",(.727,.551,.357)),gain*rng.uniform(.44,1.17))
        # Reserve 8..9 in UV.x for the edge and striations of this lamp.
        panel(g,[pts[k-1],pts[k],top[k],top[k-1]],color,Z,
              [(8,0),(9,0),(9,height),(8,height)],density=.71)
        panel(g,[top[k-1],top[k],apex],tint(color,1.17),X,
              [(8,height),(9,height),(8.5,1)],density=.62)


def build(wall):
    base = wall.at((1.092,-.356,0),-.18)
    with thing("basalt",base,"place_tapestry"):
        # Flat sawn sides over a slightly recessed foot, honed upper edge.
        rect(base,.448,.313,.0,.024,tint(RIND,.81),.005)
        fieldstone(base,-.251,.251,.021,.089,-.188,.189,
                   ("Slate",(.421,.402,.345)),.008,1.72)
        g = base.at((0,0,.089))
        with thing("geode",g):
            nodule(g)
            # Unequal spears springing from the concave base. The large
            # one is set deeper, the short ones grow in front of it.
            for x,y,z,dx,dy,dz,r,k in [
                    (.013,-.012,.045,-.012,-.066,.524,.048,1.08),
                    (-.031,-.055,.052,-.155,-.078,.395,.039,.84),
                    (.044,.006,.056,.177,-.051,.328,.04,.81),
                    (.055,-.046,.036,.114,-.106,.439,.032,1.1),
                    (-.024,-.091,.028,-.196,-.134,.237,.036,1.04),
                    (-.073,-.039,.028,-.057,-.132,.305,.03,.91),
                    (.091,-.058,.048,.213,-.114,.226,.03,.94),
                    (.035,-.086,.026,-.008,-.137,.254,.029,1.18),
                    (.066,-.114,.019,.157,-.128,.175,.017,1.14)]:
                crystal(g,V((x,y,z)),V((dx,dy,dz)),r,k)
            for i in range(36):
                x = rng.uniform(-.182,.173)
                a = V((x,rng.uniform(-.13,-.04),.038+.93*x*x))
                b = a+V((x*rng.uniform(.02,.43),-.04,rng.uniform(.049,.139)))
                crystal(g,a,b,rng.uniform(.011,.026),rng.uniform(.56,1.14))
            source("beryl_lamp",g((0,-.174,.122)),(.075,.039,.015),.101,.249,0,1.13)
