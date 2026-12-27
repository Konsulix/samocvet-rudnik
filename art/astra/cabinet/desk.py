"""The writing desk at the valley window. Cut the legs, then dress the
top. Hinges and the centre fold of the open field guide have local axes.
"""
from craft import *
from prints import uv

GREEN = ("Enamel",(.081,.336,.116))
WAX = ("Enamel",(.577,.037,.057))


def taper(f,x,y,h,a,b):
    # Square leg pulled to a thinner foot. Short turned-looking bead
    # mouldings just above each transition.
    p = [(u*s,v*s,z) for z,s in [(0,b*.5),(h,a*.5)] for u,v in
         [(-1,-1),(1,-1),(1,1),(-1,1)]]
    g = f.at((x,y,0))
    solid(g,p,bridge(4),OAK,Z,.005)
    for z in (.12*h,.865*h):
        w = (a-b)*z/h+b+.011
        rect(g,w,w,z,.015,HEART,.004)
        rect(g,w+.005,w+.005,z+.013,.009,RUSSET,.003)


def pedestal(g):
    rect(g,1.90,.75,.739,.051,OAK,.014,density=1.77,segments=2)
    rect(g,1.872,.723,.725,.018,HEART,.005)
    welt(g,1.845,.704,.789,.023,.0055,GOLD,4)
    for y in (-.287,.287):
        taper(g,-.852,y,.573,.101,.054)
        box(g,(-.905,-.799),(y-.054,y+.054),(.504,.738),OAK,.007)
    for x in (-.853,.155,.843):
        box(g,(x-.032,x+.032),(-.32,.32),(.553,.724),HEART,.003)
    # Back panel and lower plinth. Two rails are mortised into the
    # inside of the pedestal, the drawer slides out between them.
    box(g,(-.861,.143),(.273,.317),(.563,.724),HEART)
    box(g,(-.806,.139),(-.323,.302),(.548,.579),HEART,.004)
    b = g.at((-.342,-.332,.651))
    with thing("pencil_drawer",b):
        drawer(b,.909,.137,.589,.012,True)
    p = g.at((.521,-.009,0))
    for x in (-.316,.316):
        for y in (-.257,.257):
            rect(p.at((x,y,0)),.131,.134,0,.074,HEART,.009)
        side = .34 if x>0 else -.34
        q = p.at((side,0,.408),pi/2 if x>0 else -pi/2)
        box(q,(-.299,.299),(-.014,.042),(-.292,.294),HEART,.005)
        moulding(q,0,-.013,0,.589,.578,.045,.02,OAK,.005)
        box(p,(x-.063,x+.063),(-.327,-.276),(.105,.735),OAK,.006)
        moulding(p,x,-.328,.416,.116,.592,.006,.003,RUSSET,.001)
        # One raised fern frond in each stile, with a shorter shoot
        # turning back into the scroll.
        s = 1 if x>0 else -1
        spray(p,[(x-.019*s,-.332,.159),(x+.043*s,-.332,.36),
                 (x-.028*s,-.332,.42),(x,-.332,.674)],11,
              .052,tint(LIGHT,1.17),.005,.009)
        spray(p,[(x+.012*s,-.333,.243),(x+.048*s,-.334,.273),
                 (x+.04*s,-.335,.385)],4,.032,LIGHT,.003,.006,(-s,))
    box(p,(-.35,.35),(.265,.316),(.085,.724),HEART)
    lip(p,.753,.644,.058,HEART,[(.022,.03),(.017,.016),(.008,.015)])
    for i in range(3):
        z = .225+i*.20
        b = p.at((0,-.322,z))
        box(b,(-.266,.266),(-.004,.577),(-.111,-.092),HEART,.004)
        with thing("desk_drawer_"+str(i+1),b):
            drawer(b,.49,.18,.555,.013,True)


def chair(wall):
    g = wall.at((-.668,-1.458,0),-.63)
    with thing("chair",g,"place_desk"):
        for s in (-1,1):
            x = .213*s
            taper(g,x,.192,.441,.054,.03)
            # Back posts carry on through the seat to the rear feet.
            path = [(x,-.271,0),(x,-.147,.505),(x*.87,-.195,.634),
                    (x*.936,-.181,.833),(x*1.04,-.273,1.041)]
            p = curve(path,13)
            tube(g,p,[.019+.013*min(1,i*.223) for i in range(14)],OAK,8,
                 side=X,smooth=False,caps=True,cast=True,density=1.)
            for j in (6,12):
                ball(g,p[j],.034,RUSSET,8)
            box(g,(x-.027,x+.027),(-.214,.22),(.393,.459),HEART,.005)
            box(g,(-.234,.234),(s*.203-.022,s*.203+.022),(.396,.448),OAK,.007)
        cushion(g.at((0,0,.442)),.538,.499,.12,CORDOVAN,COCOA,.39,.22)
        # The sheet shows nail heads all round the rolled lower edge.
        for j in range(4):
            q = g.at((0,0,.473),j*pi/2)
            for i in range(-6,7):
                bead(q,(i*.027,-.267 if j%2 else -.249,0),.009,GOLD,6)
        crest = [(x,-.27,1.02+.047*exp(-x*x/.013)) for x in
                 [-.242+i*.484/16 for i in range(17)]]
        tube(g,crest,.035,OAK,9,side=Y,caps=True,smooth=False,cast=True,density=1.07)
        tube(g,[V(p)-Y*.027+Z*.019 for p in crest],.006,LIGHT,5,side=Y)
        for k in (0,-1):
            ball(g,crest[k],.035,OAK,10)
        # A pierced splat, traced in relief on the side facing the room.
        h = pitched(g,(0,-.188,.493),.139)
        left = [(-.096,0),(-.089,.041),(-.052,.059),(-.033,.125),
                (-.019,.232),(-.019,.391),(-.083,.502),(-.038,.551)]
        profile(h,left+[(-x,z) for x,z in reversed(left)],(-.017,.017),OAK,.005)
        for s in (-1,1):
            for j in range(5):
                z = .118+j*.065
                reach = (.112,.106,.091,.077,.061)[j]
                path = curve([(0,0,z),(reach*s,0,z+.049),(reach*s,0,z+.149)],7)
                tube(h,path,[.026,.028,.027,.026,.023,.018,.012,.004],OAK,
                     7,side=Y,cast=True,caps=True,density=.77)
                tube(h,[p-Y*.024 for p in path],[.0054,.005,.006,.005,.004,.003,.002,.001],
                     LIGHT,5,side=Y)
        beam(h,(0,-.022,.066),(0,-.022,.507),.016,.016,LIGHT,.004)


def lamp(top):
    f = top.at((.688,.114,0),-.263)
    with thing("banker",f):
        lathe(f,[(0,.119),(.012,.122),(.043,.122),(.052,.109),(.055,.087),
                 (.071,.083),(.079,.058),(.091,.054),(.129,.031),(.185,.021),
                 (.195,.044),(.212,.043),(.225,.028),(.25,.023)],GOLD,24)
        for h,r in [(.012,.123),(.053,.102),(.092,.055),(.195,.043),(.222,.039)]:
            circle(f,(0,0,h),r,.0057,GILT,18,6)
        ball(f,(0,0,.253),.039,GOLD,16)
        bend = curve([(0,0,.246),(.178,0,.248),(.191,0,.43),(.061,0,.438)],13)
        tube(f,bend,.015,GOLD,8,side=Y,cast=True)
        a = f.at((-.149,0,.431))
        b = pitched(a,(0,0,0),-.106)
        rod(b,(-.194,0,0),(.227,0,0),.01,PATINA,10,cast=False)
        # A half barrel of dark green glass, rounded and closed at
        # either end, with a turned brass pivot through each end plate.
        for s in (-1,1):
            ball(b,(s*.186,0,0),.029,GOLD,14)
            q,l = axis_frame(b,(s*.148,0,0),(s*.189,0,0),Z)
            lathe(q,[(0,.039),(.013,.041),(.017,.03),(.029,.031)],PATINA,14)
        body,_ = axis_frame(b,(-.16,0,0),(.16,0,0),Y)
        rings = []
        for x,r in [(0,.069),(.011,.084),(.035,.097),(.285,.097),(.309,.084),(.32,.069)]:
            rings.append([(r*cos(i*pi/14),r*sin(i*pi/14)-.036,x) for i in range(15)])
        join_rings(body,rings,GREEN,1.36,cast=False)
        for j in (0,-1):
            tube(body,rings[j],.004,PATINA,5,side=Z)
        box(b,(-.144,.144),(-.087,.087),(-.043,-.035),LIT,.002,cast=False)
        for y in (-.094,.094):
            rod(b,(-.146,y,-.036),(.146,y,-.036),.006,GOLD,8,cast=False)
        source("reading_lamp",b((0,0,-.06)),(.846,.551,.257),.088,.332,1,2.13)
        source("reading_return",b((-.17,-.146,-.147)),(.213,.12,.038),.142,.347,0,1.766)
        # Pull chain and the tiny counterweight hanging from the shade.
        rod(b,(.108,-.038,-.039),(.108,-.038,-.178),.0025,GILT,5,cast=False)
        ball(b,(.108,-.038,-.178),.011,GOLD,9,False)


def guide(top):
    # The folio rests open on a low sloping lectern. Hand-painted
    # plates on the top leaf. Separate arcs on the spine and fore-edge.
    f = top.at((.036,-.32,0),-.029)
    h = pitched(f,(0,0,.013),.323)
    with thing("lectern",f):
        for x in (-.282,.282):
            side = f.at((x,0,0),pi*.5)
            profile(side,[(0,0),(.428,0),(.428,.157),(0,.014)],
                    (-.019,.019),HEART,.004,grain=X)
        box(h,(-.385,.385),(-.012,.476),(-.012,.006),RUSSET,.006)
        box(h,(-.27,.27),(-.012,.002),(.0,.034),RUSSET,.005)
    with thing("field_guide",h):
        box(h,(-.389,.389),(.002,.469),(.006,.019),CORDOVAN,.005)
        box(h,(-.379,.379),(.014,.019),(.018,.021),GOLD,.001,cast=False)
        for side in (-1,1):
            a = h.at((0,0,0))
            def p(u,v,t=1.):
                x = .006+.355*u
                y = .03+.41*v
                z = .02+t*(.022+.033*(1.-exp(-u*16.))-.026*u*u+.003*v*u)
                return V((side*x,y,z))

            for j in range(10):
                u,w = j/10,(j+1)/10
                corners = [(u,0),(w,0),(w,1),(u,1)]
                if side<0: corners.reverse()
                base = 285 if side>0 else 282
                st = [uv("plates",base+side*87*x,946-95*y) for x,y in corners]
                panel(a,[p(*q) for q in corners],PRINT,X,st,density=1.95)
                for k in range(3):
                    t,r = k/3,(k+1)/3
                    edge = [p(u,0,t),p(w,0,t),p(w,0,r),p(u,0,r)]
                    panel(a,edge[::side],tint(VELLUM,.72+.119*k),X,density=.61)
                if j==9:
                    edge = [p(1,0,0),p(1,1,0),p(1,1),p(1,0)]
                    panel(a,edge[::side],VELLUM,Y,density=.81)
                edge = [p(u,1,0),p(u,1),p(w,1),p(w,1,0)]
                panel(a,edge[::side],VELLUM,X,density=.62)
        # Spine and bookmark. The ribbon slips over the lip and twists.
        rod(h,(0,.022,.031),(0,.449,.031),.011,COCOA,8,cast=False)
        path = curve([(0,.117,.091),(0,-.022,.071),(.006,-.077,.04)],7)
        path += curve([(.006,-.077,.04),(.003,-.108,-.038),
                       (.021,-.078,-.091)],6)[1:]
        for a,b in zip(path,path[1:]):
            w = X*.011
            panel(f,[a-w,b-w,b+w,a+w],tint(RUBY,1.4),Y,density=.82)
        rod(f,path[-1]-X*.012,path[-1]+X*.012,.004,GILT,6,cast=False)


def letter(f,seal):
    rect(f,.272,.167,.0,.008,tint(VELLUM,.89),.002)
    edge = [(-.134,.083,.01),(.0,-.024,.012),(.134,.083,.01)]
    panel(f,edge,VELLUM,X,density=1.22)
    tube(f,edge,.0017,tint(SADDLE,.74),4,side=Z)
    for s in (-1,1):
        a,b = (s*.134,-.083,.009),(s*.039,.007,.009)
        rod(f,a,b,.0015,SADDLE,4,cast=False)
    if seal:
        g = f.at((0,-.024,.01))
        lathe(g,[(0,.033),(.007,.036),(.011,.029),(.009,.021)],WAX,15,flutes=.11)
        circle(g,(0,0,.01),.02,.0026,tint(WAX,.81),14,4)
        leaflet(pitched(g,(0,0,.013),-pi/2),(0,0,-.014),(0,0,.014),.009,
                tint(WAX,.85),.003)


def inkwell(top):
    g = top.at((-.49,-.148,0),.212)
    ink = ("Enamel",(.06,.123,.192))
    with thing("inkstand",g):
        lathe(g,[(0,.061),(.013,.072),(.055,.078),(.092,.056),(.096,.048),
                 (.102,.037),(.123,.038)],ink,8,False,phase=.5)
        disc(g,.106,.019,.042,PATINA,12)
        disc(g,.121,.005,.033,BLACK,14)
        circle(g,(0,0,.063),.071,.005,GOLD,8,5)
    b = g.at((0,0,.121))
    with thing("quill",b):
        plume = curve([(0,0,0),(-.086,0,.233),(-.228,.044,.349),
                       (-.289,.067,.482)],18)
        tube(b,plume,[.005-i*.00018 for i in range(19)],HORN,5,side=Y)
        for s in (-1,1):
            for i in range(5,18):
                p,q = plume[i-1:i+1]
                width = .047*(.3+.7*sin(pi*(i-4)/14))*(.92 if s>0 else 1.12)
                if i in (9,14): width *= .57
                d = (q-p).normalized()
                side = V((d.z,-.13,-d.x))*s
                verts = [p,q,q+(side+d)*width,p+(side+d)*width]
                panel(b,verts[::-s],tint(VELLUM,rng.uniform(.72,.97)),d,cast=False)


def build(wall):
    g = wall.at((0,-.775,0))
    with thing("writing_desk",g,"place_desk"):
        pedestal(g)
        top = g.at((0,0,.79))
        guide(top)
        lamp(top)
        inkwell(top)
        stack(top.at((-.53,.183,0),.059),"field_notes",
              [(.061,.236,.319),(.05,.225,.34),(.061,.211,.293)],[2,1,4])
        for i in range(3):
            q = top.at((.652-i*.011,-.208+i*.019,.009*i),(-.107,.354,-.331)[i])
            with thing("letter_"+str(i+1),q):
                letter(q,i==2)
    chair(wall)
