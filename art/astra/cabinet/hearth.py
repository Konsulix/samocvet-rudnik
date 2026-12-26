"""Split stone and the fire basket on wall three."""
import math
from carpenter import (V, Z, X, box, solid, beam, turned, rod, panel, profile, bridge,
                       tint, source, socket, rng, axis_frame, BRONZE, BLACK, COPPER,
                       IRON, STONE, MORTAR, COAL)

SOOT = ("Slate", (.16,.108,.085))


def brick(f, left, right, bottom, top, face, back, mat=STONE, bevel=.016, detail=1.):
    # Separate stones, including real returns into the throat. No projected
    # joints to detach from the masonry at a grazing angle.
    col = tint(mat, rng.uniform(.86,1.08))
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
        course(f,-.60,.60,z,z+.123,-.081,-.04,widths,SOOT,.007)
    for s in (-1,1):
        a,b = sorted((s*.575,s*.95))
        box(f,(a+.021,b-.021),(-.512,.017),(.11,1.257),MORTAR,.004)
        for i in range(4):
            z = .22+.195*i
            brick(f,a,b,z,z+.195,-.55,.031,detail=1.33)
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
    brick(f,-.956,.956,1.,1.263,-.557,.014,STONE,.023,1.2)
    course(f,-.983,.983,1.26,1.357,-.569,.0,[1,1,1],tint(STONE,.82),.009)
    brick(f,-1.057,1.057,1.345,1.472,-.668,.017,tint(STONE,1.04),.019)
    box(f,(-1.042,1.042),(-.674,-.42),(1.423,1.433),BRONZE,.002)
    # Quoin stones alternate with the stretchers in the chimney breast.
    box(f,(-.695,.695),(-.392,.03),(1.45,3.271),MORTAR,.01)
    patterns = [[.38,.67,.39],[.57,.52,.35],[.26,.41,.53,.24],[.48,.63,.33]]
    for i in range(8):
        z = 1.47+.235*i
        widths = patterns[i%4]
        if i >= 4:
            widths = widths[::-1]
        course(f,-.72,.72,z,z+.235,-.422,.035,widths)
    # The upper step sits under the sloping roof.
    box(f,(-.731,.731),(-.442,.013),(3.302,3.388),tint(STONE,.85),.012,zone="_3")


def grate(f):
    for x in (-.415,.415):
        turned(f,(x,-.532,.216),(x,-.532,.51),[(0,.033),(.13,.027),(.18,.021),
               (.84,.019),(.9,.034),(1,.028)],IRON,8)
        turned(f,(x,-.532,.504),(x,-.532,.585),
               [(0,.019),(.23,.034),(.49,.042),(.75,.034),(1,.009)],BRONZE,10)
        rod(f,(x,-.532,.302),(x,-.134,.302),.018,BLACK)
    for z in (.269,.418):
        box(f,(-.42,.42),(-.546,-.518),(z-.014,z+.014),BLACK,.004)
    for i in range(7):
        x = -.3+.1*i
        rod(f,(x,-.529,.243),(x,-.529,.452),.011,IRON,6)
        turned(f,(x,-.529,.431),(x,-.529,.484),[(0,.006),(.40,.022),(1,.002)],BRONZE,4)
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
             ("Coal",(.43,.11,.024)),0,cast=False,density=.28)


def build(f):
    masonry(f)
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
    log(f,(-.319,-.33,.385),(.262,-.433,.524),.060)
    log(f,(.28,-.307,.415),(-.176,-.29,.493),.048)
    socket("firebox", f((0,-.39,.267)), True)
    source("hearth_lamp", f((0,-.435,.538)), (1.92,.52,.069), .142,.111)
