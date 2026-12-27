"""The round rug and the miner's embroidered hanging."""
from craft import *
from prints import uv

MERLOT = ("Wool", (.333,.045,.086))
ROPE = ("Wool", (.67,.407,.195))


def rug():
    # Keep one continuous chart for the moon crossing the spiral.
    n = 120
    with thing("carpet", WORLD, "place_carpet"):
        a = [tau*i/n for i in range(n)]
        p = [(1.736*cos(t),1.736*sin(t),.021) for t in a]
        st = [uv("fossil",477.1+452.2*cos(t),496.1-454.6*sin(t)) for t in a]
        panel(WORLD,p,PRINT,Y,st,density=1.49)
        lathe(WORLD,[(.001,1.738),(.006,1.745),(.016,1.749),(.023,1.738),(.021,1.725)],
              MERLOT,n,density=.72,caps=False)
        # One dense, raised woollen binding. The outer row of thread
        # catches the light along alternate twists.
        circle(WORLD,(0,0,.017),1.739,.011,MERLOT,n,7)
        circle(WORLD,(0,0,.022),1.722,.0038,ROPE,n,5)


def tassel(f):
    lathe(f,[(-.056,.017),(-.041,.026),(-.018,.027),(.005,.016)],MERLOT,10)
    lathe(f,[(-.095,.019),(-.086,.03),(-.063,.028),(-.053,.019)],ROPE,12)
    circle(f,(0,0,-.074),.028,.0056,SILK,11,4)
    lathe(f,[(-.269,.069),(-.226,.064),(-.154,.047),(-.09,.023)],MERLOT,18,
          False,flutes=.19)
    for i in range(9):
        a = i*tau/9
        d = V((cos(a),sin(a),0))
        c = [.026*d-Z*.094,.054*d-Z*.166,.071*d-Z*rng.uniform(.251,.278)]
        tube(f,curve(c,4),[.005,.009,.01,.012,.012],
             tint(MERLOT,rng.uniform(1.,1.62)),5,side=X,caps=True)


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
                     (.048,.055),(.057,.043)],GOLD,16)
            ball(bar,(s*.931,0,0),.057,RUSSET,16)
            disc(g,.145,.013,.024,GOLD,14)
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
                tube(f,path,.022,MERLOT,7,side=Y,cast=True)
                tube(f,[p-Y*.018 for p in path],.006,tint(MERLOT,1.5),5,side=Y)
        for i in range(6):
            u = .026+i*.1896
            foot = cloth(u,1)
            strap = [(foot.x,foot.y-.012,foot.z-.017),
                     (foot.x,-.054,2.072),(foot.x,-.043,2.10),
                     (foot.x,-.014,2.112),(foot.x,.019,2.10),
                     (foot.x,.026,2.075),(foot.x,foot.y+.014,foot.z-.02)]
            for j,(p,q) in enumerate(zip(strap,strap[1:])):
                beam(f,p,q,.064,.023,MERLOT,.004)
            for s in (-1,1):
                tube(f,[V(p)+X*s*.027 for p in strap],.01,tint(MERLOT,1.17),6,side=X)
        for i in range(7):
            p = cloth(.021+.1597*i,0)
            tassel(lean(f,p,rng.uniform(-.041,.041)))
