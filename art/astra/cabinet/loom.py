"""The round rug and the miner's embroidered hanging."""
from craft import *
from carpenter import meshes
from mathutils.bvhtree import BVHTree
from prints import uv

BINDING = ("Wool", (.280,.224,.183))
ROPE = ("Wool", (.453,.411,.356))
JAMB = .512


def passage(wall):
    """A door in the actual opening. The hinge opens away from the rug.
    The whole frame, including the sill, lies inside the cloth silhouette."""
    f = wall.at((0,0,.412))
    with thing("door_jambs",f,"place_tapestry"):
        for x in (-JAMB,JAMB):
            box(f,(x-.045,x+.045),(-.066,.116),(0,1.84),HEART,.007)
        for z in (.018,1.8):
            box(f,(-JAMB,JAMB),(-.058,.114),(z-.022,z+.023),HEART,.004)
    hinge = f.at((-.457,.044,.042))
    with thing("hidden_leaf",hinge,"place_tapestry"):
        box(f,(-.463,.463),(.036,.068),(.042,1.775),BROWN,.003)
        for i in range(6):
            a = (i-3)*.153
            box(f,(a+.001,a+.152),(-.015,.041),(.042,1.772),HEART,.004)
        for z in (.32,1.523):
            box(f,(-.465,-.119),(-.041,-.015),(z-.022,z+.022),IRON,.004)
            for x in (-.429,-.328,-.187):
                rivet(f,x,-.042,z,.012,BRONZE)
        bead(f,(.357,-.023,.87),.049,IRON,9)
        circle(pitched(f,(.357,-.074,.832),pi/2),(0,0,0),.044,.007,BRONZE,14,5)


def check_cover(f,cloth,m,n):
    """Test the cloth itself, with no help from the tassels or geode.
    Tilt changes the view direction but never the camera's position."""
    points = [f(cloth(i/m,j/n)) for i in range(m+1) for j in range(n+1)]
    faces = []
    for i in range(m):
        for j in range(n):
            k = i*(n+1)+j
            faces.append((k,k+n+1,k+n+2,k+1))
    cloth_tree = BVHTree.FromPolygons(points,faces)
    corners = {p for name in ("door_jambs","hidden_leaf")
               for _,vertices,*_rest in meshes[name] for p in vertices}
    for i in range(144):
        t = i*tau/144
        eye = V((1.75*sin(t),-1.75*cos(t),1.60))
        for p in corners:
            d = V(p)-eye
            hit = cloth_tree.ray_cast(eye,d.normalized(),d.length)
            assert hit[0] is not None, (i,p)
    print("Cloth covers all %d door vertices at 144 eye positions"%len(corners))


def rug():
    # A single light chart across the rows of plaited wool.
    n = 120
    with thing("carpet", WORLD, "place_carpet"):
        a = [tau*i/n for i in range(n)]
        p = [(1.736*cos(t),1.736*sin(t),.021) for t in a]
        st = [uv("braid",495+482*cos(t),495-482*sin(t)) for t in a]
        panel(WORLD,p,PRINT,Y,st,density=1.49)
        lathe(WORLD,[(.001,1.738),(.006,1.745),(.016,1.749),(.023,1.738),(.021,1.725)],
              ROPE,n,density=.72,caps=False)
        # One dense, raised woollen binding. The outer row of thread
        # catches the light along alternate twists.
        circle(WORLD,(0,0,.017),1.739,.011,tint(ROPE,.76),n,7)
        circle(WORLD,(0,0,.022),1.722,.0038,ROPE,n,5)


def tassel(f):
    lathe(f,[(-.056,.017),(-.041,.026),(-.018,.027),(.005,.016)],BINDING,10)
    lathe(f,[(-.095,.019),(-.086,.03),(-.063,.028),(-.053,.019)],ROPE,12)
    circle(f,(0,0,-.074),.028,.0056,SILK,11,4)
    lathe(f,[(-.269,.069),(-.226,.064),(-.154,.047),(-.09,.023)],BINDING,18,
          False,flutes=.19)
    for i in range(9):
        a = i*tau/9
        d = V((cos(a),sin(a),0))
        c = [.026*d-Z*.094,.054*d-Z*.166,.071*d-Z*rng.uniform(.251,.278)]
        tube(f,curve(c,4),[.005,.009,.01,.012,.012],
             tint(BINDING,rng.uniform(1.,1.62)),5,side=X,caps=True)


def hanging(wall):
    f = wall.at((0,-.125,.35))
    # A separate pole and its return brackets above the wainscot.
    bar = f.at((0,-.018,2.073))
    with thing("rail",bar,"place_tapestry"):
        rod(bar,(-.868,0,0),(.868,0,0),.026,IRON,14)
        for s in (-1,1):
            x = .832*s
            rod(bar,(x,.124,0),(x,-.027,0),.021,BRONZE,10)
            box(bar,(x-.03,x+.03),(.093,.131),(-.075,.046),IRON,.007)
            g,h = axis_frame(bar,(s*.839,0,0),(s*.946,0,0),Z)
            lathe(g,[(0,.031),(.009,.049),(.023,.042),(.028,.03),(.035,.052),
                     (.048,.055),(.057,.043)],BLUED,16)
            ball(bar,(s*.931,0,0),.057,RUSSET,16)
            disc(g,.145,.013,.024,BLUED,14)
    # The picture has a little slack between every pair of hanging
    # loops. A broad fold or two still survive at the weighted hem.
    with thing("tapestry",bar,"place_tapestry"):
        def cloth(u,v):
            x = (u-.5)*(1.606-.038*v) + .008*sin(tau*v+2.7*u)*(1.-v)
            a = tau*(u*5.2+.143*sin(3.1*v+.3)+.018)
            z = 2.*v-(.012+.016*v)*sin(tau*2.5*u)**2
            y = -.035-(.01+.026*v)*cos(a)-.018*sin(tau*(u*2.1-.31*v))
            y += .013*sin(2*a+.41)*(.89-.66*v)-.024*(1.-v)**2
            return V((x,y,z))

        def norm(u,v):
            return ((cloth(u+.001,v)-cloth(u-.001,v)).cross(
                cloth(u,v+.001)-cloth(u,v-.001))).normalized()
        m,n = 60,13
        check_cover(f,cloth,m,n)
        for i in range(m):
            for j in range(n):
                ij = [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
                pts = [(a/m,b/n) for a,b in ij]
                st = [uv("mine",68+654*u,889-818*v) for u,v in pts]
                panel(f,[cloth(*p) for p in pts],PRINT,X,st,density=1.53,
                      normals=[norm(*p) for p in pts])
        for h in (0,1):
            for path in [[cloth(i/m,h) for i in range(m+1)],
                         [cloth(h,j/n) for j in range(n+1)]]:
                tube(f,path,.022,BINDING,7,side=Y,cast=True)
                tube(f,[p-Y*.018 for p in path],.006,tint(BINDING,1.5),5,side=Y)
        for i in range(6):
            u = .026+i*.1896
            foot = cloth(u,1)
            strap = [(foot.x,foot.y-.012,foot.z-.017),
                     (foot.x,-.054,2.072),(foot.x,-.043,2.10),
                     (foot.x,-.014,2.112),(foot.x,.019,2.10),
                     (foot.x,.026,2.075),(foot.x,foot.y+.014,foot.z-.02)]
            for j,(p,q) in enumerate(zip(strap,strap[1:])):
                beam(f,p,q,.064,.023,BINDING,.004)
            for s in (-1,1):
                tube(f,[V(p)+X*s*.027 for p in strap],.01,tint(BINDING,1.17),6,side=X)
        for i in range(7):
            p = cloth(.021+.1597*i,0)
            tassel(lean(f,p,rng.uniform(-.041,.041)))
