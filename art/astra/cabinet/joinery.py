"""An octagonal timber house. Run from a fresh Blender 5.2:
  blender -b --factory-startup --python-exit-code 1 -P joinery.py -- <temporary directory>
  python illuminate.py <same directory>
The dimensions, elevations and camera convention are those of house.py.
"""
from pathlib import Path
import math
import sys
import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from carpenter import (Frame, V, X, Y, Z, WORLD, box, solid, beam, panel, bridge,
                       rivet, tint, socket, export, section, rng, OAK, RUSSET, IRON, BRONZE,
                       NIGHT, HEART, BROWN, TIMBER, COPPER, FLOOR, LIME, MORTAR, PANE)
import fittings
import hearth
import cases
import loom
import desk
import mantel
import bench
import goldsmith
import conservatory
import entry
import geode

R = 4.4
AP = R * math.cos(math.pi/8)
W = R * math.sin(math.pi/8)                  # half a wall
H, EAVES, RISE, RING = 3.10, 3.30, 2.15, .42
GR, END, STEP = W-.15, .16+2.3+.15, .14    # half width, furthest point, floor of the garden
BAY = [(-GR, 0), (-GR, END-1.10), (-GR+.95, END),
       (GR-.95, END), (GR, END-1.10), (GR, 0)]


def radial(deg, distance=AP):
    a = math.radians(deg)
    out = V((math.sin(a), math.cos(a), 0))
    return Frame(distance*out, out.cross(Z), out, Z)


def wall(k):
    return radial(45*(k-1))


def anchors():
    # Footprints at the middle of the base. The tapestry hangs clear of the dado.
    anchors = [("stones", -.33, 0), ("desk", -.775, 0), ("fire", -.85, 0),
               ("door", -.10, 0), ("garden", 1.30, STEP), ("jewels", -.245, 0),
               ("tapestry", -.09, .35), ("bench", -.435, 0)]
    for k, (name, depth, height) in enumerate(anchors, 1):
        socket("place_"+name, wall(k)((0, depth, height)), True)
    for i, x in enumerate((-.65, 0, .65)):
        socket("place_niche_"+str(i), wall(8)((x, .13, 1.50)), True)
    socket("place_carpet", V((0, 0, 0)))


def floor():
    # Boards run towards the stones. Stagger the short ends; the nail pairs
    # follow them, never a repeated decal across the floor.
    panel(WORLD, [(x, y, -.029) for x, y in ((-AP,-AP), (AP,-AP), (AP,AP), (-AP,AP))], MORTAR, Y)
    x = -AP
    while x < AP-.001:
        width = .273+rng.uniform(-.031, .031)
        if x+width > AP-.14:
            width = AP-x
        a, b = x+.0024, x+width-.0024
        reach = lambda u: min(AP+.018, AP*math.sqrt(2)-abs(u)+.016)
        ends = min(reach(a), reach(b))
        joints = []
        p = -ends+rng.uniform(.65, 3.36)
        while p < ends-.46:
            joints.append(p)
            p += rng.uniform(2.40, 4.28)
        level = rng.uniform(-.0018, .0003)
        for j in range(len(joints)+1):
            lo = lambda u: -reach(u) if j == 0 else joints[j-1]+.002
            hi = lambda u: reach(u) if j == len(joints) else joints[j]-.002
            shape = [(a, lo(a)), (b, lo(b)), (b, hi(b)), (a, hi(a))]
            mat = tint(FLOOR, rng.uniform(.94, 1.055))
            solid(WORLD, [(u, v, z) for z in (level-.026, level) for u, v in shape],
                  bridge(4), mat, Y, .005, density=1.38)
            for y in ([joints[j-1]+.044] if j else []) + ([joints[j]-.044] if j < len(joints) else []):
                for u in (a+.044, b-.044):
                    u += rng.uniform(-.004, .004)
                    # The end of a flush flooring nail is about five pixels.
                    # An inlaid square needs no barrel or buried underside.
                    panel(WORLD, [(u+dx,y+dy,level+.0014) for dx,dy in
                                  ((-.007,-.004),(.004,-.007),(.007,.004),(-.004,.007))],
                          BRONZE, X, cast=False, density=.2)
        x += width


def dado(f, a, b, top=.818, full=True, passage=False):
    # Tongue and groove. Backing remains visible in the joints.
    n = max(1, round((b-a)/.168))
    pitch = (b-a)/n
    if passage:
        # A continuous plinth and the same pitch of wainscot under the
        # hanging. No break in the skirting to betray the opening.
        box(f, (a,b), (-.014,.06), (-.015,.412), BROWN, 0, density=.4)
        runs = [(a,-loom.JAMB),(loom.JAMB,b)]
        for side in runs:
            box(f,side,(-.014,.06),(.412,top), BROWN,0,density=.4)
    else:
        runs = [(a,b)]
        box(f, (a,b), (-.014,.06), (-.015,top), BROWN, 0, density=.4)
    for i in range(n):
        xi = a+i*pitch
        box(f, (xi+.0015, xi+pitch-.0015), (-.035+rng.uniform(-.002,.002), -.013),
            (.015,.412 if passage and abs(xi+pitch*.5)<loom.JAMB else top),
            tint(HEART, rng.uniform(.76, .97)), .0047, density=.86)
    box(f, (a,b), (-.059, .0), (0,.107), HEART)
    box(f, (a,b), (-.066, -.012), (.087,.124), OAK)
    if full:
        for run in runs:
            box(f, run, (-.048,.0), (.756,.843), HEART)
            box(f, run, (-.064,.0), (.822,.864), OAK)
            box(f, run, (-.056, -.03), (.783,.803), RUSSET, .003)


def wall_finish(k):
    f = wall(k)
    a, b = -W-.024, W+.024
    # Keep one set of UV coordinates right across the lime.
    def lime(l, r, bottom, top, bottom2=None):
        bottom2 = bottom if bottom2 is None else bottom2
        corners = [(l, bottom), (r, bottom2), (r, top), (l, top)]
        uv = [(x/3.5+k*.273, -h/3.5+k*.217) for x, h in corners]
        panel(f, [(x, 0, h) for x, h in corners], LIME, X, uv=uv, density=1.35)

    if k == 2:
        for x, xx in [(a, -1.25), (1.25, b)]:
            lime(x, xx, .84, H+.016)
            dado(f, x, xx)
        dado(f, -1.25, 1.25, .593, False)
        for i in range(24):
            l, r = (math.pi*t/24 for t in (i, i+1))
            lime(-1.25*math.cos(l), -1.25*math.cos(r), 1.55+1.25*math.sin(l),
                 H+.016, 1.55+1.25*math.sin(r))
        fittings.window(f)
    elif k == 4:
        for x, xx in [(a, -.525), (.525, b)]:
            lime(x, xx, .84, H+.016)
            dado(f, x, xx)
        lime(-.525, .525, 2.10, H+.016)
        fittings.door(f)
    elif k == 7:
        dado(f, a, b, passage=True)
        for x,xx in ((a,-loom.JAMB),(loom.JAMB,b)):
            lime(x,xx,.84,H+.016)
        lime(-loom.JAMB,loom.JAMB,2.214,H+.016)
        loom.passage(f)
    else:
        dado(f, a, b)
        if k == 8:
            lime(a, -1.02, .84, H+.016)
            lime(1.02, b, .84, H+.016)
            lime(-1.02, 1.02, .84, 1.375)
            lime(-1.02, 1.02, 2.22, H+.016)
        else:
            lime(a, b, .84, H+.016)
    box(f, (a,b), (-.106,.151), (H,EAVES), TIMBER, .012)
    box(f, (a,b), (-.094,.055), (H-.032,H+.028), tint(TIMBER,.71), .006)
    box(f, (a,b), (-.114,-.065), (H+.021,H+.044), tint(TIMBER,.92), .004)
    for s in (-1, 1):
        fittings.knee(f,s*(W-.158),-s,H-.032,.484,.559,(-.103,-.012))


def roof_frame(k):
    """Local X across the ceiling, Y away from the room, Z up the slope."""
    f = wall(k)
    p = f((0, 0, EAVES))
    d = -f.y * ((R-RING)*math.cos(math.pi/8)) + Z*RISE
    return Frame(p, f.x, d.normalized().cross(f.x), d.normalized()), d.length


def roof(k):
    f, length = roof_frame(k)
    width = lambda t: W*(1-t*(R-RING)/R)
    w1 = width(1)
    outline = [(-W,0,0), (W,0,0), (w1,0,length), (-w1,0,length)]
    if k == 5:
        panel(f, outline, PANE, cast=False, zone="_5")
        for t in (-.5, 0, .5):
            beam(f, (W*t,.0,0), (w1*t,.0,length), .076, .094, BROWN, .005)
        for u in (.2,.4,.6,.8):
            w = width(u)
            box(f, (-w,w), (-.033,.020), (length*u-.023,length*u+.023), IRON, .004)
        return
    panel(f, [(x,.025,z) for x,y,z in outline], tint(NIGHT, .38))
    # Each plank ends on a hip rafter. They don't converge or stretch at
    # the crown. The middle seam hides under a jack.
    pitch = W/8
    for i in range(-8, 8):
        a, b = i*pitch+.0023, (i+1)*pitch-.0023
        top = lambda x: min(length, (W-abs(x))/(W-w1)*length)
        panel(f, [(a,0,0), (b,0,0), (b,0,top(b)), (a,0,top(a))],
              tint(NIGHT, rng.uniform(.86, 1.1)), Z, density=.98)
        for x, sign in ((a,-1), (b,1)):
            u = x+sign*.003
            shape = [(x,0,0), (u,.008,0), (u,.008,top(u)), (x,0,top(x))]
            if sign < 0:
                shape.reverse()
            panel(f, shape, tint(NIGHT, .66), Z, density=.46)
    beam(f, (0,-.077,.009), (0,-.077,length-.08), .129,.161, TIMBER,.010)
    t = length*.5
    w = width(.5)
    box(f, (-w,w), (-.192,-.048), (t-.072,t+.072), TIMBER,.009)
    box(f, (-.086,.086), (-.205,-.189), (t-.084,t+.084), IRON,.006)
    for x in (-.054,.054):
        rivet(f,x,-.205,t,.018,COPPER)
    # A short iron shoe at the foot of the jack. A row of hand-driven
    # nails over the wall plate, a few of the old heads driven in pairs.
    box(f,(-.069,.069),(-.171,-.034),(.091,.184),BRONZE,.005)
    for z in (.114,.16):
        rivet(f,.0,-.172,z,.014,IRON,6)
    for i in range(-7,7):
        x = (i+.5)*pitch
        z = rng.uniform(.179,.221)
        for j in range(2 if rng.random()<.21 else 1):
            u = x+rng.uniform(-.032,.024)+j*.041
            rivet(f,u,-.002,z+rng.uniform(-.012,.013),rng.uniform(.009,.013),BRONZE,7)


def hip(k):
    f = radial(22.5+45*(k-1), R)
    box(f, (-.121,.121), (-.181,.097), (-.018,EAVES+.023), TIMBER, .014)
    for z, h, dx, dy, mat in ((.077,.153,.143,-.203,HEART),
                               (.164,.044,.14,-.201,RUSSET),
                               (H+.046,.131,.135,-.200,IRON),
                               (H-.518,.106,.133,-.194,IRON)):
        box(f, (-dx,dx), (dy,.021), (z-h/2,z+h/2), mat, .006, density=.9)
        if mat == IRON:
            for x in (-.079,.079):
                rivet(f, x,dy,z,.019,BRONZE,6)
    section(None)
    d = V((0, RING-R, RISE))
    rafter = Frame(f((0,0,EAVES)), f.x, f.axis(d.normalized().cross(X)), f.axis(d.normalized()))
    box(rafter, (-.102,.102), (-.222,.033), (0,d.length), TIMBER, .012)
    u = d.length*.50
    box(rafter, (-.112,.112), (-.244,-.10), (u-.097,u+.097), IRON,.007)
    for x in (-.071,.071):
        for z in (-.054,.054):
            rivet(rafter,x,-.244,u+z,.016,BRONZE)


def garden():
    f = wall(5)
    roof_z = lambda y: EAVES-.20*y
    end_y = lambda x: END-max(0.,abs(x)-GR+.95)*1.10/.95
    rim = lambda y: GR-max(0.,y-END+1.10)*.95/1.10
    solid(f, [(x,y,z) for z in (-.088,STEP-.029) for x,y in BAY],
          bridge(6), MORTAR, X, .008)
    for i in range(14):
        x0 = (i/7-1)*GR+.002
        x1 = x0+GR/7-.004
        deck = [(x0,0),(x1,0),(x1,end_y(x1)),(x0,end_y(x0))]
        solid(f, [(x,y,z) for z in (STEP-.032,STEP) for x,y in deck],
              bridge(4), FLOOR, Y, .004)
    box(f, (-GR,GR), (-.041,.03), (0,STEP-.02), HEART,.005)
    box(f, (-GR,GR), (-.060,.047), (STEP-.044,STEP+.001), OAK,.006)
    box(f, (-GR,GR), (-.062,-.058), (STEP-.037,STEP-.031), BRONZE,.001)
    # A true five-panel bay. Each section has a local frame for its
    # sill, transom and lead bars. The eaves meet the pitched glass above.
    for i, ((x0,y0),(x1,y1)) in enumerate(zip(BAY,BAY[1:])):
        span = V((x1-x0,y1-y0,0))
        length = span.length
        right = f.axis(span.normalized())
        ff = Frame(f((x0,y0,0)), right, Z.cross(right), Z)
        z0,z1 = roof_z(y0),roof_z(y1)
        n = max(2,round(length/.62))
        panel(ff, [(0,.018,.62), (length,.018,.62), (length,.018,z1), (0,.018,z0)],
              PANE, cast=False, zone="_5")
        box(ff, (0,length), (-.035,.10), (STEP-.027,.617), BROWN,.004)
        for j in range(3):
            a, b = j*length/3, (j+1)*length/3
            box(ff, (a+.007,b-.007), (-.054,-.032), (STEP,.587), HEART,.007)
            box(ff, (a+.043,b-.043), (-.065,-.044), (STEP+.062,.552), BROWN,.006)
        box(ff, (0,length), (-.112,.104), (.579,.68), OAK,.008)
        box(ff, (0,length), (-.074,.042), (.551,.58), IRON,.005)
        for j in range(n):
            x = length*j/n
            top = z0+(z1-z0)*j/n
            post = j == 0
            d = .053 if post else .024
            box(ff, (x-d,x+d), (-d,d), (.63,top), HEART if post else IRON,.005)
            if post:
                for z in (.706,2.14,top-.17):
                    box(ff, (x-d-.01,x+d+.01), (-d-.008,d+.011), (z-.038,z+.038), BRONZE,.003)
                    rivet(ff, x,-d-.008,z,.012,COPPER)
        box(ff, (0,length), (-.026,.018), (2.125,2.175), IRON,.004)
        beam(ff, (0,0,z0-.048),(length,0,z1-.048),.116,.13, HEART,.009, side=Y)
    panel(f, [(x,y,roof_z(y)) for x,y in BAY], PANE, cast=False, zone="_5")
    for x in (-W*.5,0,W*.5):
        d = end_y(x)
        beam(f,(x,0,EAVES),(x,d,roof_z(d)),.074,.095, BROWN,.005)
    for y in (.8,1.6):
        w = rim(y)
        beam(f,(-w,y,roof_z(y)),(w,y,roof_z(y)),.046,.058, IRON,.004,side=Y)
    box(f, (-W,W), (-.043,.044), (EAVES-.047,EAVES+.037), HEART,.006)
    for s in (-1,1):
        box(f, sorted((s*GR, s*(W+.008))), (-.076,.125), (0,EAVES), OAK,.008)
        # narrow wedges where the splayed hips reach the open sides
        beam(f, (s*(GR+.018),0,EAVES), (s*GR,END-1.10,roof_z(END-1.10)),
             .082,.102, HEART,.007)
        fittings.sconce(f, s*(W-.058), 2.035, "garden", 1 if s > 0 else 0)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    anchors()
    floor()
    for k in range(1, 9):
        rng.seed(17377+k)
        section(k)
        if k != 5:
            wall_finish(k)
        hip(k)
        rng.seed(35851+k)
        roof(k)
    section(5)
    rng.seed(2884)
    garden()
    section("high")
    fittings.crown(EAVES+RISE)
    section(3)
    rng.seed(1684)
    hearth.build(wall(3))
    # Picture lights clear the books on the cornices.
    section(6)
    fittings.picture_light(wall(6), 2.459, "jewels")
    section(1)
    fittings.picture_light(wall(1), 2.784, "stones")
    for i,k in enumerate((6,7)):
        section(k)
        fittings.sconce(radial(22.5+45*(k-1), R-.120), 0., 1.99, "west", i)
    rng.seed(96012)
    cases.stones(wall(1))
    rng.seed(84151)
    cases.bays(wall(8))
    rng.seed(40238)
    loom.hanging(wall(7))
    loom.rug()
    rng.seed(8468)
    desk.build(wall(2))
    rng.seed(4770)
    mantel.build(wall(3))
    rng.seed(64511)
    bench.build(wall(8))
    rng.seed(7873)
    goldsmith.build(wall(6))
    rng.seed(3521)
    conservatory.build(wall(5))
    rng.seed(51311)
    entry.build(wall(4))
    rng.seed(26612)
    geode.build(wall(7))
    export(HERE.parents[2]/"godot/assets/cabinet3d", Path(sys.argv[sys.argv.index("--")+1]))


if __name__ == "__main__":
    build()
