"""Six separately selectable pieces, their velvet stands and glass case."""
from craft import *
from mantel import quartz

PORT = ("Velvet",(.107,.123,.160))
PLUSH = ("Velvet",(.208,.224,.269))
GOLD = ("Brass",(.702,.526,.338))
GILT = ("Brass",(.894,.755,.502))
EMERALD = ("Jewel",(.032,.547,.347))
RUBELLITE = ("Jewel",(.773,.034,.116))
SAPPHIRE = ("Jewel",(.079,.189,.642))
AMETHYST = ("Jewel",(.572,.247,.757))
PEARL = ("Enamel",(.916,.86,.744))


def jewel(f,w,h,stone,shape,filigree=True):
    """The stone rises from its girdle, outside a halo of gold. Local
    +Z points out, +Y points up the front of a pendant."""
    a,b = w*.5,h*.5
    n = 16 if shape in ("pear","oval") else 8
    phase = .5 if n==8 else 0
    def vertex(j,k,z):
        t = (j+phase)*tau/n
        u,v = cos(t),sin(t)
        if shape=="pear":
            u *= 1.-.517*max(.0,v+.15)
            v = v*.897+.103*abs(v)
        if shape=="table":
            u = max(-1.,min(1.,u*1.186))
            v = max(-1.,min(1.,v*1.186))
        return V((a*u*k,b*v*k,z))
    def ring(k,z):
        return [vertex(j,k,z) for j in range(n)]
    def wire(k,z,r,m):
        pts = ring(k,z)
        tube(f,pts+[pts[0]],r,m,5,True,side=Z)
    # Shadows are cast by the collet. Upper facets get a clear sky.
    join_rings(f,[ring(1.13,0),ring(1.11,a*.304),ring(.92,a*.41)],PATINA,.76)
    wire(1.103,.006,a*.094,GILT)
    wire(1.02,a*.37,a*.103,GOLD)
    z = a*.39
    for j in range(n):
        p,q = vertex(j,1,z),vertex(j+1,1,z)
        s,t = vertex(j-.5,.668,z+a*.366),vertex(j+.5,.668,z+a*.366)
        u,v = vertex(j,.38,z+a*.503),vertex(j+1,.38,z+a*.503)
        for tri in ([p,q,t],[s,p,t],[s,t,u],[u,t,v]):
            color = tint(stone,rng.uniform(.49,1.21))
            panel(f,tri,color,X,density=.7,cast=False)
    panel(f,ring(.38,z+a*.503),tint(stone,.755),X,density=.53,cast=False)
    if filigree:
        for i in range(10):
            t = n*i/10
            p = vertex(t,1.156,a*.19)
            beadf = pitched(f,p,-pi/2)
            bead(beadf,(0,0,0),.0095,GILT,6)
            path = [vertex(t+n*j/60.,1.16+.224*sin(j*pi/6),a*.19) for j in range(7)]
            tube(f,path,.0049,GOLD,4,side=Z)
        for j in (0,n*.5):
            p = vertex(j,1.355,a*.19)
            lathe(f.at(p),[(0,.009),(.007,.008),(.012,.004)],PEARL,7)
    for j in range(4):
        p = vertex((j+.5)*n*.25,.966,a*.385)
        ball(f,p,.0063,GILT,7,False)


def chain(f,pts):
    """Alternating turned links. At phone scale, keep the gold line
    against the dark groove even when individual rings take two pixels."""
    tube(f,pts,.0056,PATINA,5,side=Y)
    for j,(p,q) in enumerate(zip(pts,pts[1:])):
        d = q-p
        u = (d.cross(Y)).normalized()
        a = (Y-d.normalized()*Y.dot(d.normalized())).normalized()
        v = (u*.9+a*.421) if j%2 else (a*.9-u*.42)
        wire = [p+.5*d+.856*d*cos(tau*k/8)+v*.01*sin(tau*k/8) for k in range(9)]
        tube(f,wire,.0058,GILT if j%2 else GOLD,5,True,side=v.cross(d).normalized())


def bust(f,index,stone):
    h = [1.,.945][index]
    r = [1.,.918][index]
    with thing("bust_"+str(index),f):
        # Flattened shoulder line and a rolled collar. The chain follows
        # this exact profile, including the turn behind the neck.
        section = [(0,.133,.067),(.012,.147,.079),(.105,.168,.093),(.262,.202,.122),
                   (.422,.261,.137),(.475,.271,.134),(.501,.255,.128),(.527,.197,.114),
                   (.555,.146,.094),(.606,.122,.091),(.659,.114,.089),(.679,.109,.084),
                   (.686,.101,.078)]
        def profile_point(z,u):
            for (p,w,d),(q,a,b) in zip(section,section[1:]):
                if p<=z<=q:
                    v = (z-p)/(q-p)
                    return V(((w+(a-w)*v)*r*sin(u),-(d+(b-d)*v)*cos(u),z*h))
            raise ValueError(z)
        n = 24
        rings = [[profile_point(z,tau*j/n) for j in range(n)] for z,w,d in section]
        ns = []
        for i,loop in enumerate(rings):
            ns.append([])
            for j in range(n):
                along = loop[(j+1)%n]-loop[j-1]
                up = rings[min(len(rings)-1,i+1)][j]-rings[max(0,i-1)][j]
                ns[i].append(along.cross(up).normalized())
        join_rings(f,rings,PLUSH,1.46,smooth=list(zip(ns,ns[1:])))
        for loop in [rings[1],rings[-3]]:
            tube(f,loop+[loop[0]],.0048,PORT,4,True,side=Z)
        name = "emerald" if not index else "sapphire"
        with thing(name+"_necklace",f):
            for sign in (-1,1):
                line = []
                for i in range(13):
                    t = i/12.
                    z = .344+.201*t
                    p = profile_point(z,sign*(.762*t+.166*t*t*t))
                    line.append(p-Y*.012)
                for j in range(1,11):
                    u = .928+j*(pi-.928)/10
                    p = profile_point(.545+.039*sin((u-.928)*.71),sign*u)
                    line.append(p+V((sin(u),-cos(u),0))*.011)
                chain(f,line)
            p = V((0,-.156,.218*h))
            g = pitched(f,p,1.44)
            jewel(g,.119*r,.162*h,stone,"pear" if not index else "oval")
            upper = pitched(f,(0,-.153,.344*h),1.41)
            path = [(.021*sin(j*tau/10),.038*cos(j*tau/10),0) for j in range(11)]
            tube(upper,path,.007,GILT,5,True,side=Z)
            leaflet(f,(0,-.157,.311*h),(0,-.155,.384*h),.021,GOLD,.013)
            drop = .127 if not index else .105
            rod(f,(0,-.163,drop*h),(0,-.168,(drop-.021)*h),.005,GOLD,7)
            bead(f,(0,-.170,(drop-.021)*h),.014,GILT,9)


def ring_on_pad(f,mat,shape):
    circle(pitched(f,(0,0,.001),pi*.5),(0,0,0),.061,.012,GOLD,23,7)
    for s in (-1,1):
        a,b = (s*.056,0,.028),(s*.028,0,.062)
        turned(f,a,b,[(0,.012),(1,.021)],GOLD,8)
    jewel(pitched(f,(0,.0,.057),-.251),.087,.082,mat,shape,False)


def pin(f):
    path = curve([(-.097,-.111,0),(-.019,.049,.008),(.093,.116,.006)],15)
    tube(f,path,.0077,GILT,7,side=Z,cast=True)
    for i in range(3,14):
        d = (path[i+1]-path[i-1]).normalized()
        side = d.cross(Z)
        for hand in (-1,1):
            a = path[i]+d*.008*hand
            length = .069*(1.-abs(i-7)/11)
            b = a+d*length+side*hand*length
            mid = (a+b)*.5
            back = mid+Z*.013
            crown = [a,mid+V((a.y-b.y,b.x-a.x,0))*.141,b,mid-V((a.y-b.y,b.x-a.x,0))*.141]
            for j,p in enumerate(crown):
                panel(f,[p,crown[j-1],back],GILT if j%2 else GOLD,d,density=.66,cast=False)
    ball(f,path[3]+Z*.009,.014,PEARL,10)


def drawer_case(g):
    for s in (-1,1):
        for y in (-.148,.134):
            a = g.at((.757*s,y,0))
            rect(a,.129,.117,0,.117,HEART,.008)
            rect(a,.138,.124,.021,.011,PATINA,.003)
    lip(g,1.685,.407,.081,HEART,[(.033,.056),(.014,.023),(.008,.028)])
    rect(g,1.713,.393,.186,.305,BROWN,.004)
    for x in (-.363,.363):
        d = g.at((x,-.223,.317))
        with thing("jewel_drawer_"+("left" if x<0 else "right"),d):
            drawer(d,.703,.244,.348,.016)
            moulding(d,0,-.008,0,.628,.179,.005,.003,PATINA,.001)
            for s in (-1,1):
                spray(d,[(s*.234,-.007,.054),(s*.277,-.009,.041),
                         (s*.281,-.008,-.049)],5,.023,LIGHT,.003,.004,(-s,))
    box(g,(-.013,.013),(-.229,-.185),(.183,.464),OAK,.004)
    lip(g,1.566,.412,.45,OAK,[(.002,.021),(.018,.021),(.003,.029)])
    box(g,(-.76,.76),(-.234,-.225),(.478,.489),BLUED,.002)
    # Crimson upholstery over the shelf. There is a second, sloping
    # row, with a removable raised pad under each of the four pieces.
    box(g,(-.746,.746),(-.031,.157),(.52,.872),PORT,.002)
    slope = .989
    d = pitched(g,(0,-.232,.52),slope)
    box(d,(-.748,.748),(-.001,.397),(-.045,.0),PORT,.009)
    for j,name in enumerate(("amethyst_brooch","ruby_ring","beryl_ring","fern_brooch")):
        x = (j-1.5)*.359
        b = d.at((x,.186,0))
        w = (.317 if j in (0,3) else .261)
        with thing("pad_"+str(j),b):
            cushion(b,w,w*.964,.047,PLUSH,PATINA,.12,.113)
            if j in (1,2):
                box(b,(-.068,.068),(-.009,.009),(.045,.048),tint(PORT,.46),.001)
            with thing(name,b.at((0,0,.048))) as a:
                if j==0:
                    jewel(a,.163,.114,AMETHYST,"oval")
                elif j==3:
                    pin(a)
                else:
                    ring_on_pad(pitched(a,(0,0,.024),-.24),RUBELLITE if j==1 else EMERALD,
                                "oval" if j==1 else "table")
    for j in range(2):
        a = g.at(((j-.5)*.68,.041,.872),.045-j*.117)
        bust(a,j,[EMERALD,SAPPHIRE][j])


def build(wall):
    f = wall.at((0,-.245,0))
    with thing("jewel_case",f,"place_jewels"):
        drawer_case(f)
        # Velvet lining, with a narrow sewn border inside the cabinet.
        box(f,(-.788,.788),(.16,.204),(.507,2.),tint(PORT,.72),.003,density=1.39)
        moulding(f,0,.159,1.371,1.40,.929,.012,.008,PLUSH,.003)
        for s in (-1,1):
            # Two fielded, solid sides, with the turned pilasters in
            # front of them. The case is shallow, framed in solid wood.
            a = f.at((s*.779,-.02,1.042),s*pi/2)
            box(a,(-.203,.203),(-.019,.038),(-.873,.918),HEART,.008,density=1.11)
            moulding(a,0,-.019,0,.416,1.766,.054,.03,OAK,.007)
            g = f.at((s*.794,-.228,0))
            rect(g,.093,.069,.178,1.851,HEART,.005)
            lathe(g,[(.588,.049),(.872,.048),(1.794,.054),(1.86,.058)],RUSSET,24,
                  False,density=.95,flutes=.101)
            for x in (-.039,0,.039):
                box(g,(x-.004,x+.004),(-.056,-.047),(.719,1.747),LIGHT,.003)
            for z in (.18,.44,.536,1.773,1.875):
                rect(g,.128,.116,z,.098,OAK,.005)
                rect(g,.133,.122,z+.087,.01,COPPER,.003)
                if z in (.18,1.773):
                    bead(g,(0,-.057,z+.047),.023,BLUED,9)
            rect(g,.138,.119,.497,.034,PATINA,.005)
            for z in (.645,1.748):
                disc(g,z,.023,.067,BLUED,16)
            for y in (.16,-.198):
                box(f,(s*.768-.031,s*.768+.031),(y-.028,y+.028),(.156,1.985),OAK,.005)
            h = f.at((s*.726,-.277,.52),pi if s==1 else 0)
            side = "r" if s==1 else "l"
            with thing("glass_jewels_"+side,h):
                panel(h,[(0,0,0),(.726,0,0),(.726,0,1.346),(0,0,1.346)],GLASS,X,
                      [(0,1),(1,1),(1,0),(0,0)],cast=False)
                # The opaque fittings follow their own pane around the hinge.
                x = s*.027
                with thing("jewel_pull_"+side,f.at((x,-.286,.562))):
                    bead(f,(x,-.286,.562),.021,BLUED,9)
                    for z in (.628,1.597):
                        box(f,tuple(sorted((.675*s,.732*s))),(-.281,-.264),(z,z+.027),BLUED,.003)
        # A low segmental brow leaves the necks and pendants clear.
        pts = [(-.756+1.512*i/30,1.861-.205*(2.*i/30-1.)**2) for i in range(31)]
        profile(f,pts+[(.756,1.982),(-.756,1.982)],(-.272,-.143),HEART,.006,grain=X)
        for z,r,depth,mat in [(0,.039,(-.294,-.248),OAK),(.024,.012,(-.301,-.283),LIGHT),
                             (-.018,.008,(-.297,-.28),BLUED)]:
            sweep(f,[(x,y+z) for x,y in pts],r,depth,mat,density=1.16)
        for s in (-1,1):
            spray(f,[(s*.726,-.282,1.753),(s*.598,-.289,1.932),
                     (s*.361,-.285,1.88),(s*.149,-.283,1.928)],13,.061,
                  tint(COPPER,1.33),.006,.009)
            spray(f,[(s*.688,-.282,1.795),(s*.708,-.289,1.924),
                     (s*.563,-.289,1.937)],6,.041,BLUED,.004)
            quartz(f,(s*.054,-.323,1.867),s*.474,.129,.027,BLUED)
            rect(f.at((s*.345,-.096,0)),.154,.186,1.806,.173,HEART,.008)
            downlight(f.at((s*.345,-.096,1.811)),"gem"+("l" if s<0 else "r"),
                      (.483,.295,.144),1.43,.051)
        quartz(f,(0,-.329,1.859),0,.193,.038,STEEL)
        lip(f.at((0,-.047,0)),1.677,.446,1.962,OAK,[(.018,.037),(.033,.035),
                                                        (.043,.02),(.062,.04)])
        box(f,(-.895,.895),(-.336,-.309),(2.056,2.067),BLUED,.003)
        box(f,(-.84,.84),(-.286,-.275),(1.969,1.982),LIGHT,.003)
        # Small pools of light where the brooches lie.
        for j in range(2):
            x = (j-.5)*.695
            source("pin_spill_"+str(j),f((x,-.335,1.249)),(.176,.123,.082),
                   .163,.265,1,1.31)
        top = f.at((0,0,2.094))
        casket(top.at((-.502,-.181,0),.044))
        stole(top.at((.582,-.114,0)))
        flacon(top.at((.523,-.124,.016),.196),"flacon",.292,("Jewel",(.484,.26,.136)))
        flacon(top.at((.348,-.208,.013),-.12),"vial",.165,("Jewel",(.184,.375,.371)))
        brushes(top.at((.73,-.112,.016),.178))


def casket(f):
    """Cedar box left ajar on the cornice, with one strand of pearls."""
    with thing("cedar_box",f):
        rect(f,.425,.24,0,.022,COPPER,.004)
        rect(f,.409,.227,.018,.104,HEART,.009)
        rect(f,.415,.239,.116,.008,BLUED,.002)
        rect(f,.39,.228,.124,.006,tint(PORT,.74),.002)
        for s in (-1,1):
            box(f,(s*.143-.015,s*.143+.015),(-.119,-.107),(.021,.116),PATINA,.002)
            for z in (.032,.107):
                bead(f,(s*.143,-.119,z),.006,STEEL,6)
            spray(f,[(.046*s,-.116,.061),(.107*s,-.12,.032),
                     (.131*s,-.119,.092)],4,.018,COPPER,.002,.003)
        box(f,(-.034,.034),(-.124,-.109),(.04,.124),BLUED,.006)
        bead(f,(0,-.124,.086),.012,BLACK,8)
        rod(f,(0,-.124,.082),(0,-.124,.061),.006,BLACK,6)
        g = pitched(f,(0,.11,.128),-.28)
        with thing("cedar_lid",g):
            box(g,(-.208,.208),(-.23,.005),(0,.036),RUSSET,.006)
            box(g,(-.185,.185),(-.21,-.004),(.033,.057),HEART,.007)
            box(g,(-.21,.21),(-.232,-.226),(.008,.015),STEEL,.002)
            for s in (-1,1):
                box(g,(s*.144-.014,s*.144+.014),(-.234,.0),(.012,.053),PATINA,.005)
        with thing("pearl_strand",f.at((-.025,-.111,.136))):
            a = curve([(-.059,.024,.133),(-.064,-.096,.163),(-.048,-.13,.14)],8)
            b = curve([a[-1],(-.024,-.233,.03),(-.176,-.229,-.045),
                       (-.163,-.185,.044)],21)
            c = curve([b[-1],(-.151,-.159,.146),(-.141,-.144,.173),
                       (-.109,-.06,.127)],11)
            path = a+b[1:]+c[1:]
            tube(f,path,.0034,SILK,4,side=X)
            # Space beads by arc length, including the turn behind the lip.
            position = .002
            for p,q in zip(path,path[1:]):
                length = (q-p).length
                while position<length:
                    ball(f,p.lerp(q,position/length),.0118,PEARL,7,False)
                    position += .024
                position -= length


def stole(f):
    """The end of the polishing cloth folds over the right-hand corner."""
    with thing("silk",f):
        linen = ("Wool",(.416,.392,.343))
        def point(u,v):
            y = .155*(2*u-1)+.027*v
            disp = cos(15*u+1.37*v)+.73*sin(23*u-1.6*v)
            if v<=.5:
                return V((-.326+1.332*v,y,.012+.006*disp))
            t = (v-.5)*2
            return V((.341+.014*sin(t*4)+.019*disp*t,y,
                      .011-t*(.367+.096*sin(2.77*u+.43))+.009*disp))
        # Face the room along the droop, and up on the table.
        N = 15
        for j in range(10):
            for i in range(N):
                panel(f,[point(u/N,v/10) for u,v in
                         [(i,j),(i,j+1),(i+1,j+1),(i+1,j)]],linen,X,density=1.3)
        for u in (0,1):
            tube(f,[point(u,i/10) for i in range(11)],.006,SILK,5,side=Y)
        for v in (.948,.971,1.):
            tube(f,[point(i/N,v) for i in range(N+1)],.004,SILK,5,side=Z)
        for i in range(N+1):
            p = point(i/N,1)
            rod(f,p,p-Z*rng.uniform(.026,.05),.0045,SILK,5,cast=False)


def flacon(f,title,h,mat):
    with thing(title,f):
        g = f.at((0,0,0))
        def section(pts,m,sides=12):
            lathe(g,[(h*z,h*r) for z,r in pts],m,sides,False,phase=.5,density=.88)
        section([(0,.186),(.078,.212),(.13,.239),(.377,.274),
                 (.525,.239),(.632,.13),(.67,.069),(.78,.069)],mat)
        section([(.029,.199),(.063,.213)],BLUED)
        section([(.358,.281),(.394,.281)],BLUED)
        section([(.682,.083),(.735,.092),(.763,.089),(.784,.068)],STEEL)
        section([(.775,.042),(.862,.136),(1.,.026)],PEARL,8)
        circle(f,(0,0,.786*h),.076*h,.0033,STEEL,10)


def brushes(f):
    with thing("brush_cup",f):
        lathe(f,[(0,.063),(.028,.057),(.152,.069),(.174,.078),
                 (.177,.072),(.156,.063),(.075,.054)],BRONZE,16)
        for z,r in ((.021,.062),(.151,.069),(.172,.076)):
            circle(f,(0,0,z),r,.005,BLUED,14)
        for i in range(5):
            p = V(((i-2)*.012,rng.uniform(-.027,.034),.091))
            q = V(((i-2)*.056,rng.uniform(-.061,.062),rng.uniform(.276,.387)))
            g,h = axis_frame(f,p,q,Y)
            with thing("brush_"+str(i),g):
                lathe(g,[(0,.006),(h,.011)],RUSSET if i%2 else BLACK,7)
                disc(g,h-.031,.043,.012,BLUED,7)
                lathe(g,[(h,.011),(h+.027,.014),(h+.072,.002)],PUTTY,7)
