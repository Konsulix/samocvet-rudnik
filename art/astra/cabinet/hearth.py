"""Split stone and the fire basket on wall three."""
import math
from carpenter import (V, Z, X, box, solid, beam, turned, rod, panel, profile, bridge,
                       tint, source, socket, rng, axis_frame, BRONZE, BLACK, COPPER,
                       IRON, STONE, MORTAR, COAL)

SOOT = ("Slate", (.126,.082,.064))


def fieldstone(f, left, right, bottom, top, face, back, mat, bevel, detail):
    """Keep the contact beds almost level. Break away the near edges by
    varying amounts, leaving irregular flats where the hammer struck."""
    dx, dz = right-left, top-bottom
    u = min(bevel,.132*min(dx,dz))
    d = face+rng.uniform(-.009,.008)
    tx,tz = rng.uniform(-.012,.012),rng.uniform(-.024,.024)
    def depth(x,z):
        return d+tx*(x-left-dx*.5)+tz*(z-bottom-dz*.5)
    warm = rng.uniform(-.091,.108)
    c = mat[1]
    rock = ("Slate", (c[0]*(.804+warm),c[1]*.846,c[2]*(.82-.62*warm)))
    corners = [V((left,bottom)),V((right,bottom)),V((right,top)),V((left,top))]
    bed, rim, table = [],[],[]
    for a,b in zip(corners,corners[1:]+corners[:1]):
        v = (b-a).normalized()
        inward = V((-v.y,v.x))
        length = (b-a).length
        cuts = max(2,round(length/.077))
        for i in range(cuts+1):
            # At the two ends of a course, retreat further on the face
            # than at the bed. The two bevels then meet in a clipped corner.
            if i in (0,cuts):
                sign = 1 if i == 0 else -1
                p = (a if i == 0 else b) + v*(sign*rng.uniform(.55,1.08)*u)
                q = p+v*(sign*u*1.11)+inward*(u*rng.uniform(.55,1.27))
            else:
                p = a.lerp(b,(i+rng.uniform(-.18,.18))/cuts)
                q = p+inward*rng.uniform(.28,1.66)*u
            p += inward*rng.uniform(.001,.004)
            y = depth(*p)
            bed.append((p.x,back,p.y))
            rim.append((p.x,y+u*rng.uniform(.43,1.57),p.y))
            table.append((q.x,depth(*q),q.y))
    # One uninterrupted planar face for each front. Leave the hidden wall
    # side open. Each facet of the broken edge has its own light samples.
    panel(f,table,rock,X,density=detail*1.3,zone="_3")
    for i in range(len(rim)):
        j = (i+1)%len(rim)
        side = [rim[i],bed[i],bed[j],rim[j]]
        panel(f,side,tint(rock,rng.uniform(.91,1.07)),Z,density=.85,zone="_3")
        for pts in ((table[i],rim[i],rim[j]),(table[i],rim[j],table[j])):
            tinting = rng.uniform(1.05,1.82)
            panel(f,pts,tint(rock,tinting),X,density=.92,zone="_3")


def brick(f, left, right, bottom, top, face, back, mat=STONE, bevel=.016, detail=1.):
    # Separate stones, including real returns into the throat. No projected
    # joints to detach from the masonry at a grazing angle.
    col = tint(mat, rng.uniform(.875,1.12))
    if mat != SOOT:
        fieldstone(f,left,right,bottom,top,face,back,col,bevel,detail)
        return
    box(f, (left+.003,right-.003),(face+rng.uniform(-.007,.004),back),
        (bottom+.003,top-.003),col,bevel,rough=.0036,density=detail,zone="_3")


def course(f,a,b,bottom,top,face,back,widths,mat=STONE,bevel=.016):
    left = a
    for w in widths:
        right = left+(b-a)*w/sum(widths)
        brick(f,left,right,bottom,top,face,back,mat,bevel)
        left = right


def masonry(f):
    # Stone hearth, projecting apron and smoke-blackened firebrick lining.
    box(f,(-1.,1.),(-.821,.0),(-.012,.094),MORTAR,.005)
    course(f,-1.,1.,.0,.121,-.85,-.54,[.35,.47,.39,.45,.34])
    course(f,-.96,.96,.0,.22,-.589,.005,[.37,.4,.45,.42,.28])
    box(f,(-.58,.58),(-.048,.0),(.13,1.11),SOOT)
    box(f,(-.58,.58),(-.55,-.03),(.114,.205),MORTAR,.008)
    for i in range(7):
        z = .212+i*.123
        widths = [1,1,1,1] if i%2 else [.5,1,1,1,.5]
        course(f,-.60,.60,z,z+.123,-.081,-.04,widths,SOOT,.005)
    for s in (-1,1):
        a,b = sorted((s*.575,s*.95))
        box(f,(a+.021,b-.021),(-.512,.017),(.11,1.257),MORTAR,.004)
        rows = [.22,.402,.602,.783,1.]
        for z,zz in zip(rows,rows[1:]):
            brick(f,a,b,z,zz,-.55,.031,detail=1.33)
        a,b = sorted((s*.558,s*.589))
        for i in range(6):
            z = .22+.13*i
            for y in (-.506,-.29):
                box(f,(a,b),(y,y+.215),(z,z+.127),SOOT,.005,zone="_3")
        # Corbels supporting the broad mantelshelf.
        for z, d, w in [(1.188,-.579,.246),(1.235,-.628,.276),(1.286,-.656,.313)]:
            x = s*.786
            box(f,(x-w/2,x+w/2),(d,-.476),(z,z+.058),tint(STONE,.88),
                .010,rough=.002,zone="_3")
    box(f,(-.94,.94),(-.528,.014),(1.019,1.414),MORTAR,.005)
    course(f,-.956,.956,1.,1.263,-.557,.014,[.342,1.226,.344],STONE,.020)
    course(f,-.983,.983,1.26,1.357,-.569,.0,[1,1,1],tint(STONE,.82),.009)
    brick(f,-1.057,1.057,1.345,1.472,-.668,.017,tint(STONE,1.04),.019)
    # Quoin stones alternate with the stretchers in the chimney breast.
    box(f,(-.695,.695),(-.392,.03),(1.45,3.271),MORTAR,.01)
    patterns = [[.38,.67,.39],[.57,.52,.35],[.26,.41,.53,.24],[.48,.63,.33]]
    rows = [1.47,1.691,1.946,2.139,2.383,2.63,2.865,3.126,3.35]
    for i,(z,zz) in enumerate(zip(rows,rows[1:])):
        widths = patterns[i%4]
        if i >= 4:
            widths = widths[::-1]
        course(f,-.72,.72,z,zz,-.422,.035,widths)
    # The upper step sits under the sloping roof.
    box(f,(-.731,.731),(-.442,.013),(3.302,3.388),tint(STONE,.85),.012,zone="_3")


def grate(f):
    for x in (-.415,.415):
        turned(f,(x,-.532,.216),(x,-.532,.51),[(0,.033),(.13,.027),(.18,.021),
               (.84,.019),(.9,.034),(1,.028)],IRON,8)
        turned(f,(x,-.532,.495),(x,-.532,.581),
               [(0,.019),(.17,.032),(.40,.042),(.58,.042),(.84,.032),(1,.012)],
               BRONZE,12)
        rod(f,(x,-.532,.302),(x,-.134,.302),.018,BLACK)
    for z in (.269,.418):
        box(f,(-.42,.42),(-.546,-.518),(z-.014,z+.014),BLACK,.004)
    for i in range(7):
        x = -.3+.1*i
        rod(f,(x,-.529,.243),(x,-.529,.452),.011,IRON,6)
        turned(f,(x,-.529,.425),(x,-.529,.468),[(0,.009),(.40,.018),(1,.002)],BRONZE,4)
        rod(f,(x,-.525,.275),(x,-.141,.278),.018,BLACK,6)
    for i in (-1, 1):
        for j in (0,1):
            x = i*(j+.5)*.198
            for side in (-1,1):
                for sign in (-1,1):
                    beam(f,(x+.087*side,-.535,.344),(x,-.535,.344+sign*.068),
                         .012,.012,IRON,0,cast=False)


def log(f, a, b, r):
    # Scorched roundwood with a split end. Flame cards cross the logs,
    # leaving their unlit edges visible against the light.
    local, length = axis_frame(f,a,b,X)
    n = 11
    p = [(math.sin(i*math.tau/n), math.cos(i*math.tau/n)) for i in range(n)]
    end = []
    for i in range(3):
        for x,y in p:
            s = r*rng.uniform(.78,1.07)
            end.append((s*x,s*y,length*i*.5+rng.uniform(-.015,.015)))
    solid(local,end,bridge(n,2),COAL,Z,cast=False,density=.86)
    for i in range(9):
        x,y = p[i]
        h = rng.uniform(.06,.68)*length
        beam(local,(r*x*.938,r*y*.938,h),
             (r*x*.974,r*y*.974,h+rng.uniform(.078,.158)),.006,.005,
             ("Coal",(.61,.15,.014)),0,cast=False,density=.28)


def build(f):
    masonry(f)
    rng.seed(6453)
    grate(f)
    # Ember bed and the crossed upper pair.
    box(f,(-.382,.382),(-.501,-.091),(.216,.308),tint(COAL,1.8),.025,cast=False)
    for i in range(28):
        x,y = rng.uniform(-.394,.394),rng.uniform(-.527,-.198)
        z = rng.uniform(.24,.336)
        r = rng.uniform(.016,.054)
        turned(f,(x,y,z-r*.6),(x+.007,y,z+r*.56),[(0,r*.5),(.48,r),(1,r*.48)],
               tint(COAL,rng.uniform(1.,3.)),5,cast=False)
    log(f,(-.365,-.403,.352),(.287,-.414,.37),.061)
    log(f,(-.316,-.24,.39),(.354,-.22,.366),.074)
    log(f,(.257,-.302,.411),(-.216,-.293,.493),.052)
    log(f,(-.295,-.330,.36),(.264,-.425,.532),.066)
    socket("firebox", f((0,-.39,.267)), True)
    source("hearth_lamp", f((0,-.495,.521)), (2.49,.861,.162), .137,.118)
