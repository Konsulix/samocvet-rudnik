"""What the miner leaves at the threshold after the last climb home."""
from craft import *

SNOW = ("Wool",(.936,.949,1.))
TWEED = ("Wool",(.296,.288,.265))
LINING = ("Wool",(.566,.488,.371))
BRIDLE = ("Hide",(.408,.262,.156))
PITCH = ("Hide",(.132,.076,.061))


def drift(f,x,y,z,length,w,n):
    # Small irregular crumbs of melting snow, broken at the soles.
    for j in range(n):
        p = x+rng.uniform(-length,length),y+rng.uniform(-w,w),z
        radius = rng.uniform(.002,.017)
        if j>n*.54: radius *= .51
        g = f.at(p,rng.random()*tau)
        loop = [(cos(i*tau/5)*radius,sin(i*tau/5)*radius*.766,.001) for i in range(5)]
        for i in range(5):
            panel(g,[loop[i-1],loop[i],(radius*.19,0,radius*.739)],
                  tint(SNOW,rng.uniform(.799,1.095)),X,density=.5,cast=False)


def buckle(g,w,h):
    path = [(x,-.011,z) for x,z in rounded(w/2,h/2,.01,2)]
    tube(g,path+[path[0]],.005,BLUED,6,True)
    rod(g,(0,-.013,h/2),(0,-.011,-.006),.0035,STEEL,6,cast=False)
    for i in range(2):
        bead(g,(0,-.007,-.048-i*.026),.004,PITCH,6)


def boot(g,hide):
    # Foot centre below the ankle, heel to +Y, toes facing the room.
    def ring(x,y,r,d,z,flare=.0):
        a = [i*tau/16 for i in range(16)]
        return [(x+cos(t)*(r-flare*sin(t))*(1.07-.07*cos(t)**2),
                 y+d*sin(t),z) for t in a]
    sole = [ring(0,-.096,.089,.198,.007,.008),ring(0,-.096,.096,.2,.031,.009),
            ring(0,-.096,.093,.198,.043,.012)]
    join_rings(g,sole,PITCH,.78)
    tube(g,sole[2]+[sole[2][0]],.005,BRIDLE,4,True,side=Z)
    for x in (-.05,.05):
        for j in range(5):
            y = -.212+j*.06
            box(g,(x-.03,x+.03),(y-.016,y+.016),(0,.018),BLACK,.003)
    a = [ring(0,-.096,.092,.196,.041,.013),ring(0,-.096,.089,.19,.076,.01),
         ring(0,-.084,.081,.162,.109,.011),ring(.0,-.034,.079,.123,.14,.006),
         ring(0,-.019,.077,.104,.177),ring(-.006,-.013,.079,.095,.193),
         ring(.003,-.012,.076,.091,.215),ring(-.004,-.003,.081,.091,.266),
         ring(-.004,.003,.084,.093,.277),ring(0,.004,.087,.096,.329),
         ring(0,.007,.094,.101,.368),ring(0,.007,.077,.082,.364),ring(0,0,.068,.071,.241)]
    join_rings(g,a,hide,.925)
    join_rings(g,[ring(0,.005,.093,.102,.331),ring(0,.008,.103,.112,.341),
                  ring(0,.008,.103,.109,.37),ring(0,.008,.098,.103,.386),
                  ring(0,.008,.069,.077,.373),ring(0,.008,.062,.073,.329)],
               LINING,.92,caps=False)
    disc(g,.306,.005,.071,PITCH,14)
    # A separate tongue under the crossing laces.
    eyes = [(-.183,.128),(-.143,.156),(-.115,.183),(-.106,.215),
            (-.106,.242),(-.103,.269),(-.099,.302),(-.097,.329)]
    tube(g,[(0,y+.024,z) for y,z in eyes],.043,COCOA,7,side=X)
    for s in (-1,1):
        p = [(s*.041,y,z) for y,z in eyes]
        tube(g,p,.0085,BRIDLE,6,side=X)
        for k,pos in enumerate(p):
            x,y,z = pos
            bead(g,(x,y-.005,z),.009,PATINA,7)
            if k>0:
                u,v = eyes[k-1]
                tube(g,[(x,y-.014,z),(0,(y+u)*.5-.029,(z+v)*.5),
                        (-x,u-.012,v)],.0037,LINING,4,side=Y)
    seam = [(x,y,z+.003) for x,y,z in a[2][:3]+a[2][6:]]
    tube(g,seam,.004,BRIDLE,5,side=Z)
    drift(g,0,-.25,.094,.049,.015,8)


def satchel(g):
    # Feet and the main gusseted case of worn russet leather.
    rect(g,.416,.182,0,.342,SADDLE,.036,segments=3,density=1.38)
    for s in (-1,1):
        side = g.at((s*.193,0,.159),s*pi/2)
        box(side,(-.078,.078),(-.022,.0),(-.149,.139),COCOA,.009)
        for j in (-1,1):
            box(side,(j*.022-.013,j*.022+.013),(-.027,-.016),(-.126,.113),SADDLE,.008)
        circle(pitched(side,(0,-.026,.111),pi/2),(0,0,0),.029,.006,PATINA,14,5)
    path = [(-.198,.319),(-.194,.197),(-.169,.153),(-.055,.141),
            (0,.107),(.056,.141),(.171,.155),(.197,.201),(.199,.316)]
    profile(g,path,(-.112,-.093),BRIDLE,.008)
    tube(g,[(x,-.113,z) for x,z in path],.0044,COCOA,5)
    # Curved flap and handle wrapped around the iron core.
    cross = [(-.112,.276),(-.111,.311),(-.091,.342),(-.05,.357),
             (.047,.357),(.081,.344),(.092,.311)]
    for (u,z),(v,t) in zip(cross,cross[1:]):
        panel(g,[(-.199,u,z),(.199,u,z),(.199,v,t),(-.199,v,t)],BRIDLE,X,density=1.31)
    for s in (-1,1):
        tube(g,[(s*.198,y,z) for y,z in cross],.005,COCOA,5,side=X)
        x = s*.121
        for y in (-.11,.104):
            box(g,(x-.02,x+.02),(y-.008,y+.008),(.02,.312),COCOA,.004)
        for x1 in (x-.019,x,x+.019):
            tube(g,[(x1,y-.003,z+.002) for y,z in cross],.005,COCOA,5,side=X)
        box(g,(x-.021,x+.021),(-.129,-.113),(.066,.295),SADDLE,.004)
        buckle(g.at((x,-.127,.168)),.057,.059)
        for z in (.248,.041):
            bead(g,(x,-.13,z),.007,COPPER,7)
        ring = pitched(g,(s*.094,-.009,.372),pi/2)
        circle(ring,(0,0,0),.025,.006,BLUED,13,5)
    strap = curve([(-.105,0,.371),(-.111,0,.47),(.132,0,.47),(.095,0,.367)],11)
    tube(g,strap,.018,COCOA,7,side=Y,cast=True)
    bead(g,(0,-.113,.179),.034,PATINA,12)
    bead(g,(0,-.131,.179),.022,BLUED,12)


def coir(f):
    grass = ("Wool",(.367,.215,.126))
    with thing("doormat",f,"place_door"):
        rect(f,1.114,.598,0,.021,tint(COCOA,.84),.009)
        rect(f,1.079,.573,.018,.009,grass,.004)
        for h in (.0,.026):
            welt(f,1.026-h,.533-h,.028,.071,.007,tint(SADDLE,.613),4)
        for j in range(38):
            x = (j-18.5)*.024
            for s in (-1,1):
                u = x-.018*s
                beam(f,(u,-.218*s,.027),(x+.017*s,0,.027),.014,.005,
                     tint(grass,rng.uniform(.864,1.247)),.001,cast=False,density=.47)
        for s in (-1,1):
            for i in range(30):
                y = i*.018-.269
                rod(f,(s*.54,y,.012),(s*rng.uniform(.582,.621),y+.008,.005),
                    .005,grass,5,cast=False)
        drift(f,-.203,.089,.03,.17,.104,37)
        drift(f,.075,-.061,.031,.101,.068,25)
        drift(f,.087,.258,.029,.272,.05,47)


def coat(f):
    # A heavy lined coat from one peg. The shoulders have collapsed
    # towards the centre and the sleeves hang against the sides.
    with thing("coat",f):
        section = [(0,.213,.138),(.033,.216,.139),(.202,.208,.126),
                   (.47,.173,.104),(.54,.154,.095),(.603,.146,.114),
                   (.699,.163,.119),(.828,.16,.13),(.886,.104,.094),
                   (.931,.091,.079),(.96,.038,.053)]
        n = 32
        def p(j,i):
            z,a,b = section[i]
            angle = tau*j/n
            k = 1.+(.071+.1*(1.-z))*cos(angle*8+.643*sin(z*9))+sin(angle*5)*.064
            x = .037*sin(z*5)+k*a*cos(angle)
            y = -.113*(1.-z)**2+k*b*sin(angle)
            return V((x,y,z+.031*exp(-z*5)*sin(3*angle)+.008*cos(angle*3.1)))
        rings = [[p(j,i) for j in range(n)] for i in range(len(section))]
        join_rings(f,rings,TWEED,1.08)
        for i in (0,1):
            tube(f,rings[i]+[rings[i][0]],.007,tint(TWEED,1.427),5,side=Z)
        opening = [p(24,i) for i in range(len(section)-1)]
        tube(f,opening,.016,tint(TWEED,1.704),7,side=X)
        for i in range(2,8):
            q = p(24,i)
            bead(f,q-Y*.015,.014,BRONZE,8)
            rivet(f,q.x,q.y-.022,q.z,.008,BLUED,8)
        # A damp work coat. The belt is still buckled. The small
        # turnbacks and the collar are made of the same coarse wool.
        q = p(24,4)
        b = f.at((q.x,0,q.z))
        lathe(b,[(-.024,.175),(.024,.175)],COCOA,19,caps=False)
        buckle(b.at((.026,-.175,0)),.066,.051)
        for s in (-1,1):
            a = V((s*.083-.021,.042,.844))
            v = V((s*.213,-.097,.275-.056*s))
            middle = V((s*.174,-.097,.653))
            pts = curve([a,middle,V((s*.234,-.048,.522)),v],10)
            tube(f,pts,[.094,.093,.092,.081,.068,.071,.066,.059,.067,.067,.061],
                 tint(TWEED,.861),11,side=Y,caps=True,cast=True,density=1.07)
            tube(f,pts[-2:],.069,tint(TWEED,.74),10,side=Y,caps=True,cast=True)
            neck = curve([(-.036,.025,.942),(.084*s-.019,-.063,.908),
                          (s*.097,-.127,.865),(.017*s,-.144,.796)],10)
            lapel = [v+X*s*(.025+.042*sin(j*pi/10))-Y*.002-Z*j*.004
                     for j,v in enumerate(neck)]
            for a,b,c,d in zip(neck,neck[1:],lapel[1:],lapel):
                panel(f,[a,b,c,d][::s],tint(TWEED,1.2),Z)
            tube(f,lapel,.006,tint(TWEED,.7),5,side=X)


def muffler(f):
    with thing("scarf",f):
        # Both fringed ends hang from the same peg at different lengths.
        for s in (-1,1):
            def point(u,v):
                x = (u-.5)*(.105+.044*v)-.031*sin(v*6)+s*.047
                y = s*.042+.021*sin(u*6+v*5)-.067*v
                z = -.013-v*(.746+s*.113)-.043*(u-.5)*v
                return V((x,y,z))
            for j in range(18):
                for i in range(7):
                    q = [(i,j+1),(i+1,j+1),(i+1,j),(i,j)]
                    pts = [point(x/7,z/18) for x,z in q]
                    m = tint(PUTTY,.855 if s<0 else .711)
                    panel(f,pts,m,Z,density=.97)
                    panel(f,pts[::-1],m,Z,density=.56,cast=False)
            for i in range(14):
                a = point(i/13,1.)
                b = a-Z*rng.uniform(.058,.093)+X*.012
                rod(f,a,b,.004,tint(PUTTY,.83),4,cast=False)
        tube(f,curve([(-.062,-.041,-.137),(-.084,-.057,.128),
                      (.089,.076,.067),(.063,.039,-.118)],10),.061,tint(PUTTY,.82),9,side=Y,cast=True)


def hooks(wall):
    from fittings import lantern
    f = wall.at((-1.104,-.069,0))
    with thing("peg_rail",f,"place_door"):
        rect(f,.738,.064,1.653,.174,OAK,.011)
        box(f,(-.392,.392),(-.254,.064),(1.835,1.881),HEART,.008)
        box(f,(-.397,.397),(-.26,.051),(1.88,1.89),OAK,.004)
        for x in (-.297,.296):
            beam(f,(x,0,1.578),(x,-.184,1.843),.037,.033,IRON,.005)
        for x in (-.197,-.027,.179):
            bead(f,(x,-.037,1.745),.046,BRONZE,10)
            tube(f,curve([(x,0,1.732),(x,-.22,1.671),(x,-.183,1.779)],7),
                 .014,IRON,8,side=X,cast=True)
            ball(f,(x,-.183,1.778),.021,COPPER,10)
        coat(f.at((-.091,-.162,.774)))
        muffler(f.at((.21,-.162,1.742),-.128))
        with thing("felt_hat",f.at((-.131,-.122,1.891),-.321)) as hat:
            lathe(hat,[(0,.124),(.009,.186),(.022,.196),(.029,.192),(.032,.122),
                       (.044,.121),(.125,.108),(.152,.091),(.151,.074),(.139,.041)],COCOA,22)
            disc(hat,.039,.037,.122,SADDLE,22)
            box(hat,(-.024,.024),(-.127,-.12),(.04,.077),BLUED,.003)
            box(hat,(-.017,.017),(-.13,-.125),(.047,.071),SADDLE,.002)
        with thing("storm_lantern",f.at((.226,-.128,1.889))) as g:
            lathe(g,[(0,.099),(.021,.098),(.031,.084),(.051,.046),(.084,.048)],
                  BRONZE,12)
            lantern(g,.229)
            source("storm_lamp",g((0,0,.226)),(.429,.248,.096),.086,.199,0,2.185)


def snowshoe(f):
    # Bent ash frame, hide cross-lacing. Returns are narrower towards
    # the heel. The toe and heel bindings turn out towards the player.
    def width(t):
        return .047+.106*sin(t*pi)**.613+.019*sin((t-.36)*pi)
    def p(t,u):
        return V((u*width(t),-.056*t**7,t*1.155+.012))
    path = [p(i/22.,-1) for i in range(23)]
    path += curve([path[-1],(-.031,-.088,1.278),(.026,-.088,1.278),p(1,1)],12)[1:-1]
    path += [p(i/22.,1) for i in range(22,-1,-1)]
    tube(f,path,.019,LIGHT,7,side=Y,cast=True)
    for i in range(1,20):
        t = i/20
        a,b = p(t,-1),p(t,1)
        if i in (5,13,16):
            beam(f,a,b,.027,.039,RUSSET,.004,side=Y)
        for s in (-1,1):
            d = p(t,s)
            tube(f,[d+Z*.013,d-Y*.019,d-Z*.013],.005,SADDLE,4,side=X)
            if i>=17: continue
            e = p((i+3)/20,-s)
            rod(f,d,e,.0045,tint(PUTTY,.81),5,cast=False)
    for j in (-1,0,1):
        a,b = p(.095,.666*j),p(.95,.666*j)
        tube(f,[a,(a+b)*.5+Y*.017,b],.004,PUTTY,4,side=X)
    for t in (.095,.95):
        rod(f,p(t,-1),p(t,1),.01,BRIDLE,6)
    # Metal rivets through the fore stay.
    for s in (-1,1):
        bead(f,p(.95,s)-Y*.019,.009,BLUED,6)
    box(f,(-.063,.063),(-.027,-.004),(.421,.709),COCOA,.014)
    for z in (.489,.664):
        path = [(.087*cos(t*pi/10),-.028-.097*sin(t*pi/10),z) for t in range(11)]
        tube(f,path,.021,SADDLE,5,side=Z,cast=True)
        buckle(f.at((0,-.126,z)),.05,.048)
    for t in (.086,.171,.762,.888,.948):
        for s in (-1,1):
            a = p(t,s)
            rod(f,a-Z*.023,a+Z*.023,.022,BRIDLE,7)
            bead(f,a-Y*.022,.006,BLUED,6)
    box(f,(-.039,.039),(-.021,.021),(.001,.065),BRONZE,.006)


def pick(f):
    with thing("pickaxe",f,"place_door"):
        lathe(f,[(0,.034),(.026,.037),(.141,.026),(.755,.029),(.883,.034),
                 (.967,.031)],OAK,10,False)
        for z in (.051,.075,.097,.119,.142,.163,.184,.205):
            disc(f,z,.023,.032,COCOA,10)
        path = curve([(-.269,0,.817),(-.156,0,.942),(.109,0,.983),(.281,0,.802)],15)
        tube(f,path,[.028,.033,.036,.036,.039,.044,.05,.058,.056,
                     .047,.044,.035,.027,.021,.013,.003],IRON,6,side=Y,
             smooth=False,cast=True,caps=True)
        box(f,(-.062,.062),(-.051,.051),(.883,.976),BRONZE,.012)
        bead(f,(.0,-.052,.931),.022,BLUED,8)
        tube(f,path[:3],.036,tint(IRON,1.569),6,side=Y,smooth=False,caps=True)
        disc(f,.838,.043,.039,IRON,12)
        disc(f,.829,.013,.04,COPPER,12)


def build(wall):
    hooks(wall)
    coir(wall.at((.036,-.465,0)))
    for i in range(2):
        a = wall.at((-1.341+.201*i,-.268-.068*i,0),(.059,.321)[i])
        with thing("boot_"+str(i+1),a,"place_door"):
            boot(a,tint(COCOA,1.24 if i==0 else .954))
    with thing("satchel",wall.at((-.752,-.306,0),.288),"place_door") as g:
        satchel(g)
    for i in range(2):
        a = wall.at((.907+.302*i,-.352-.03*i,0),.039-i*.12)
        a = lean(pitched(a,(0,0,0),-.201),(.0,0,0),.08+i*.018)
        with thing("snowshoe_"+str(i+1),a,"place_door"):
            snowshoe(a)
    pick(lean(pitched(wall.at((1.421,-.688,.008),-.517),(0,0,0),-.219),
              (0,0,0),-.34))
    with thing("melt",wall.at((0,0,0)),"place_door"):
        drift(wall,-1.242,-.639,.0,.194,.104,92)
        drift(wall,1.094,-.416,.0,.261,.137,62)
