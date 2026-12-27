"""On the chimneypiece and beside the hearth."""
from craft import *


def quartz(f,p,a,h,r,mat):
    """Raised hexagonal quartz prism and its pyramidal termination."""
    g = lean(f,p,a)
    ring = [V((cos((j+.5)*tau/6),sin((j+.5)*tau/6)*.6,0))*r for j in range(6)]
    for j in range(6):
        u,v = ring[j-1],ring[j]
        z = Z*(h-1.34*r)
        c = [.85,.61,.92,1.08,.76,1.25][j]
        panel(g,[u,v,z+v,z+u],tint(mat,c),Z,density=.74)
        panel(g,[z+u,z+v,Z*h],tint(mat,c*1.21),Z,density=.53)
    for i in (0,4,5):
        a,b = ring[i], ring[i]+Z*(h-1.34*r)
        tube(g,[a,b,Z*h],.0018,tint(STEEL,1.33),4,side=Y)


def base(f,w,d,h):
    lip(f,w-.042,d-.038,0,HEART,[(.022,h*.312),(.018,h*.121),
                                    (.006,h*.421),(.002,h*.146)])
    rect(f,w-.012,d-.012,h*.307,.004,PATINA,.001)


def cup(f):
    base(f,.297,.201,.114)
    lathe(f,[(.113,.099),(.127,.105),(.138,.102),(.14,.08),(.153,.074),
             (.159,.059),(.169,.056),(.179,.04),(.215,.026),(.25,.029),
             (.268,.039),(.274,.05),(.286,.048),(.294,.046)],BLUED,20)
    for h,r in [(.134,.097),(.166,.059),(.276,.05),(.289,.044)]:
        circle(f,(0,0,h),r,.005,STEEL,18,5)
    section = [(.293,.043),(.301,.065),(.316,.084),(.339,.108),(.38,.132),
               (.424,.145),(.475,.155),(.52,.161),(.555,.162)]
    lathe(f,section+[(.558,.157),(.535,.154),(.488,.15),(.392,.128),
                    (.345,.109),(.33,.077),(.318,.034)],BLUED,36,density=1.5)
    circle(f,(0,0,.554),.162,.007,STEEL,36,6)
    circle(f,(0,0,.54),.16,.003,PATINA,32,5)
    for s in (-1,1):
        p = [(s*x,-.007,z) for x,z in
             [(.138,.538),(.138,.56),(.15,.591),(.179,.607),(.216,.609),(.253,.59),
              (.269,.553),(.267,.505),(.244,.46),(.154,.399),(.118,.347),
              (.128,.319),(.153,.314),(.165,.329)]]
        a = curve(p[:6],9)[:-1]+curve(p[5:10],12)[:-1]+curve(p[9:],8)
        tube(f,a,[.019-.011*(i/(len(a)-1)) for i in range(len(a))],
             BLUED,8,side=Y,cast=True)
        tube(f,[v-Y*.013 for v in a[:18]],.004,STEEL,5,side=Y)
        for k,r in [(0,.025),(-1,.011)]:
            ball(f,a[k],r,STEEL,10)
    # Repousse mountain skyline with a light and a shaded face.
    def mount(x,z):
        for (u,r),(v,s) in zip(section,section[1:]):
            if u<=z<=v:
                d = r+(s-r)*(z-u)/(v-u)
                return V((x,-sqrt(max(.001,d*d-x*x))-.0035,z))
        raise ValueError(z)
    for x,z,w,h in [(-.061,.494,.056,.046),(.073,.484,.048,.045),(.006,.531,.079,.087)]:
        a,b,c = mount(x,z),mount(x-w,z-h),mount(x+w,z-h)
        k = mount(x-.018,z-h*.63)-Y*.011
        panel(f,[a,b,k],STEEL,X,cast=False)
        panel(f,[a,k,c],COPPER,X,cast=False)
        tube(f,[b,k.lerp(a,.58)-X*.016,a,c],.0042,STEEL,5)
    for s in (-1,1):
        quartz(f,(s*.033,-.126,.354),s*.39,.092,.017,STEEL)
    quartz(f,(0,-.139,.358),0,.119,.021,STEEL)
    for k in range(9):
        x = (k-4)*.015
        bead(f,mount(x,.352+abs(x)*.19),.012,COPPER)


def medal(g,tools):
    base(g,.24,.135,.071)
    f = pitched(g,(0,0,.198),pi/2-.118)
    lathe(f,[(-.021,.116),(-.012,.128),(.011,.128),(.023,.123),
             (.023,.112),(.015,.109)],BLUED,28)
    disc(f,.015,.001,.108,tint(COPPER,1.14),28,cast=False)
    circle(f,(0,0,.023),.12,.0048,STEEL,28,5)
    circle(f,(0,0,.019),.109,.0025,PATINA,28,4)
    h = pitched(f,(0,0,.019),-pi/2)
    if tools:
        for i,s in enumerate((-1,1)):
            a = lean(h,(0,-.005-i*.012,0),s*.793)
            rod(a,(0,0,-.096),(0,0,.082),.009,BLUED,8,cast=False)
            if i:
                box(a,(-.042,.042),(-.014,.009),(.049,.079),STEEL,.004,cast=False)
            else:
                tube(a,curve([(-.063,0,.046),(0,0,.085),(.063,0,.046)],8),
                     [.003,.005,.009,.011,.014,.011,.009,.005,.003],STEEL,6)
    else:
        quartz(h,(0,-.002,-.067),0,.161,.021,STEEL)
        for s in (-1,1):
            quartz(h,(s*.031,-.003,-.063),s*.421,.101,.017,STEEL)
        for j in range(9):
            bead(h,((j-4)*.017,-.008,-.064+rng.uniform(-.01,.003)),.012,BLUED)


def irons(f):
    # The tools hang free of the standard, two curl hooks and a small
    # ring on each handle. A concave scoop faces the player.
    with thing("fire_stand",f,"place_fire"):
        for s in (-1,1):
            rect(f.at((s*.139,0,0)),.064,.202,0,.044,IRON,.007)
        lip(f,.298,.168,.026,IRON,[(.024,.027),(.009,.029),(.001,.012)])
        lathe(f,[(.091,.081),(.104,.069),(.113,.07),(.133,.047),(.166,.029),
                 (.183,.034),(.194,.017),(.807,.017),(.819,.032),
                 (.834,.032),(.841,.019),(.908,.019)],IRON,12)
        disc(f,.858,.011,.024,PATINA,14)
        ball(f,(0,0,.912),.045,IRON,12)
        for s in (-1,1):
            pts = [(0,0,.808),(.057*s,0,.807),(.166*s,0,.891),
                   (.211*s,0,.817),(.207*s,0,.754),(.161*s,0,.742),(.141*s,0,.777)]
            p = curve(pts[:4],10)[:-1]+curve(pts[3:],7)
            tube(f,p,.011,IRON,7,side=Y,cast=True,caps=True)
        rod(f,(0,0,.804),(0,-.073,.776),.012,IRON,8)
        for j,x in enumerate((-.156,0,.156)):
            a = f.at((x,-.076 if j==1 else -.006,.726 if j!=1 else .755),.04-j*.064)
            with thing(["shovel","poker","tongs"][j],a):
                circle(pitched(a,(0,0,0),pi/2), (0,0,0),.029,.006,IRON,11,5)
                rod(a,(0,0,-.035),(0,0,-.315),.014,IRON,8)
                for k in (-.039,-.093,-.31):
                    disc(a,k,.014,.022,BLUED if k>-.3 else BRONZE,10)
                disc(a,-.091,.045,.02,COPPER,10)
                if j==0:
                    # A pressed plate with a shovel lip rolled forward.
                    q = [(-.077,-.561),(-.073,-.38)]
                    q += [(-.073*cos(pi*i/12),-.381+.067*sin(pi*i/12)) for i in range(1,13)]
                    q.append((.077,-.561))
                    profile(a,q,(-.006,.013),IRON,.004)
                    tube(a,[(x,-.009,z) for x,z in q],.006,BRONZE,5)
                    for s in (-1,1):
                        box(a,(s*.073-.005,s*.073+.005),(-.049,.003),(-.558,-.398),IRON,.004)
                elif j==1:
                    tube(a,[(0,0,-.309),(0,0,-.539),(.014,0,-.557),
                            (.073,0,-.557),(.091,0,-.542)],.011,IRON,7,caps=True,cast=True)
                else:
                    for side in (-1,1):
                        p = curve([(0,0,-.3),(.101*side,0,-.409),(.023*side,0,-.442),
                                   (.035*side,0,-.568)],15)
                        tube(a,p,[.012-i*.00036 for i in range(16)],IRON,
                             6,caps=True,cast=True)
                    bead(a,(0,-.013,-.311),.009,BLUED)


def log(f,r,length,split):
    """Split lengths of bark. The local base is the end-grain face."""
    bark = tint(HEART,rng.uniform(.52,1.3))
    sap = tint(LIGHT,rng.uniform(.88,1.38))
    def ring(rad,z):
        n = 11 if split else 13
        arc = pi*1.14 if split else tau
        return [V((cos(arc*i/n)*rad,sin(arc*i/n)*rad,z)) for i in range(n+int(split))]
    a,b = ring(r,0),ring(r*.92,length)
    for i in range(len(a)):
        j = i-1
        m = sap if i==0 and split else tint(bark,rng.uniform(.71,1.26))
        panel(f,[a[j],a[i],b[i],b[j]],m,Z,density=.86)
    for v,z in ((a,0),(b,length)):
        panel(f,v if z else v[::-1],sap,X,density=1.16)
    for k in (.53,.73,.886):
        tube(f,ring(k*r,-.0017),.0014,tint(sap,.67),3,side=Z)
    for i in range(2):
        j = rng.randrange(0,len(a))
        p = a[j]-Z*.002
        side = V((p.y,-p.x,0))*.052
        panel(f,[p,p+side,p*.37-Z*.002],HEART,cast=False)


def basket(f):
    honey = ("Reed",(.478,.306,.163))
    with thing("firewood",f,"place_fire"):
        lathe(f,[(.006,.189),(.017,.195),(.338,.239),(.349,.233),
                 (.319,.226),(.09,.18)],tint(HEART,.47),20,density=.41)
        for i in range(20):
            d = V((cos(tau*i/20),sin(tau*i/20),0))
            rod(f,d*.195+Z*.019,d*.249+Z*.341,.009,tint(honey,.8),5,cast=False)
        for j in range(14):
            z = .022+j*.024
            path = []
            for k in range(41):
                a = k*tau/40
                r = .203+z*.146+.007*cos(a*10+j*pi)
                path.append((r*cos(a),r*sin(a),z))
            tube(f,path,.0114,tint(honey,rng.uniform(.72,1.2)),4,True,side=Z)
        for i in range(2):
            for z,r in [(.016,.206),(.344,.25)]:
                path = []
                for j in range(81):
                    a = j*tau/80
                    rad = r+(.006 if not i else -.006)*cos(a*20)
                    path.append((rad*cos(a),rad*sin(a),z+sin(a*20+i*pi)*.006))
                tube(f,path,.011,honey,5,True,side=Z)
        for s in (-1,1):
            p = [(s*(.25+.026*sin(pi*i/15)),.102*cos(pi*i/15),
                  .32+.16*sin(pi*i/15)) for i in range(16)]
            tube(f,p,.016,honey,7,side=X,cast=True)
        for j,(x,y,z,dx,dz,r) in enumerate([
                (-.108,-.127,.319,.056,.055,.07),(.018,-.203,.313,.05,.101,.063),
                (.154,-.118,.33,-.068,.095,.063),(-.079,-.219,.415,.029,.112,.066),
                (.079,-.168,.432,.024,-.062,.081),(.017,-.133,.533,-.139,-.047,.063),
                (-.172,-.099,.409,.04,.152,.055)]):
            p = V((x,y,z))
            g,h = axis_frame(f,p,p+V((dx,.344,dz)),X)
            log(g.at((0,0,0),rng.uniform(-1.6,1.6)),r,h,j in (0,2,4,6))
    with thing("kindling",f.at((-.065,-.373,0),.847),"place_fire") as g:
        for i in range(3):
            u = g.at((rng.uniform(-.041,.051),-.146,.046+i*.013),rng.uniform(-.153,.125))
            log(pitched(u,(.076*i,0,0),-pi/2),.053-i*.007,.281+.047*i,True)


def build(f):
    # The row stays on the narrow ledge in front of the projecting flue.
    shelf = f.at((0,-.558,1.472))
    with thing("cup",shelf.at((-.228,-.013,0),.024),"place_fire") as g:
        cup(g)
    for j,x in enumerate((-.704,.211)):
        a = .128 if not j else -.081
        with thing(("crystal_medal","mining_medal")[j],shelf.at((x,-.017,0),a),
                   "place_fire") as g:
            medal(g,j)
    with thing("library",shelf.at((.433,.034,0)),"place_fire") as g:
        books(g,"chronicle",[(.093,.204,.378),(.069,.17,.284),(.07,.184,.324),
                             (.082,.2,.386),(.062,.178,.326),(.058,.171,.289)],
              [0,1,2,3,4,5],[0.,0.,.019,0,.01,-.188])
    basket(f.at((-1.283,-.737,0),-.109))
    irons(f.at((1.242,-.669,0),-.291))
