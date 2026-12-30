"""The warm corner of the glass bay. All coordinates above its raised deck."""
from craft import *
from cases import ivy

FLEECE = ("Wool",(.512,.456,.380))
OCHRE = ("Wool",(.844,.495,.157))
SAGE = ("Leaf",(.249,.359,.213))


def cushion_top(f,w):
    # Buttons pull the velvet down. Follow the folds all the way to
    # the piping, leaving no hard square corners in the padding.
    n,m = 34,16
    def point(u,v):
        x,y = u/w+.5, v/.452+.5
        a,b = (x*5-.5),(y*2-.5)
        d = (a-round(a))**2+(b-round(b))**2
        folds = (1-abs(sin(pi*(a+b))))**3 + (1-abs(sin(pi*(a-b))))**3
        z = .506+.047*(sin(pi*x)*sin(pi*y))-.034*exp(-d*15)-folds*.0044
        z -= .013*(cos(x*5*pi)**4+cos(y*2*pi)**4)
        return V((u,v,z))

    def p(i,j):
        return point((i/n-.5)*w,(j/m-.5)*.452)
    def normal(i,j):
        return (p(i+1,j)-p(i-1,j)).cross(p(i,j+1)-p(i,j-1)).normalized()
    for i in range(n):
        for j in range(m):
            verts = [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
            for tri in (verts[:3],verts[2:]+verts[:1]):
                panel(f,[p(*a) for a in tri],tint(VELVET,1.18),X,density=.957,
                      normals=[normal(*a) for a in tri])
    border = [p(i,0) for i in range(n)]+[p(n,j) for j in range(m)]
    border += [p(i,m) for i in range(n,0,-1)]+[p(0,j) for j in range(m,0,-1)]
    rings = []
    for z,scale in [(.41,.999),(.444,1.035),(.469,1.02)]:
        rings.append([(p.x*scale,p.y*scale,z) for p in border])
    join_rings(f,rings+[border],VELVET,.81,False)
    welt(f,w*1.017,.459,.429,.026,.0068,BLUED)
    for i in range(5):
        for j in range(2):
            q = point((i-2)*w/5,(j-.5)*.226)
            g = f.at(q)
            lathe(g,[(-.003,.015),(.005,.014),(.009,.011)],tint(VELVET,.71),7,cast=False)


def settle(f,name,w):
    with thing(name,f):
        for x in (-w/2+.065,w/2-.065):
            for y in (-.163,.163):
                g = f.at((x,y,0))
                rect(g,.089,.092,0,.411,HEART,.007)
                rect(g,.093,.095,.023,.008,BRONZE,.002)
        rect(f,w-.036,.393,.065,.315,HEART,.006)
        for z in (.057,.351):
            lip(f,w-.028,.434,z,OAK,[(.012,.046),(-.001,.013)])
        for x in (-1,1):
            box(f,(x*w*.5-.006,x*w*.5+.006),(-.187,.187),(.119,.349),OAK,.004)
        for s in (-1,1):
            x = s*w*.235
            b = w*.408
            box(f,(x-b*.5,x+b*.5),(-.208,-.193),(.118,.341),OAK,.004)
            moulding(f,x,-.205,.232,b,.231,.028,.017,RUSSET,.004)
        moulding(f.at((-w/2,0,0),-pi/2),0,-.004,.232,.367,.229,.032,.016,OAK)
        cushion_top(f,w)


def throw(f):
    # A striped woollen blanket has slid from the seat onto the boards.
    with thing("throw",f):
        path = [(.15,.559),(.081,.566),(.012,.563),(-.051,.577),(-.12,.555),
                (-.204,.529),(-.245,.503),(-.264,.447),(-.27,.345),(-.281,.218),
                (-.296,.116),(-.312,.078),(-.324,.061),(-.332,.046),(-.349,.032),
                (-.391,.018),(-.438,.017)]
        def fold(i,j):
            y,z = path[j]
            u = i/29.
            a = u*21.-j*.088
            d = max(0.,min(1.,(j-4)*.391))
            x = (u-.5)*(.455+.123*d)+.061*sin(j*.227-.315)
            x += .017*cos(a)*sin(j*.151)
            h = (.031*sin(a)+.008*sin(3.1*a)-.021*cos(u*9.))
            y += h*d-.031*d - .054*abs(u-.2)**1.39
            z += abs(h)*(.81-.59*d)+sin(a*.5)*d*z*.105
            return V((x,y,z))
        def normal(i,j):
            return ((fold(i+1,j)-fold(i-1,j)).cross(
                fold(i,max(0,j-1))-fold(i,min(len(path)-1,j+1)))).normalized()
        for i in range(29):
            for j in range(len(path)-1):
                m = (tint(FLEECE,.72) if j in (10,12,15) else SILK if j in (9,11,13) else FLEECE)
                a,b,c,d = (i,j),(i+1,j),(i+1,j+1),(i,j+1)
                for tri in ((b,a,d),(b,d,c)):
                    panel(f,[fold(*p) for p in tri],m,Y,density=.971,normals=[normal(*p) for p in tri])
        for i in range(30):
            p = fold(i,len(path)-1)
            q = V((p.x+rng.uniform(-.046,.043),p.y-rng.uniform(.072,.113),.012))
            tube(f,[p,(p+q)*.5+Z*.009,q],.006,SILK,4,side=X)
        for i in (0,29):
            tube(f,[fold(i,j) for j in range(len(path))],.006,SILK,5,side=X)


def tripod(deck):
    f = deck.at((.158,1.637,0))
    with thing("telescope",f,"place_garden"):
        # Three splayed octagonal legs, shoes filed level at the floor,
        # brass ferrules, struts and a hub just below the pivot.
        for j in range(3):
            a = tau*j/3+.199
            u = V((cos(a),sin(a),0))
            p,q = u*.419+Z*.009,u*.071+Z*.98
            g,h = axis_frame(f,p,q,Y)
            lathe(g,[(.008,.031),(h-.062,.044),(h,.04)],RUSSET,10,
                  False,density=.97,flutes=.06)
            lathe(g,[(.004,.043),(.022,.042),(.069,.038),(.083,.039)],BLUED,12)
            lathe(g,[(h-.091,.047),(h-.076,.049),(h-.067,.046),(h,.046)],BLUED,12)
            s = (p+q)*.5-Z*.119+u*.039
            rod(f,(0,0,s.z),s,.012,BLUED,9)
            ball(f,s,.038,PATINA,10)
            bead(f,s-Y*.026,.018,STEEL)
        lathe(f,[(.318,.042),(.326,.047),(.357,.036),(.398,.036),(.411,.042),
                 (.42,.023),(.944,.02),(.961,.092),(.973,.119),(.998,.12),
                 (1.01,.077),(1.044,.051),(1.076,.046)],BLUED,16)
        for z,r in [(.979,.118),(1.015,.082),(1.066,.051)]:
            circle(f,(0,0,z),r,.006,BRONZE,16,5)
        head = f.at((0,0,1.227),.51)
        with thing("azimuth",head):
            arc = [(.15*sin(-1.772+i*3.544/18.),0,-.15*cos(-1.772+i*3.544/18.))
                   for i in range(19)]
            tube(head,arc,.022,BLUED,6,side=Y,smooth=False,cast=True,caps=True)
            rod(head,(0,-.134,0),(0,.124,0),.026,BRONZE,10)
            for s in (-1,1):
                side,l = axis_frame(head,(0,s*.044,0),(0,s*.114,0),Z)
                lathe(side,[(0,.068),(.029,.069),(.039,.052),(.043,.056),
                            (.059,.052),(.066,.028),(.088,.022)],BLUED,14)
            bead(head,(0,-.136,0),.029,STEEL,10)
            # Objective and focuser turn about the same pin. A broader
            # leather hand-grip interrupts the brass draw tubes.
            optic = lean(head,(0,0,.044),1.103)
            with thing("barrel",optic):
                turn = [(-.72,.035),(-.707,.039),(-.691,.038),(-.685,.03),(-.492,.031),
                        (-.486,.044),(-.362,.045),(-.351,.057),(.032,.065),(.042,.072),
                        (.237,.077),(.247,.084),(.52,.087),(.531,.093),(.715,.095),
                        (.731,.087),(.702,.081)]
                lathe(optic,turn,BLUED,20,density=1.02)
                lathe(optic,[(-.355,.062),(-.341,.069),(.039,.072),(.055,.067)],COCOA,18)
                for z,r in [(-.719,.041),(-.529,.039),(-.392,.048),(-.367,.066),
                            (-.336,.073),(.041,.078),(.076,.078),(.219,.083),
                            (.258,.088),(.501,.092),(.701,.104),(.733,.104)]:
                    disc(optic,z,.016,r,STEEL,18,cast=False)
                    disc(optic,z-.008,.009,r*.98,PATINA,18,cast=False)
                disc(optic,.729,.006,.087,("Enamel",(.053,.102,.164)),20)
                disc(optic,-.729,.009,.031,BLACK,14)
                for i in range(13):
                    z = -.307+.026*i
                    rod(optic,(.036,-.056,z),(.041,-.055,z+.013),.0025,SADDLE,5,cast=False)
                # Knurled focusing wheel under the eyepiece.
                u,v = (.0,-.132,-.403),(.0,-.039,-.403)
                rod(optic,u,v,.013,BLUED,10)
                g,h = axis_frame(optic,u,v,Z)
                lathe(g,[(0,.031),(.027,.031)],COPPER,16,False,flutes=.12)


def lantern(g):
    # Old stone lantern. Hollow throughout. A single solid wick lights
    # the nearby fronds through four openings between the corner posts.
    slate = tint(STONE,1.091)
    with thing("lantern",g,"place_garden"):
        rect(g,.359,.331,.0,.061,slate,.012,density=1.2)
        rect(g,.323,.307,.058,.018,slate,.006)
        for x in (-.119,.119):
            for y in (-.109,.109):
                a = g.at((x,y,.071))
                rect(a,.044,.044,0,.273,slate,.006)
                for z in (0,.209):
                    rect(a,.068,.071,z,.052,STONE,.007)
                    rect(a,.059,.059,z+.048,.015,slate,.004)
        rect(g,.365,.329,.33,.041,slate,.008)
        p = [(u*.176*k,v*.159*k,z) for z,k in [(.368,1.),(.428,.526)]
             for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        solid(g,p,bridge(4),slate,Z,.008)
        rect(g,.148,.144,.423,.044,STONE,.004)
        for j in range(4):
            q = g.at((0,0,.445),j*pi/2)
            for x in (-.047,0,.047):
                box(q,(x-.008,x+.008),(-.076,-.069),(-.017,.017),BLACK,.001)
        rect(g,.182,.171,.466,.024,slate,.007)
        ball(g,(0,0,.503),.031,IRON,9)
        circle(pitched(g,(0,0,.547),pi*.5),(0,0,0),.044,.009,BRONZE,16,5)
        with thing("candle",g.at((0,0,.075))) as b:
            wax = ("Bone",(.97,.772,.404))
            lathe(b,[(0,.063),(.009,.067),(.123,.067),(.137,.063),
                     (.13,.053),(.126,.012)],wax,17,density=1.17)
            for i in range(6):
                a = b.at((0,0,0),i*1.117)
                p = (0,-.067,rng.uniform(.042,.12))
                rod(a,(0,-.063,.132),p,.005,wax,6)
            rod(b,(0,0,.124),(.002,0,.152),.004,BLACK,6)
            lathe(lean(b,(0,0,.142),.105),
                  [(0,.009),(.017,.018),(.033,.014),(.07,.002)],LIT,11)
            source("candle_lamp",b((0,0,.168)),(.683,.315,.094),.041,.175,0,1.794)
            source("candle_return",b((-.133,.224,.205)),(.192,.091,.022),.143,.223,0,1.272)


def stone(g,w,h,m):
    loop = []
    for z,scale,x in [(0,.89,0),(.46,1.021,-.08),(.81,.727,.012),(.958,.37,.09)]:
        row = []
        for j in range(8):
            k = rng.uniform(.893,1.15)*w*scale
            a = tau*j/8
            row.append((w*x+k*cos(a),k*.78*sin(a),h*(z+rng.uniform(-.072,.081))))
        loop.append(row)
    join_rings(g,loop,m,.736)


def fern(g,n,scale):
    # Folded, tapered pinnae along arched rachises. Each frond is a
    # little different and follows the light away from the back glass.
    for j in range(n):
        a = tau*j/n+rng.uniform(-.164,.164)
        u = V((cos(a),sin(a),0))
        v = Z.cross(u)
        size = scale*rng.uniform(.72,1.077)
        height = rng.uniform(.72,.993) if j%3==0 else rng.uniform(.481,.813)
        h = size*height
        reach = size*(.861-.544*height)
        if u.y>0: reach *= .51
        tip = h*rng.uniform(.614,.94) if j%3==0 else h*rng.uniform(.29,.613)
        # A frond lifts out of the moss and droops only towards the tip.
        sweep = rng.uniform(-.167,.173)
        stem = curve([(0,0,0),Z*h*.785+u*.069+v*sweep*.34,Z*h+u*reach*.698,
                     Z*tip+u*reach+v*sweep],17)
        tinting = rng.uniform(.82,1.45)
        tube(g,stem,[.0061-.0047*k/17 for k in range(18)],
             tint(SAGE,tinting),4,side=v)
        for i in range(3,17):
            t = (stem[i+1]-stem[i-1]).normalized()
            l = size*.098*(.23+.77*sin((i-1)/16.28*pi)**.77)
            twist = .39*sin(3.21*i/17+.44*j)+.031*i
            side = v*cos(twist)+v.cross(t)*sin(twist)
            for s in (-1,1):
                d = side*s*l+t*(.678*l)
                start = stem[i]+t*s*.007
                normal = side.cross(t).normalized()
                w = t*(l*.143+.0031)
                end = start+d-Z*l*.13
                mid = start+d*.474+Z*l*.084
                back = mid+normal*l*.064
                p = [start,mid+w,end,mid-w]
                m = tint(SAGE,tinting*(.583+i/33.))
                for k in range(4):
                    pts = [p[k-1],p[k],back]
                    coord = [(.5,.0),(1.,.51),(.5,1.),(0.,.51)]
                    st = [coord[k-1],coord[k],(.5,.55)]
                    col = tint(m,1.14 if k%2 else .806)
                    panel(g,pts,col,t,st,density=.426)
                    panel(g,pts[::-1],col,t,st[::-1],density=.391,cast=False)


def flowers(f):
    for i in range(11):
        x,y = rng.uniform(-.21,.16),rng.uniform(-.153,.047)
        h = rng.uniform(.264,.62)
        p = V((x,y,h))
        tube(f,curve([(0,0,0),(-x,-.01,h*.66),p],8),.0037,LEAF,4)
        g = pitched(f.at(p,rng.uniform(.671,1.473)),(0,0,0),rng.uniform(.587,1.231))
        for j in range(6):
            a = g.at((0,0,0),tau*j/6)
            petal = [(0,.002,0),(.018,.021,.005),(.014,.047,.021),
                     (-.013,.045,.02),(-.016,.028,.009)]
            panel(a,petal,tint(HORN,1.25),Y,density=.78,cast=False)
            panel(a,petal[::-1],tint(HORN,1.18),Y,density=.78,cast=False)
        ball(g,(0,0,.012),.014,OCHRE,7,False)


def bed(g):
    with thing("planter",g,"place_garden"):
        for x in (-.471,.471):
            for y in (-.161,.161):
                rect(g.at((x,y,0)),.097,.087,0,.103,HEART,.008)
        rect(g,1.036,.397,.056,.249,HEART,.006)
        for z in (.043,.279):
            rect(g,1.101,.45,z,.048,OAK,.007)
        for x in (-.462,.462):
            for y in (-.213,.213):
                h = g.at((x,y,0))
                rect(h,.071,.04,.055,.267,IRON,.006)
                for z in (.073,.296):
                    rect(h,.078,.045,z-.024,.05,IRON,.005)
                    bead(h,(0,-.027,z),.015,BRONZE,9)
        box(g,(-.518,.518),(-.204,.204),(.106,.256),OAK,.004)
        moulding(g,0,-.203,.19,.913,.192,.019,.016,HEART)
        rect(g,1.009,.357,.319,.013,("Reed",(.155,.124,.088)),.004)
        with thing("moss",g.at((0,0,.318))) as p:
            for i in range(33):
                b = p.at((rng.uniform(-.482,.469),rng.uniform(-.145,.136),0.))
                stone(b,rng.uniform(.049,.086),rng.uniform(.044,.075),
                      ("Wool",(.192,.236,.063)))
            for x,y,r in [(-.351,-.127,.106),(.031,-.132,.081),(.271,.031,.109),(.434,-.118,.077)]:
                stone(p.at((x,y,0)),r,r*1.096,STONE)
        for j,(x,y,s) in enumerate([(-.376,-.073,1.161),(-.102,.017,1.091),
                                     (.201,.056,.971),(.336,-.122,.721)]):
            p = g.at((x,y,.345))
            with thing("fern_"+str(j),p):
                fern(p,[9,10,9,7][j],s)
        with thing("saxifrage",g.at((.29,-.211,.409))) as p:
            flowers(p)


def build(wall):
    f = wall.at((0,0,.14))
    h = f.at((-1.164,.737,0),pi/2)
    corner = f.at((-.784,1.857,0),.857)
    with thing("window_seat",h,"place_garden"):
        settle(h,"settle",1.148)
        settle(corner,"corner",1.066)
        throw(h.at((-.187,-.019,0)))
        stack(corner.at((-.186,-.014,.548)),"herbarium",
              [(.069,.234,.331),(.062,.208,.303),(.048,.243,.342)],[0,2,1])
    tripod(f)
    bed(f.at((1.195,.998,0),-pi/2))
    b = f.at((1.138,.231,0),-.395)
    with thing("lantern_stand",b,"place_garden"):
        rect(b,.341,.324,0,.304,HEART,.011)
        moulding(b,0,-.166,.152,.277,.222,.027,.014,OAK,.006)
        for z in (.019,.283):
            rect(b,.386,.371,z,.046,OAK,.006)
    lantern(b.at((0,0,.329)))
    # An ivy runner has found its way up the ironwork to the roof.
    vine = f.at((1.388,.214,2.916),-.411)
    with thing("climbing_ivy",vine,"place_garden"):
        tube(f,[(1.534,.011,3.082),(1.386,.202,3.06),(1.388,.214,2.92),
                (1.39,.214,2.832)],.016,IRON,6,side=X)
        lathe(vine,[(0,.069),(.024,.077),(.105,.095),(.116,.097),(.111,.088)],COPPER,13)
        disc(vine,.091,.012,.098,PATINA,14)
        for i in range(3):
            a = vine.at((0,0,.138),tau*i/3)
            tube(a,[(0,0,0),(.113,0,-.013),(.08,0,-.339)],.004,LEAF,5)
        ivy(vine,[[(0,0,0),(.05,-.03,-.492),(-.038,0,-.941),(.036,-.02,-1.571)],
                  [(-.037,.028,-.828),(-.139,.364,-.743),(-.274,.691,-.974)],
                  [(0,0,-.364),(-.322,.39,-.347),(-.559,.786,-.516)],
                  [(-.157,.19,-.281),(-.382,.306,-.36),(-.474,.237,-.808)]],1.09)
