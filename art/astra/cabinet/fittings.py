"""Joinery in the openings; fixed lamps, hardware and the star charts."""
from math import sin, cos, pi, tau
from carpenter import (V, X, Y, Z, WORLD, Frame, box, panel, beam, rod, sweep, profile, turned,
                       rivet, tint, rng, source, OAK, RUSSET, HEART, BROWN, LIGHT, IRON, BLACK,
                       BRONZE, GOLD, COPPER, GLASS, STONE, PANE)

CLOTH = ("Damask", (.355, .064, .079))
INK = ("Etch", (.608, .474, .301))
FOIL = ("Etch", (.990, .842, .573))


def star(f, x, y, z, r, mat, points=4, angle=0):
    # A compass rose with alternating long and short points.
    for i in range(points):
        a = i*tau/points+angle
        t = r if not i%2 else r*.71
        along = V((sin(a),0,cos(a)))
        across = V((cos(a),0,-sin(a)))
        p = V((x,y,z))
        panel(f, [p-along*r*.05-across*r*.143, p-along*r*.05+across*r*.143,
                  p+along*t], mat, cast=False, density=.45)


def chart(f, k, length):
    """Small brass nails in blue-stained planks. Fine engraved lines join
    them. One star path per half-field, mirrored on neither side."""
    paths = [
        [(0,2), (2,1), (3,3), (6,4), (7,2), (9,3)],
        [(0,3), (2,5), (5,4), (6,1), (2,2), (2,5)],
        [(0,1), (3,2), (4,4), (7,5), (8,3), (4,4)],
        [(1,4), (4,5), (6,3), (5,1), (3,2), (6,3), (9,2)],
        [(0,1), (2,3), (4,2), (6,4), (8,1)],
        [(0,3), (2,2), (5,5), (7,3), (8,4)],
        [(1,4), (3,2), (4,4), (7,2), (9,3)],
    ]
    for s in (-1, 1):
        p = paths[(k+3*s)%len(paths)]
        def at(a, b):
            h = .46+a*.135
            return V((s*(.14+b*(.208-.04*h)), -.003, h))
        for a,b in zip(p,p[1:]):
            p0,p1 = at(*a),at(*b)
            d = (p1-p0).normalized()
            l = d.cross(Y)*.0025
            p0 += d*.019
            p1 -= d*.019
            panel(f,[p0-l,p1-l,p1+l,p0+l],INK,cast=False,density=.35)
        for i, point in enumerate(dict.fromkeys(p)):
            x,y,z = at(*point)
            star(f,x,y-.001,z,.078 if i==2 else .037,FOIL,8 if i==2 else 4)
        for j in range(24):
            z = rng.uniform(.19, length*.85)
            x = rng.uniform(.126, 1.47-.33*z)*s
            star(f,x,-.003,z,rng.uniform(.005,.014),tint(FOIL,rng.uniform(.55,.93)),4)


def knee(f, jamb, hand, top, reach, drop, depth, small=False):
    """Shoulders cut against the post and the underside of the head.
    A shallow stopped groove follows the chamfer between the two pins."""
    def at(u, v):
        return jamb+hand*u*reach, top-v*drop
    front = depth[0]
    grain = V((hand*reach,0,drop)).normalized()
    shape = [(-.023,.565),(-.023,1.02),(.080,.978),(.122,.888),
             (.888,.122),(.978,.080),(1.02,-.023),(.565,-.023),
             (.515,.015),(.470,.108),(.108,.470),(.015,.515)]
    profile(f,[at(u,v) for u,v in shape],depth,OAK,.004 if small else .009,grain)
    if not small:
        bead = [(.127,.624),(.610,.141),(.701,.11),(.672,.202),(.189,.685),(.098,.716)]
        profile(f,[at(u,v) for u,v in bead],(front-.003,front+.002),HEART,.001,grain,cast=False)
    for v in ([.79] if small else [.677,.955]):
        half = .035 if small else .012
        line = [(.105,v-.105-half),(v-.105-half,.105),(v-.105+half,.105),(.105,v-.105+half)]
        if hand > 0:
            line.reverse()
        panel(f,[(x,front-.004,z) for x,z in (at(u,w) for u,w in line)],
              COPPER if small else LIGHT,grain,cast=False,density=.36)
    for u,v in ((.086,.714),(.714,.086)):
        x,z = at(u,v)
        rivet(f,x,front-.002,z,.010 if small else .022,BRONZE if small else COPPER,6)


def curtain(f, sign):
    # A gathered portière fixed to the reveal. Each fold runs through
    # the cinch; its highlights come from the light atlas like the wall.
    def pos(t, u):
        s = sign
        h = 2.992-t*2.507
        if t < .55:
            q = (1-t/.55)**1.39
            w = .152+.432*q
            outer = 1.522-.05*q
        else:
            q = (t-.55)/.45
            w = .152+.164*q**.85
            h += .031*cos(u*9*pi)*q
            outer = 1.522+.054*q
        x = outer-w*u
        d = -.143-.062*sin(min(t,.55)*pi/.55) - .124*max(0.,t-.55)/.45
        d += (.029+.012*q)*cos(10*pi*u+.72*t)+.010*cos(19*pi*u+u)
        return V((x*s, d, h))

    t_levels = [0,.03,.095,.17,.245,.316,.38,.45,.51,.55,.596,.67,.80,1]
    n = 30
    for j in range(n):
        for t, t1 in zip(t_levels,t_levels[1:]):
            u,v = j/n,(j+1)/n
            shape = [pos(t,u),pos(t,v),pos(t1,v),pos(t1,u)]
            uv = [(u,t),(v,t),(v,t1),(u,t1)]
            if sign < 0:
                shape.reverse()
                uv.reverse()
            col = tint(CLOTH,.89+.105*sin(j*1.41))
            if j == n-1:
                col = tint(CLOTH,1.37)
            panel(f, shape[:3], col, Z, uv=uv[:3], density=.87)
            panel(f, [shape[0],shape[2],shape[3]], col, Z, uv=[uv[0],uv[2],uv[3]], density=.87)
    for t in (.534,.546,.558,.570):
        p = [V((sign*(1.55-.216*i/9), -.154-.061*sin(pi*i/9), 2.992-2.507*t-.064*sin(pi*i/12))) for i in range(10)]
        for a,b in zip(p,p[1:]):
            rod(f,a,b,.012,COPPER if t==.546 else GOLD,6,cast=False)
    x = sign*1.375
    rod(f,(x,-.185,1.539),(x,-.188,1.40),.009,COPPER)
    turned(f,(x,-.188,1.43),(x,-.20,1.216),[(0,.017),(.11,.032),(.21,.024),(.25,.017),(.88,.057),(1,.052)],GOLD,12)


def window(f):
    spring = 1.55
    def arc(radius):
        return [(radius*cos(pi*i/36),spring+radius*sin(pi*i/36)) for i in range(37)]
    panel(f,[(-1.25,.100,.62),(1.25,.100,.62)]+[(x,.10,z) for x,z in arc(1.25)],
          PANE, cast=False, zone="_2")
    for radius, w, yy, m in ((1.317,.147,(-.072,.19),HEART),
                             (1.393,.035,(-.084,-.045),OAK),
                             (1.275,.033,(-.092,-.041),RUSSET),
                             (1.298,.009,(-.080,-.070),COPPER),
                             (1.242,.042,(-.015,.116),BROWN)):
        sweep(f,arc(radius),w,yy,m)
        for s in (-1,1):
            box(f, (s*radius-w/2,s*radius+w/2), yy, (.568,spring), m,.004)
    # Keystone with deep-cut compass.
    profile(f,[(-.095,2.77),(.095,2.77),(.133,2.964),(-.133,2.964)],(-.101,.01),OAK,.009)
    star(f,0,-.103,2.864,.072,GOLD,8)
    box(f, (-1.48,1.48), (-.183,.187), (.528,.619), OAK,.011)
    box(f, (-1.42,1.42), (-.108,.050), (.476,.543), HEART,.008)
    for s in (-1,1):
        box(f,(s*.625-.026,s*.625+.026),(.018,.087),(.613,spring),HEART,.006)
        path = [(s*1.25*(1-cos(pi*i/54)),spring+1.25*sin(pi*i/54)) for i in range(19)]
        sweep(f,path,.056,(-.015,.090),HEART)
        sweep(f,path,.011,(-.021,-.013),OAK,cast=False)
    for z in (1.08,spring):
        box(f,(-1.25,1.25),(.005,.094),(z-.031,z+.031),HEART,.005)
    box(f,(-.046,.046),(-.030,.095),(.612,2.795),OAK,.009)
    box(f,(-.022,.022),(-.039,-.021),(.611,2.785),HEART,.005)
    for z in (1.08,spring):
        rivet(f,0,-.038,z,.019,COPPER)
    rod(f,(-1.522,-.147,3.008),(1.522,-.147,3.008),.024,BRONZE)
    for s in (-1,1):
        curtain(f,s)


def door(f):
    # Solid six-board leaf, upper and lower ledged straps, wrought latch.
    box(f,(-.528,.528),(.042,.126),(-.003,2.112),BROWN,.003)
    for i in range(6):
        x = -.513+i*.171
        box(f,(x+.002,x+.169),(.005,.046),(.025,2.086),tint(OAK,.89),.007,density=1.44)
    for s in (-1,1):
        x = s*.598
        box(f,(x-.078,x+.078),(-.078,.167),(.0,2.293),OAK,.011)
        box(f,(x-.045,x+.045),(-.087,-.066),(.0,2.127),HEART,.004)
        box(f,(x-.09,x+.09),(-.104,.103),(0,.163),HEART,.009)
        for z,depth in ((.108,-.104),(2.193,-.094)):
            rivet(f, x,depth,z,.024,BRONZE,6)
        box(f,(x-.081,x+.081),(-.084,-.057),(.162,.185),RUSSET,.003)
        box(f,(x-.081,x+.081),(-.084,-.057),(2.078,2.096),RUSSET,.003)
    box(f,(-.681,.681),(-.094,.147),(2.098,2.278),OAK,.011)
    box(f,(-.749,.749),(-.126,.091),(2.269,2.327),HEART,.008)
    box(f,(-.725,.725),(-.114,.061),(2.247,2.270),RUSSET,.003)
    box(f,(-.528,.528),(-.129,.12),(.0,.033),LIGHT,.005)
    for z in (.361,1.767):
        # The strap narrows to a leaf-shaped tip.
        shape = [(-.524,.083),(-.461,.083),(-.442,.052),(.087,.043),(.111,.073),(.207,.0)]
        p = shape+[(x,-h) for x,h in reversed(shape[:-1])]
        profile(f,[(x,z+h) for x,h in p],(-.028,.007),IRON,.006,X)
        # An upset ridge along the strap. Catch light even at a grazing angle.
        for s in (-1,1):
            beam(f,(-.436,-.028,z+s*.038),(.096,-.028,z+s*.032),
                 .007,.007,tint(IRON,1.52),.002,side=Y,cast=False)
        rod(f,(-.51,-.04,z-.091),(-.51,-.04,z+.091),.034,BLACK,10)
        for dz in (-.075,.069,.0):
            rod(f,(-.51,-.04,z+dz),(-.51,-.04,z+dz+.012),.037,BRONZE)
        for x in (-.401,-.208,-.019,.129):
            rod(f,(x,-.027,z),(x,-.034,z),.026,BLACK,count=8,cast=False)
            rivet(f,x,-.034,z,.021,tint(BRONZE,1.62),8)
    # A riveted escutcheon with a real ring and a thumb latch.
    p = [(0,.179),(.047,.149),(.042,.115),(.071,.088),(.069,-.111),(.035,-.138),(.0,-.164)]
    p += [(-x,z) for x,z in reversed(p[1:-1])]
    profile(f,[(x+.386,z+1.02) for x,z in p],(-.024,.01),IRON,.004)
    for z in (.908,1.146):
        rivet(f,.386,-.025,z,.016,COPPER)
    turned(f,(.386,-.024,1.056),(.386,-.120,1.056),
           [(0,.054),(.15,.052),(.26,.021),(.62,.021),(.83,.038),(1,.029)],GOLD,12)
    path = [(.386+.065*cos(tau*i/20),.995+.068*sin(tau*i/20)) for i in range(21)]
    sweep(f,path,.021,(-.125,-.104),tint(BRONZE,1.57))
    # Thumb bar over the keeper, cast end on the inside of the leaf.
    box(f,(.196,.584),(-.071,-.042),(1.061,1.094),IRON,.005)
    box(f,(.533,.582),(-.089,-.052),(1.03,1.129),BRONZE,.006)
    for x in (.202,.451):
        turned(f,(x,-.057,1.078),(x,-.098,1.078),
               [(0,.019),(.31,.031),(.79,.029),(1,.016)],BRONZE)
    star(f,0,-.096,2.188,.067,GOLD,8)


def niches(f):
    box(f,(-.90,.90),(.277,.326),(1.411,2.12),("Lime",(.23,.115,.084)))
    for a,b,y,z0,z1,m in [(-1.12,1.12,-.20,1.34,1.43,OAK),
                          (-1.078,1.078,-.169,1.301,1.346,HEART),
                          (-1.125,1.125,-.169,2.10,2.233,OAK),
                          (-1.152,1.152,-.202,2.222,2.263,HEART),
                          (-1.20,1.20,-.236,2.254,2.314,OAK)]:
        box(f,(a,b),(y,.31),(z0,z1),m,.008)
    for z, d, l in ((1.406,-.202,1.108),(2.131,-.171,1.105),(2.266,-.238,1.17)):
        box(f,(-l,l),(d,d+.01),(z-.004,z+.004),COPPER,.001)
    for x in (-.99,-.31,.31,.99):
        h = .09 if abs(x)>.5 else .05
        box(f,(x-h,x+h),(-.125,.30),(1.43,2.10),OAK,.007)
        box(f,(x-h*.57,x+h*.57),(-.132,-.118),(1.495,2.03),HEART,.004)
        for z in (1.459,2.068):
            box(f,(x-h-.011,x+h+.011),(-.151,.214),(z-.029,z+.029),HEART,.006)
            rivet(f,x,-.152,z,.012,COPPER)
    for i,x in enumerate((-.65,0.,.65)):
        lo,hi = ((-.90,-.36),(-.26,.26),(.36,.90))[i]
        for side,hand in ((lo,1),(hi,-1)):
            knee(f,side,hand,2.10,.215,.233,(-.116,-.036),True)
        # Layered stone blocks, flat tops at the agreed anchor height.
        box(f,(x-.174,x+.174),(.011,.248),(1.43,1.458),STONE,.006)
        box(f,(x-.142,x+.142),(.033,.222),(1.458,1.488),tint(STONE,.63),.004)
        box(f,(x-.16,x+.16),(.020,.24),(1.488,1.50),GOLD,.003)
        box(f,(x-.129,x+.129),(.020,.040),(1.466,1.478),COPPER,.003)
        star(f,x,-.174,2.174,.053,GOLD,8)
        turned(f,(x,.033,2.098),(x,.033,2.029),
               [(0,.026),(.37,.042),(.84,.070),(1,.077)],COPPER,12,cast=False)
        turned(f,(x,.033,2.031),(x,.033,2.010),
               [(0,.061),(.65,.044),(1,.024)],GLASS,12,cast=False)
        source("niche_lamp_"+str(i),f((x,.035,2.003)),(.53,.295,.088),.048,.09,1)
    for x in (-.95,.95):
        # A stepped console in side elevation. Leave the bench clear.
        side = Frame(f((x,0,0)),f.y,-f.x,Z)
        profile(side,[(-.180,1.34),(-.170,1.288),(-.144,1.278),(-.126,1.213),
                      (-.081,1.153),(-.077,1.087),(-.053,1.056),(.0,1.056),(.0,1.34)],
                (-.054,.054),OAK,.007)
        box(f,(x-.075,x+.075),(-.151,-.028),(1.254,1.305),HEART,.008)
        rivet(f,x,-.077,1.102,.015,COPPER)


def lantern(f, h, center=False):
    """h is the centre of the glowing glass. The frame is in local metres."""
    r = .157 if center else .100
    n = 8 if center else 6
    half = r*1.33
    cap = h+half
    base = h-half

    def turn(start,end,shape,m,count=n):
        turned(f,(0,0,start),(0,0,end),[(a,b*r) for a,b in shape],m,count,.5, cast=False)
    turn(base,cap,[(0,.81),(1,.92)],GLASS+(f((0,0,h)),r))
    turn(cap,cap+1.14*r,[(0,1.16),(.075,1.16),(.16,.97),(.55,.50),(.64,.46),
                       (.72,.51),(.77,.51),(.84,.32),(1,.24)],IRON)
    turn(base-r*.55,base,[(0,.29),(.34,.48),(.70,.94),(.81,.98),(1,.98)],BRONZE)
    if center:
        # Pierced underside of the suspended lantern, seen on upward tilts.
        turn(base-r*.445,base-r*.281,[(0,.51),(1,.81)],GLASS)
        turn(base-r*.478,base-r*.43,[(0,.49),(1,.55)],GOLD)
    turn(cap+.025*r,cap+.103*r,[(0,1.17),(1,1.17)],GOLD)
    turn(base-.124*r,base-.034*r,[(0,1.01),(1,1.01)],GOLD)
    turn(cap+.68*r,cap+.82*r,[(0,.523),(1,.523)],COPPER)
    turn(base-r*.99,base-r*.51,[(0,.07),(.46,.238),(.64,.241),(1,.135)],GOLD,10)
    for j in range(n):
        def at(i,z,rho):
            a = (i+.5)*tau/n
            return (rho*r*sin(a),rho*r*cos(a),z)
        rod(f,at(j,base,.86),at(j,cap,.97),.079*r,BRONZE,6,cast=False)
        rod(f,at(j,cap,1.13),at(j,cap+.62*r,.48),.035*r,COPPER,5,cast=False)
        if center:
            rod(f,at(j,base-r*.49,.444),at(j,base-r*.096,1.004),.044*r,IRON,6,cast=False)
        for a in (-1,1):
            rod(f,at(j,base,.89),at(j+a,cap,1.01),.019*r,IRON,5,cast=False)
    path = [(r*.30*cos(tau*i/16),cap+1.36*r+r*.35*sin(tau*i/16)) for i in range(17)]
    sweep(f,path,.077*r,(-.039*r,.039*r),GOLD,cast=False)


def sconce(f, x, h, name, idx):
    box(f,(x-.074,x+.074),(-.161,-.046),(h-.174,h+.198),IRON,.008)
    for z in (h-.17,h+.177):
        box(f,(x-.091,x+.091),(-.168,-.094),(z-.028,z+.028),BRONZE,.006)
        rivet(f,x,-.166,z,.015,COPPER)
    d = -.301
    beam(f,(x,-.133,h+.042),(x,d,h+.284),.027,.023,IRON,.003,cast=False)
    beam(f,(x,-.148,h+.278),(x,d-.021,h+.278),.037,.031,BRONZE,.006,cast=False)
    lantern(Frame(f((x,d,0)),f.x,f.y,Z), h)
    source(name+"_lamp_"+str(idx), f((x,d,h)), (.703,.361,.119), .089, .14)


def picture_light(f, h, name):
    """Horizontal brass reflector on a swan neck."""
    w = .504 if name == "stones" else .321
    turned(f,(0,0,h+.080),(0,-.062,h+.080),[(0,.078),(.54,.075),(.7,.058),(1,.037)],
           BRONZE,12)
    path = [(0,-.035,h+.079), (0,-.151,h+.142), (0,-.216,h+.143),
            (0,-.297,h+.069), (0,-.297,h)]
    for a,b in zip(path,path[1:]):
        rod(f,a,b,.018,COPPER,8,cast=False)
    rod(f,(-w,-.297,h),(w,-.297,h),.049,GOLD,16,cast=False)
    for z,d,r,m in ((-.035,-.338,.009,BRONZE),(.029,-.337,.006,COPPER),
                    (-.019,-.346,.004,GOLD)):
        rod(f,(-w,d,h+z),(w,d,h+z),r,m,6,cast=False)
    box(f,(-w+.018,w-.018),(-.332,-.26),(h-.057,h-.037),GLASS,.007,cast=False)
    for s in (-1,1):
        x = w*s
        turned(f,(x,-.297,h),(x+s*.041,-.297,h),[(0,.054),(.3,.060),(.6,.059),(1,.029)],
               BRONZE,12,cast=False)
        for d in (.024,.053):
            a = x-s*d
            rod(f,(a,-.297,h),(a+s*.010,-.297,h),.053,COPPER,12,cast=False)
    for i in range(3):
        p = f(((i-1)*w*.67,-.292,h-.068))
        source(name+"_lamp_"+str(i),p,(.37,.185,.054),.097,.21,1)


def crown(h):
    # Chamfered central hub and a wrought chain with alternating links.
    turned(WORLD,(0,0,h-.232),(0,0,h+.07),[(0,.386),(.23,.531),(.39,.536),(.49,.5),(1,.5)],HEART,8,.5)
    turned(WORLD,(0,0,h-.262),(0,0,h-.21),[(0,.289),(1,.334)],BRONZE,8,.5)
    turned(WORLD,(0,0,h-.301),(0,0,h-.256),[(0,.066),(1,.138)],GOLD,12)
    z = 3.451
    top = z+(.157*(1.33+1.36))
    step = (h-.299-top)/17
    for i in range(18):
        frame = WORLD if i%2 else Frame(V((0,0,0)),Y,-X,Z)
        path = [(.0235*cos(tau*j/10),top+i*step+.048*sin(tau*j/10)) for j in range(11)]
        sweep(frame,path,.011,(-.005,.005),BRONZE,cast=False,density=.24)
    lantern(WORLD,z,True)
    source("crown_lamp",V((0,0,z)),(6.6,4.0,2.4),.176,.29)
