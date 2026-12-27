"""Lapidary worktable and its tools. The machine comes from the game."""
import bpy
import prints
from craft import *


def machine(top):
    # The same model used on the grinding screen. Its brass, wood and
    # iron go through the same finishes as the room. Keep the two
    # distinctive printed surfaces in their exact original coordinates.
    g = top.at((-.638,.0,0),.748)
    enamel = ("Iron",(.171,.20,.193))
    palette = {"iron":enamel, "wood":RUSSET, "gold":BLUED, "Worn brass":COPPER,
               "belt":tint(SADDLE,.89), "plate":PRINT, "lap":PRINT}
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(prints.MACHINE))
    objects = set(bpy.data.objects)-before
    meshes = [a for a in objects if a.type=='MESH' and a.name!="Hand"]
    assert {a.name for a in meshes}=={"Base","Belt","Crank","Disc","DripCan","Flywheel",
                                    "GearA","GearB","Guard","Hub","Pulley","Shaft","Spindle"}
    foot = min((o.matrix_world@v.co).z for o in meshes for v in o.data.vertices)
    count = 0
    with thing("machine",g,"place_bench"):
        for o in sorted(meshes,key=lambda ob:ob.name):
            xf = o.matrix_world
            rotate = xf.to_3x3().inverted().transposed()
            m = o.data
            p = [(xf@v.co-Z*foot)*.276 for v in m.vertices]
            colors = []
            for slot in m.materials:
                if slot.name.startswith("Ruby"):
                    node = next(n for n in slot.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
                    col = node.inputs['Base Color'].default_value
                    colors.append(("Jewel",tuple(sqrt(k) for k in col[:3])))
                else:
                    colors.append(palette[slot.name])
            uv = m.uv_layers.active
            dirs = [(rotate@n.vector).normalized() for n in m.corner_normals]
            for poly in m.polygons:
                name = m.materials[poly.material_index].name
                st = None
                if name in prints.DECALS:
                    st = [prints.decal(name,*uv.data[i].uv) for i in poly.loop_indices]
                pts = [p[i] for i in poly.vertices]
                panel(g,pts,colors[poly.material_index],Y,st,density=.719,
                      normals=[dirs[i] for i in poly.loop_indices])
                count += len(pts)-2
    print("machine.glb excluding Hand:",len(meshes),"parts,",count,"source triangles")
    # These are the disposable imports only. Leave no duplicate model,
    # animation or hand in the scene sent to the GLB exporter.
    for o in objects:
        bpy.data.objects.remove(o,do_unlink=True)


def frame(f):
    for x in (-1.212,1.212):
        for y in (-.263,.263):
            g = f.at((x,y,0))
            rect(g,.174,.179,0,.849,OAK,.011,density=1.29)
            rect(g,.197,.199,0,.11,IRON,.009)
            rect(g,.20,.202,.094,.018,BRONZE,.003)
            for i in range(4):
                q = g.at((0,0,0),i*pi*.5)
                bead(q,(0,-.1,.05),.026,BRONZE)
                for z in (.241,.747):
                    box(q,(-.023,.023),(-.109,-.081),(z-.025,z+.023),LIGHT,.004)
        box(f,(x-.056,x+.056),(-.251,.25),(.182,.302),HEART,.008)
        box(f,(x-.041,x+.041),(-.358,.358),(.682,.811),RUSSET,.009)
        for side in (-1,1):
            box(f,(x-.086,x+.086),(side*.328-.032,side*.328+.032),(.68,.801),OAK,.008)
    for i in range(14):
        x = (i-6.5)*.167
        box(f,(x-.083,x+.083),(.248,.282),(.208,.808),tint(HEART,.84),
            .004,density=1.18)
    for z in (.164,.682):
        box(f,(-1.178,1.178),(.208,.316),(z,z+.131),OAK,.006)
    box(f,(-1.208,1.208),(-.301,-.222),(.745,.841),HEART,.007)
    # Thick slab, with worn corners, lighter nicks and shallow scoring.
    rect(f,2.8,.77,.84,.10,tint(OAK,1.13),.022,density=1.592,segments=3)
    rect(f,2.698,.711,.796,.045,HEART,.006)
    for j in range(172):
        x = rng.uniform(-1.34,1.34)
        d = rng.uniform(-.041,.039)
        b = rng.uniform(.0006,.0023)
        if j<96:
            z = rng.uniform(.87,.916)
            p = [(x,-.3857,z),(x+b*2,-.3857,z),(x+d,-.3857,z+.016)]
            m = LIGHT if j%3 else BROWN
        else:
            y = rng.uniform(-.341,.312)
            p = [(x,y,.9406),(x+b,y,.9406),(x+d,y+.042,.9406)]
            m = tint(LIGHT,1.11)
        panel(f,p,m,X,density=.35,cast=False)


def stool(f):
    # Local zero is the centre of the feet, not the top of the seat.
    with thing("stool",f,"place_bench"):
        lathe(f,[(.445,.20),(.458,.237),(.479,.241),(.486,.226)],IRON,24)
        lathe(f,[(.469,.196),(.478,.234),(.509,.241),(.55,.24),(.581,.231),
                 (.602,.206),(.615,.167),(.622,.073)],CORDOVAN,26,density=1.41)
        circle(f,(0,0,.576),.233,.0058,tint(CORDOVAN,1.28),24,6)
        circle(f,(0,0,.483),.237,.005,BLUED,24,5)
        for j in range(34):
            bead(f.at((0,0,0),tau*j/34),(0,-.239,.498),.0085,BLUED,6)
        for j in range(4):
            q = f.at((0,0,0),j*pi/2+.781)
            beam(q,(0,-.245,.01),(0,-.153,.453),.041,.043,IRON,.006)
            lathe(q.at((0,-.245,0)),[(0,.04),(.017,.041),(.021,.029)],BRONZE,10)
            bead(q,(0,-.235,.169),.025,BRONZE,10)
            bead(q,(0,-.247,.169),.011,COPPER,7)
        lathe(f,[(.156,.216),(.164,.221),(.184,.221),(.189,.216),(.187,.2),
                 (.158,.2),(.156,.216)],IRON,26,caps=False)
        circle(f,(0,0,.185),.217,.006,BRONZE,26,5)


def lamp(top):
    f = top.at((1.208,.182,0),.374)
    with thing("task_light",f):
        lathe(f,[(0,.127),(.012,.139),(.029,.136),(.039,.124),(.057,.12),
                 (.073,.084),(.084,.041),(.115,.029)],BLUED,20)
        for r,z in [(.133,.027),(.113,.06),(.041,.093)]:
            circle(f,(0,0,z),r,.005,BRONZE,16,5)
        joints = [(0,0,.132),(.092,0,.392),(-.205,0,.554)]
        for p in joints:
            rod(f,V(p)-Y*.04,V(p)+Y*.04,.036,PATINA,16)
            bead(f,V(p)-Y*.042,.03,BLUED,12)
            bead(f,V(p)-Y*.057,.014,BRONZE,8)
            box(f,(p[0]-.008,p[0]+.008),(-.07,-.064),(p[2]-.0015,p[2]+.0015),STEEL,.001)
        for a,b in zip(joints,joints[1:]):
            n = (V(a)-V(b)).cross(Y).normalized()
            for s in (-1,1):
                d = n*(s*.016)
                rod(f,V(a)+d,V(b)+d,.012,BLUED,10)
        g = lean(f,joints[-1],.46)
        lathe(g,[(-.203,.104),(-.194,.108),(-.176,.099),(-.139,.093),(-.114,.078),
                 (-.088,.046),(-.082,.04),(-.071,.041),(-.054,.031),(-.018,.021)],
              BLUED,20)
        circle(g,(0,0,-.201),.108,.008,STEEL,20,6)
        circle(g,(0,0,-.072),.04,.005,COPPER,16,5)
        disc(g,-.207,.006,.102,LIT,20)
        lathe(g,[(-.228,.03),(-.219,.049),(-.206,.061)],LIT,16)
        p = g((0,0,-.241))
        source("task_lamp",p,(.796,.455,.153),.087,.234,1,1.897)
        source("task_return",g((-.046,.08,-.315)),(.266,.128,.03),.108,.282,0,1.195)


def magnifier(top):
    f = top.at((.658,.129,0),-.421)
    with thing("magnifier",f):
        lathe(f,[(0,.073),(.015,.083),(.024,.068),(.029,.044),(.044,.022),
                 (.123,.014),(.14,.02),(.164,.016),(.173,.025)],BLUED,16)
        for z,r in [(.026,.06),(.057,.019),(.148,.021)]:
            disc(f,z,.011,r,COPPER,12)
        ball(f,(0,0,.182),.025,BLUED,9)
        rod(f,(-.038,0,.182),(.062,0,.182),.01,BLUED,9)
        rod(f,(-.051,0,.182),(-.021,0,.226),.011,PATINA,8)
        ball(f,(.054,0,.182),.015,BLUED,9)
        g = pitched(f,(-.113,0,.249),.97)
        circle(g,(0,0,0),.089,.012,BLUED,25,7)
        circle(g,(0,0,-.007),.084,.005,PATINA,25,5)
        with thing("glass_lens",g):
            a = [(cos(j*tau/25),sin(j*tau/25)) for j in range(25)]
            panel(g,[(x*.088,y*.088,0) for x,y in a],GLASS,X,
                  [(.5+x*.5,.5+y*.5) for x,y in a],cast=False)


def tools(top):
    m = top.at((.629,-.025,0),-.036)
    with thing("leather_mat",m):
        rect(m,1.058,.649,0,.009,COCOA,.004,density=1.49)
        rect(m,1.052,.641,.008,.003,tint(CORDOVAN,.848),.001,density=1.58)
        welt(m,1.023,.614,.011,.029,.0038,SADDLE,4)
        for j in range(4):
            g = m.at((0,0,.0117),j*pi/2)
            v = .29 if j%2==0 else .498
            for i in range(-14 if j%2 else -23,15 if j%2 else 24):
                x = i*.02
                panel(g,[(x-.007,-v-.001,0),(x+.006,-v,0),(x+.007,-v+.002,0),
                         (x-.006,-v+.001,0)],tint(SILK,.88),X,cast=False,density=.3)
    f = m.at((-.307,.148,.01))
    with thing("graver_pot",f):
        lathe(f,[(0,.071),(.016,.076),(.023,.064),(.145,.065),(.156,.072),
                 (.169,.068),(.167,.06),(.06,.054)],COPPER,16)
        circle(f,(0,0,.157),.07,.006,STEEL,16,5)
        circle(f,(0,0,.018),.071,.005,BLUED,16,5)
        for i in range(9):
            b = lean(f.at((0,0,0),tau*i/9),(0,0,.077),rng.uniform(.16,.47))
            z = rng.uniform(.162,.287)
            disc(b,0,z,.009,[IRON,RUSSET,BRONZE][i%3],7)
            disc(b,z-.008,.018,.011,COPPER,7)
            lathe(b,[(z+.01,.007),(z+.027,.001)],SILVER,6)
    with thing("pliers",m.at((-.258,-.144,.034),-.328)) as g:
        for i,s in enumerate((-1,1)):
            path = [(s*.061,-.144,0),(s*.047,-.044,.009),(s*.036,.039,0),
                    (-.019*s,.074,0)]
            tube(g,curve(path,7),.011,SADDLE,7,caps=True,cast=True)
            turned(g,path[-1],(-s*.003,.143,.0),[(0,.018),(.47,.013),(1,.006)],IRON,7)
        disc(g,-.017,.041,.021,IRON,9)
        disc(g,.024,.004,.012,BLUED,8)
    with thing("tweezers",m.at((.04,-.107,.018),-.263)) as g:
        for s in (-1,1):
            beam(g,(s*.003,-.141,0),(s*.021,.111,.008),.012,.011,SILVER,.002)
    with thing("scribe",m.at((.273,-.086,.034),-.306)) as g:
        a = pitched(g,(0,-.152,0),-pi*.5)
        lathe(a,[(0,.019),(.026,.032),(.134,.018),(.161,.022),(.19,.012)],RUSSET,10)
        disc(a,.141,.029,.023,BLUED,12)
        lathe(a,[(.17,.009),(.27,.005),(.299,.001)],SILVER,8)


def towel(f):
    g = f.at((-.197,0,.0))
    with thing("cloth",g):
        # The fabric flattens on the slab and forms longer folds as it falls.
        path = [(-.09,.009),(-.237,.009),(-.35,.007),(-.38,.001),(-.403,-.023),
                (-.408,-.069),(-.407,-.21),(-.423,-.292),(-.424,-.307),
                (-.424,-.317),(-.424,-.325),(-.429,-.366)]
        def fold(i,j):
            y,z = path[j]
            u = i/19
            w = max(0.,-z/.376)
            a = sin(u*14.+w*1.35)+.5*sin(u*25.-w)
            x = (u-.5)*(.302-.025*w) + w*.016*sin(u*11.)-.09*(y+.402)
            return V((x,y-.018*w*a-.021*min(1,w*3.1),z+.0095*a+.009*max(0.,1-j*.25)-.117*w*abs(u-.73)**1.39))
        def normal(i,j):
            u = fold(min(19,i+1),j)-fold(max(0,i-1),j)
            v = fold(i,max(j-1,0))-fold(i,min(j+1,len(path)-1))
            return u.cross(v).normalized()
        for j in range(len(path)-1):
            for i in range(19):
                m = CORDOVAN if j==7 or j==9 else tint(PUTTY,.877)
                # The hanging folds are ruled, but not planar. Give each
                # half its own receiving plane so it cannot shade itself.
                a,b,c,d = (i,j),(i+1,j),(i+1,j+1),(i,j+1)
                for tri in ((b,a,d),(b,d,c)):
                    panel(g,[fold(*p) for p in tri],m,Y,density=1.16,
                          normals=[normal(*p) for p in tri])
        for k in (0,19):
            tube(g,[fold(k,j) for j in range(len(path))],.006,PUTTY,4,side=X)
        for j in range(20):
            a = fold(j,11)
            rod(g,a,a-Z*rng.uniform(.012,.036)-Y*.004,.004,PUTTY,4,cast=False)


def build(wall):
    f = wall.at((0,-.435,0))
    with thing("workbench",f,"place_bench"):
        frame(f)
    top = f.at((0,0,.94))
    machine(top)
    with thing("tools",top,"place_bench"):
        tools(top)
        lamp(top)
        magnifier(top)
        towel(top)
    stool(wall.at((.22,-1.215,0),-.139))
