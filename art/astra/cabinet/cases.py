"""The large mineral cabinet, its ivy and the three recessed bays.
For the smaller jeweller's display see goldsmith.py.
"""
from craft import *


def ivy_leaf(f, p, a, length, col):
    # Three lobes, one folded ridge, curved leaf tip and five pale veins.
    g = lean(f,p,a)
    def pt(x,z):
        y = -.012 - .16*z + .13*abs(x) - .12*abs(z*z)
        return V((x*length,y*length,-z*length))
    mid = pt(0,.39)-Y*.043*length
    shape = [(0,.106),(.247,0),(.378,.071),(.349,.241),(.542,.303),
             (.404,.506),(.246,.533),(.22,.703),(0,1.08)]
    shape = shape + [(-x,z) for x,z in reversed(shape[1:-1])]
    loop = [pt(x,z) for x,z in shape]
    for i,(l,r) in enumerate(zip(loop,loop[1:]+loop[:1])):
        x,z = shape[i]
        xx,zz = shape[(i+1)%len(shape)]
        col1 = tint(col,1.18 if i in (0,1,3,7,10,14) else 1.)
        panel(g,[r,l,mid],col1,Z,uv=[(xx*.89+.5,zz*.91),(x*.89+.5,z*.91),(.5,.36)],
              density=.51)
    for i in [1,4,8,12,15]:
        d = loop[i]-mid
        w = V((d.z,0,-d.x)).normalized()*length*.016
        panel(g,[mid+w-Y*.001,mid-w-Y*.001,loop[i]-Y*.001],tint(col,1.65),d,
              density=.16,cast=False)


def ivy(f, vines, scale=1.0):
    """The same plant is trained over a rail in the glass bay."""
    for j,path in enumerate(vines):
        length = sum((V(a)-V(b)).length for a,b in zip(path,path[1:]))
        line = curve(path,max(4,round(length/(.089*scale))))
        tube(f,line,.0045*scale,tint(MOSS,1.23),4,density=.22)
        for k,p in enumerate(line[1:]):
            hand = 1 if (k+j)%2 else -1
            r = rng.uniform(.108,.177)*scale*(1.-.33*k/len(line))
            g = f.at(p,rng.uniform(-.54,.46))
            g = pitched(g,(0,0,0),rng.uniform(-.43,.67))
            ivy_leaf(g,(0,-.01,0),hand*rng.uniform(.26,1.11),r,
                     tint(("Leaf",(.202,.305,.162)),rng.uniform(.77,1.29)))


def flowerpot(f):
    lathe(f,[(0,.108),(.014,.116),(.032,.114),(.139,.15),(.16,.15),(.167,.136),
             (.147,.124)],COPPER,20)
    for z,r in [(.008,.113),(.126,.15),(.153,.152)]:
        disc(f,z,.006,r,BLUED,20,cast=False)
    disc(f,.147,.011,.126,COCOA,14)
    vines = []
    for i in range(10):
        a = i*tau/10
        x,y = cos(a),sin(a)
        h = rng.uniform(.257,.373)
        reach = rng.uniform(.183,.298)
        vines.append([(0,0,.142),(.112*x,.116*y,h+.025),
                      (.163*x,.157*y,h),(x*reach,y*reach,rng.uniform(.13,.281))])
    vines.extend([
        [(0,0,.18),(-.28,-.078,.46),(-.42,-.14,.216),(-.4,-.17,-.61),(-.334,-.15,-.876)],
        [(-.016,0,.2),(-.036,-.32,.314),(-.23,-.369,.019),(-.32,-.35,-.54)],
        [(0,0,.144),(.19,-.137,.32),(.161,-.338,-.056),(.236,-.305,-.234)]])
    ivy(f,vines)


def post(f, x, y, z0, z1):
    g = f.at((x,y,z0))
    h = z1-z0
    rect(g,.107,.095,0,h,HEART,.008,density=1.15)
    for z,h1,d,w in [(0,.064,.125,.146),(.063,.021,.111,.126),
                      (h-.146,.115,.106,.116),(h-.04,.04,.121,.136)]:
        rect(g,w,d,z,h1,OAK,.005)
    for u in (-.033,.0,.033):
        box(g,(u-.006,u+.006),(-.055,-.047),(.105,h-.176),RUSSET,.003,density=.87)
    for z in (.082,h-.154):
        rect(g,.122,.109,z,.008,PATINA,.002,density=.41)


def stones(f):
    g = f.at((0,-.336,0))
    with thing("mineral_case",g,"place_stones"):
        lip(g,2.638,.519,0.,HEART,[(.061,.049),(.054,.034),(.031,.029),(.009,.025)])
        rect(g,2.63,.526,.104,.736,BROWN,density=.71)
        for x in (-1.258,1.258):
            post(g,x,-.243,.084,.898)
            # Deep fielded sides, visible through the adjoining wall's view.
            side = g.at((x,.0,0),pi*.5 if x>0 else -pi*.5)
            box(side,(-.253,.253),(-.066,-.055),(.148,.842),HEART,.004)
            moulding(side,0,-.066,.487,.477,.645,.042,.022,OAK,.006)
        for x in (-.604,0,.604):
            box(g,(x-.014,x+.014),(-.294,-.241),(.118,.846),HEART,.004)
        for x in (-1.336,1.336):
            box(g,(x-.034,x+.034),(-.30,-.226),(.077,.842),RUSSET,.009)
        # One drawer, one pivot. A slightly prouder lip breaks the grid.
        for col in range(4):
            for row in range(5):
                x = (col-1.5)*.604
                z = .202+row*.142
                y = -.296-rng.uniform(.0,.004)-(.019 if col==1 and row==3 else 0)
                b = g.at((x,y,z))
                with thing("sample_drawer_%02d"%(row*4+col+1),b):
                    drawer(b,.568,.136,.466,.007)
        lip(g,2.653,.548,.836,HEART,[(.018,.021),(.046,.044),(.023,.018)])
        box(g,(-1.35,1.35),(-.325,-.306),(.874,.884),BLUED,.002,density=.55)
        # The back is real narrow walnut boarding in three frames.
        box(g,(-1.328,1.328),(.229,.255),(.907,2.4),BROWN,.003)
        for i in range(15):
            x = -.168*7+.168*i
            box(g,(x-.083,x+.083),(.198,.23),(.915,2.396),
                tint(HEART,rng.uniform(.58,.78)),.002,density=1.7)
        for x in (-1.243,-.42,.42,1.243):
            box(g,(x-.022,x+.022),(.167,.217),(.906,2.4),HEART,.005)
            if abs(x)<1.:
                box(g,(x-.012,x+.012),(-.288,.199),(.916,2.381),BROWN,.003)
                box(g,(x-.017,x+.017),(-.303,-.265),(.919,2.364),PATINA,.003,density=1.)
                for d in (-.011,.011):
                    box(g,(x+d-.004,x+d+.004),(-.307,-.300),(.922,2.362),BLUED,.002,density=.6)
        for x in (-1.28,1.28):
            post(g,x,.178,.912,2.414)
            post(g,x,-.253,.894,2.404)
            a = g.at((x,0,0))
            for z in (.942,2.325):
                box(a,(-.053,.053),(-.243,.181),(z-.027,z+.027),HEART,.003)
            s = 1 if x>0 else -1
            # Carved garland clear of the glass, under the cornice.
            shape = [(x,2.398),(x-s*.364,2.398),(x-s*.364,2.326),
                     (x-s*.268,2.31),(x-s*.179,2.278),(x-s*.127,2.24),
                     (x-s*.083,2.17),(x-s*.058,2.071),(x,2.06)]
            profile(g,shape,(-.284,-.256),RUSSET,.006)
            spray(g,[(x-s*.072,-.291,2.137),(x-s*.093,-.296,2.318),(x-s*.344,-.291,2.358)],
                  8,.054,tint(COPPER,1.31),.005)
        # Four stepped mouldings and a narrow iron edge, 2.80 by 2.50.
        lip(g,2.65,.53,2.355,HEART,[(.001,.053),(.021,.036),(.047,.016),(.075,.04)])
        box(g,(-1.397,1.397),(-.347,-.321),(2.47,2.481),BLUED,.001)
        box(g,(-1.336,1.336),(-.293,-.278),(2.394,2.414),RUSSET,.002)
        for i,x in enumerate((-.84,0,.84)):
            # Local Z up. The cushion centre points toward the room centre.
            h = .232 if i==1 else .108
            base = g.at((x,-.035,.919))
            with thing("plinth_"+str(i),base):
                rect(base,.737,.393,0,h-.049,HEART,.011,density=1.44)
                rect(base,.744,.401,.006,.014,PATINA,.002)
                rect(base,.726,.39,h-.067,.019,BLUED,.004)
                if i==1:
                    moulding(base,0,-.196,.094,.657,.099,.009,.006,COPPER)
                    for dx in (-.251,.251):
                        bead(base,(dx,-.205,.094),.015,BLUED)
                cushion(base.at((0,0,h-.051)),.721,.385,.051,VELVET,None)
                with thing("seat_"+str(i),base.at((0,0,h),-atan2(x,3.694))):
                    pass
                # A cut rests in a separate little cradle. It is hidden
                # until there is such a stone, and does not shadow a bare pad.
                with thing("cradle_"+str(i),base.at((0,0,h))):
                    c = base.at((0,0,h))
                    lathe(c,[(0,.134),(.017,.14),(.021,.124),(.035,.117),(.041,.082),(.054,.078),
                             (.082,.044),(.146,.027),(.158,.055),(.168,.065)],BLUED,16,cast=False)
                    disc(c,.109,.017,.041,COPPER,16,cast=False)
                    for s in (-1,1):
                        wire = curve([(s*.038,0,.025),(s*.226,0,.038),
                                      (s*.121,0,.208),(s*.181,0,.295)],9)
                        tube(c,wire,.009,STEEL,6)
                        bead(c,wire[-1],.017,BLUED)
            downlight(g.at((x,-.075,2.355)),"case"+str(i),(.96,.611,.289),2.16,.075)
            # Hinge axis goes through the left stile of each door.
            hinge = g.at((x-.407,-.277,.922))
            with thing("glass_door_"+str(i),hinge):
                panel(hinge,[(0.,0,0),(.816,0,0),(.816,0,1.432),(0.,0,1.432)],
                      GLASS,X,[(0.,1.),(1.,1.),(1.,0.),(.0,.0)],cast=False)
                # The pull and the moving leaves of the hinges travel
                # with the glass. The barrels stay on the timber stile.
                with thing("cabinet_pull_"+str(i),hinge.at((.748,-.007,.196))) as pull:
                    box(pull,(-.016,.016),(-.009,.004),(-.047,.047),PATINA,.006)
                    for z in (-.033,.033):
                        bead(pull,(0,-.013,z),.006,STEEL,6)
                    rod(pull,(0,-.006,0),(0,-.037,0),.011,BLUED,9,cast=False)
                    ball(pull,(0,-.041,0),.019,STEEL,10,False)
                    for z in (.186,1.204):
                        box(hinge,(.009,.071),(-.016,.001),(z-.012,z+.012),COPPER,.004)
                        bead(hinge,(.056,-.017,z),.007,BLUED,7)
            for z in (.186,1.204):
                disc(hinge.at((.008,-.022,z)), -.046,.092,.012,BLUED,9,cast=False)
            for z in (.93,2.343):
                box(g,(x-.413,x+.413),(-.295,-.26),(z-.009,z+.009),COPPER,.003,cast=False)
        for s in (-1,1):
            a = g.at((s*1.287,0,.96),s*pi/2)
            with thing("glass_return_"+("r" if s>0 else "l"),a):
                panel(a,[(-.23,0,0),(.19,0,0),(.19,0,1.395),(-.23,0,1.395)],
                      GLASS,X,[(0.,1.),(1.,1.),(1.,0.),(0.,0.)],cast=False)
        top = g.at((-1.083,-.021,2.50))
        with thing("ivy",top):
            flowerpot(top)
        books(g.at((.63,-.044,2.50),-.073),"catalogue",
              [(.078,.209,.312),(.093,.248,.365),(.082,.237,.33),(.063,.227,.303),(.072,.24,.315)],
              [0,4,1,3,2],[.077,0,0,0,-.128])


def bays(f):
    """The frame actually crosses a hole in the plaster. At the back of
    each reveal there is dark velvet with two shoots embroidered on it."""
    with thing("recess",f.at((0,0,1.325)),"place_niche_1"):
        box(f,(-1.035,1.035),(.461,.501),(1.369,2.247),BROWN,.002,density=.3)
        for i,x in enumerate((-.65,0.,.65)):
            u = f.at((x,0,0))
            box(u,(-.322,.322),(.421,.469),(1.394,2.225),tint(INK,1.88),.002,density=1.53)
            for side in (-1,1):
                for k in range(2):
                    spray(u,[(side*.271,.413,1.435),(side*.222,.411,1.58),
                             (side*(.256-.127*k),.412,1.807-.147*k)],6-k,
                          .06-.009*k,PATINA,.0048)
            # Deliberately show the whole barrel return, from the front
            # fillet past the downlight to the fabric on the back wall.
            def arc(r):
                return [(r*cos(pi*j/22),1.884+r*sin(pi*j/22)) for j in range(23)]
            for r,w,y,mat in [(.302,.034,(-.051,.445),tint(HEART,1.10)),
                              (.298,.031,(-.098,-.047),RUSSET),
                              (.322,.012,(-.109,-.096),LIGHT),
                              (.281,.011,(-.091,-.084),BLUED)]:
                sweep(u,arc(r),w,y,mat,density=1.18)
                for side in (-1,1):
                    box(u,(side*r-w*.5,side*r+w*.5),y,(1.406,1.885),mat,.002)
            ar = arc(.31)
            for a,b in zip(ar,ar[1:]):
                panel(u,[(a[0],-.077,a[1]),(a[0],-.077,2.223),
                         (b[0],-.077,2.223),(b[0],-.077,b[1])],HEART,X,density=1.2)
            for side in (-1,1):
                spray(u,[(side*.307,-.114,1.999),(side*.295,-.114,2.141),
                         (side*.108,-.113,2.207)],7,.048,BLUED,.0044)
            downlight(u.at((0,.061,2.164)),"alcove"+str(i),(.174,.121,.072),1.29,.064)
        for x in (-.975,-.325,.325,.975):
            g = f.at((x,-.097,0))
            box(g,(-.034,.034),(.018,.541),(1.386,2.23),HEART,.005)
            rect(g,.083,.086,1.409,.061,OAK,.006)
            lathe(g,[(1.464,.038),(1.887,.042)],OAK,24,False,flutes=.101)
            for z,r in [(1.477,.044),(1.869,.049)]:
                lathe(g,[(z-.016,r*.87),(z-.011,r),(z,r),(z+.006,r*.83),(z+.009,r),
                         (z+.018,r),(z+.021,r*.8)],BLUED,14)
            if abs(x)>.5:
                box(g,(-.064,.064),(.031,.53),(1.383,2.237),HEART,.006)
        # Deep shelf and crown tie the three bays together.
        lip(f.at((0,.142,0)),2.119,.574,1.31,HEART,[(.063,.028),(.036,.024),(.014,.038),(.0,.022)])
        lip(f.at((0,.154,0)),2.099,.546,2.194,OAK,[(.003,.036),(.031,.027),(.056,.026),(.072,.014)])
        for z,y,l in [(1.341,-.199,1.109),(1.395,-.163,1.06),(2.276,-.18,1.106)]:
            box(f,(-l,l),(y,y+.023),(z-.004,z+.004),COPPER,.002)
    for i,x in enumerate((-.65,0.,.65)):
        g = f.at((x,.13,1.412))
        with thing("niche_pad_"+str(i),g,"place_niche_"+str(i)):
            rect(g,.44,.319,0,.017,PATINA,.004)
            rect(g,.412,.304,.017,.015,BLUED,.005)
            rect(g,.413,.303,.032,.011,STEEL,.002)
            cushion(g.at((0,0,.043)),.41,.295,.045,VELVET,None)
