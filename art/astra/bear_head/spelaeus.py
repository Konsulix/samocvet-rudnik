"""Ursus spelaeus. Run inside Blender 5.2 with -- <work directory> [options].

Build in right-handed studio space (Y up, +Z towards the player). Work in
decimetre-sized units so the cheek, nose leather and even eyelids can all
be sculpted on the same grids. No stock meshes, image maps or addons.
The two floats carried in UV2 are the mandible and snarl skin weights.
Both the turntable and the GPU use these same bind coordinates and weights.
"""
import argparse
import math
import sys
import time
from pathlib import Path
import numpy as np
from numpy import sin, cos, exp, pi
import bpy
from mathutils import Vector

cli = argparse.ArgumentParser()
cli.add_argument('out', type=Path)
cli.add_argument('--views', default='front,three,side,back')
cli.add_argument('--res', type=int, default=960)
cli.add_argument('--samples', type=int, default=24)
cli.add_argument('--jaw', type=float, default=1.0)
cli.add_argument('--snarl', type=float, default=1.0)
cli.add_argument('--coat', type=float, default=1.0, help='density of close-up hair')
cli.add_argument('--pack', action='store_true', help='also write array mesh interchange')
cli.add_argument('--save', action='store_true')
cli.add_argument('--cpu', action='store_true')
opts = cli.parse_args(sys.argv[sys.argv.index('--')+1:])
opts.out.mkdir(exist_ok=True, parents=True)
start = time.perf_counter()
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
FUR, NOSE, LIP, GUM, ENAMEL, EYE, IRIS, PUPIL, TONGUE, HAIR, SILK, SCAR, SALIVA = range(13)
ROUGH = (.735,.439,.487,.481,.389,.262,.248,.251,.449,.63,.4,.49,.136)
L = lambda *x: np.array(x, dtype=float)


def log(*args):
    print('%.2f' % (time.perf_counter()-start), *args, flush=True)


def clamp(t):
    return np.clip(t, 0., 1.)


def fade(lo, hi, t):
    x = clamp((t-lo)/(hi-lo))
    return x*x*(3-2*x)


def col(t):
    return np.asarray(t)[..., None]


def mix(a, b, t):
    return np.asarray(a)*(1-col(t))+np.asarray(b)*col(t)


def vec(*args):
    return np.stack(np.broadcast_arrays(*args), -1)


def norm(p):
    return np.sqrt(np.maximum(1.e-18, (p*p).sum(-1)))


def unit(p):
    return p / col(norm(p))


def xyz(p):
    return np.moveaxis(p, -1, 0)


def blender(p):
    return (p[..., [0,2,1]]*L(1,-1,1)).reshape(-1,3).astype('f')


def lin(c):
    return np.power(clamp(c), 2.2)


def wave(p):
    # A continuous field in rest space. Neighbouring tufts share the swirl.
    x,y,z = xyz(p)
    return (sin(1.7*x-2*y+sin(z*1.1))*cos(z+0.6*y)
            + .62*sin(3.83*z+2.7*y+cos(x*3.4))*cos(2*x-z)
            + .32*sin(8.16*x+4.5*y-6.2*z)*sin(6*y+z))


def knots(q, values):
    # Cubic Hermite spline with non-uniform sample positions.
    samples = np.asarray(values, dtype=float)
    t = samples[:,0]
    v = samples[:,1:]
    d = (v[1:]-v[:-1])/col(t[1:]-t[:-1])
    tang = np.vstack((d[0],(d[1:]+d[:-1])*0.5,d[-1]))
    i = np.clip(np.searchsorted(t,q)-1,0,len(t)-2)
    span = t[i+1]-t[i]
    u = clamp((q-t[i])/span)
    return mix(v[i], v[i+1], u*u*(3-2*u)) + col(span*u*(1-u))*mix(tang[i], -tang[i+1], u)


def grid(nv, nu, wrap=False):
    return np.meshgrid(np.linspace(0,1,nu,endpoint=not wrap),np.linspace(0,1,nv))


def mesh_faces(nv, nu, wrap):
    j,i = np.mgrid[0:nv-1, 0:nu if wrap else nu-1]
    a = j*nu+i
    b = j*nu+(i+1)%nu
    return np.stack((vec(a,b,b+nu),vec(a,b+nu,a+nu)),axis=2).reshape(-1,3)


# Fleshy parts are modelled in repose. Curl rolls the whisker pad up and
# slightly away from the gum. Hinge pivots the entire lower dental arcade.
def pose(p, weights, jaw, snarl):
    a,b = xyz(weights)
    x,y,z = xyz(p)
    sn = b*snarl
    arch = fade(.64,1.53,z)
    q = a*jaw*.594
    sy = y+.247+sn*(.168+.068*arch+.036*sin(11*x+2*z))
    sz = z-.042-sn*(.084-.040*arch)
    return vec(x+x*sn*.067, sy*cos(q)-sz*sin(q)-.247, sy*sin(q)+sz*cos(q)+.042)


class Geometry:
    def __init__(self):
        self.parts = []
        self.grooms = []
        self.mats = {}

    def add(self, name, p, f, n, albedo, kind, weights, uv):
        p = p.reshape(-1,3)
        f = f.reshape(-1,3).astype('i')
        n = n.reshape(-1,3)
        c = clamp(np.broadcast_to(np.array(albedo).reshape(-1,3), p.shape))
        weights = np.broadcast_to(np.asarray(weights).reshape(-1,2), (len(p),2))
        uv = np.broadcast_to(np.asarray(uv).reshape(-1,2),(len(p),2))
        assert np.isfinite(p).all() and np.isfinite(n).all() and np.isfinite(c).all(), name
        cross = np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
        f = f[(cross*cross).sum(1)>1.e-20]
        # At a pinched corner choose a neighbouring normal, never a zero vector.
        zero = norm(n)<.5
        if zero.any():
            n = n.copy()
            n[zero] = L(0,1,0)
        self.parts.append((name,p,f,n,c,kind,weights,uv))

    def patch(self, name, p, albedo, kind=FUR, jaw=0., lip=0., wrap=False,
              outward=None, reverse=False, groom=None, uv=None, normal=None):
        nv,nu,_ = p.shape
        f = mesh_faces(nv,nu,wrap)
        if normal is None:
            du = np.roll(p,-1,1)-np.roll(p,1,1) if wrap else np.gradient(p,axis=1)
            n = unit(np.cross(du,np.gradient(p,axis=0)))
        else:
            n = normal
        if outward is not None:
            reverse = np.mean(np.sum((p-outward)*n,-1))<0
        if reverse:
            f = f[:,::-1]
            n = -n
        weights = np.broadcast_to(vec(jaw,lip), p.shape[:-1]+(2,))
        if uv is None:
            uv = vec(*grid(nv,nu,wrap))
        self.add(name,p,f,n,albedo,kind,weights,uv)
        if groom:
            self.grooms.append((groom, self.parts[-1]))
        return n

    def tube(self, name, line, radius, color, kind, jaw=0., lip=0., sides=9,
             axes=(0.,1.,0.), flat=1.):
        # A soft rolled edge, or a tapered hair. Avoid the cross product
        # singularity when the path is locally parallel to the guide axis.
        t = unit(np.gradient(line,axis=0))
        v = np.cross(t,axes)
        low = norm(v)<.015
        v[low] = np.cross(t[low],L(1.,0.,0.))
        v = unit(v)
        w = unit(np.cross(t,v))
        u = np.linspace(0,2*pi,sides,endpoint=False)[None,:,None]
        r = np.broadcast_to(radius,(len(line),))[:,None,None]
        p = line[:,None]+r*(v[:,None]*cos(u)+w[:,None]*sin(u)*flat)
        c = np.broadcast_to(color,line.shape)[:,None]*np.ones((1,sides,1))
        def stretch(a):
            return np.broadcast_to(a,(len(line),))[:,None]+np.zeros((1,sides))
        self.patch(name,p,c,kind,stretch(jaw),stretch(lip),wrap=True,
                   outward=line[:,None])

    def ball(self, name, center, scale, color, kind, jaw=0., lip=0., res=16, orient=None):
        u,v = grid(res+1,res*2,True)
        a = u*2*pi
        b = (v-.5)*(pi-.002)
        p = vec(sin(a)*cos(b),sin(b),cos(a)*cos(b))*scale
        if orient is not None:
            p = p @ orient
        self.patch(name,p+center,color,kind,jaw,lip,wrap=True,outward=center)


geo = Geometry()

# From the withers to the philtrum. Each transverse section specifies
# the sagittal crest, frontal breadth, arch, masseter, flews and palate.
# At the orbit the skull drops quite abruptly onto the nasal bridge.
CRANIUM = [
# z   crest    temple       brow          malar        cheek        jowl        lip         palate     mid
(-2.51,-.175,.021,-.177,.033,-.18,.039,-.202,.04,-.23,.038,-.259,.032,-.27,.018,-.281,-.288),
(-2.431,.53, .26,.49, .48,.32, .62,.077, .69,-.27, .61,-.59, .47,-.863, .265,-1.03,-1.09),
(-2.17,1.12, .49,1.04,.91,.69,1.17,.23,1.30,-.31,1.24,-.89, .93,-1.34,.50,-1.56,-1.61),
(-1.65,1.27, .49,1.16,.94,.79,1.19,.28,1.31,-.23,1.22,-.79, .93,-1.28,.49,-1.53,-1.56),
(-1.22,1.15, .41,1.08,.83,.80,1.10,.42,1.20,-.11,1.14,-.65, .88,-1.12,.46,-1.30,-1.37),
(-.80, .965, .36,.92, .74,.71, .97,.40,1.075,.01,1.04,-.48, .82,-.86, .46,-1.06,-1.13),
(-.46, .891, .35,.865,.67,.713,.88,.455,.985,.068,.973,-.32,.81,-.65,.48,-.856,-.921),
(-.11, .877, .33,.842,.61,.72,.845,.467,.981,.109,.98,-.241,.788,-.539,.483,-.687,-.727),
(.20, .846, .30,.809,.55,.69,.771,.45,.923,.144,.883,-.175,.721,-.445,.410,-.560,-.594),
(.39, .79, .257,.752,.483,.627,.648,.395,.781,.132,.737,-.159,.582,-.381,.382,-.502,-.523),
(.534,.713,.211,.671,.405,.578,.547,.359,.618,.098,.579,-.174,.470,-.341,.315,-.386,-.372),
(.635,.619,.197,.583,.357,.491,.459,.311,.511,.061,.483,-.197,.417,-.330,.302,-.329,-.305),
(.72,.501,.177,.483,.321,.396,.386,.267,.422,.029,.422,-.226,.386,-.347,.316,-.309,-.253),
(.79,.402,.163,.385,.276,.319,.336,.188,.37,-.01,.383,-.256,.349,-.377,.288,-.298,-.222),
(.86,.344,.153,.326,.256,.242,.307,.127,.352,-.048,.36,-.286,.329,-.406,.273,-.302,-.214),
(1.02,.292,.143,.267,.248,.18,.302,.073,.343,-.096,.354,-.278,.325,-.419,.28,-.306,-.211),
(1.245,.24,.14,.217,.238,.139,.301,.014,.346,-.130,.342,-.292,.313,-.443,.268,-.318,-.208),
(1.395,.198,.137,.174,.241,.077,.3,-.033,.329,-.151,.322,-.31,.284,-.447,.252,-.33,-.212),
(1.50,.157,.128,.125,.23,.041,.27,-.054,.302,-.168,.288,-.316,.243,-.438,.212,-.339,-.21),
(1.589,.116,.107,.079,.173,-.015,.208,-.094,.235,-.182,.223,-.32,.17,-.433,.152,-.35,-.26),
(1.647,.036,.076,.013,.126,-.063,.151,-.136,.16,-.211,.149,-.325,.109,-.422,.089,-.366,-.343),
(1.684,-.109,.045,-.116,.069,-.145,.077,-.193,.081,-.239,.071,-.320,.05,-.403,.02,-.381,-.36),
(1.697,-.191,.021,-.207,.026,-.231,.029,-.248,.030,-.274,.025,-.31,.013,-.356,.007,-.35,-.34)
]
MANDIBLE = [
(-.68,-.469,.22,-.47,.411,-.494,.53,-.547,.584,-.606,.532,-.698,.397,-.793,.217,-.85,-.867),
(-.20,-.369,.226,-.361,.418,-.368,.528,-.42,.552,-.536,.510,-.66,.362,-.757,.17,-.804,-.821),
(.21,-.293,.162,-.30,.317,-.311,.412,-.355,.459,-.475,.441,-.593,.32,-.705,.164,-.749,-.769),
(.56,-.298,.155,-.32,.254,-.332,.351,-.364,.406,-.46,.38,-.568,.29,-.674,.143,-.728,-.74),
(.79,-.335,.122,-.341,.209,-.344,.299,-.38,.336,-.47,.302,-.57,.236,-.641,.121,-.675,-.693),
(1.1,-.350,.101,-.36,.183,-.369,.265,-.398,.292,-.471,.285,-.575,.213,-.653,.134,-.704,-.725),
(1.37,-.367,.099,-.367,.177,-.373,.218,-.413,.264,-.483,.261,-.583,.209,-.662,.123,-.701,-.716),
(1.50,-.38,.067,-.381,.134,-.40,.17,-.43,.197,-.487,.195,-.566,.159,-.616,.091,-.644,-.651),
(1.58,-.425,.045,-.42,.088,-.431,.115,-.448,.135,-.483,.122,-.55,.091,-.583,.048,-.599,-.602),
(1.61,-.458,.016,-.459,.034,-.464,.038,-.479,.043,-.489,.039,-.503,.028,-.514,.015,-.519,-.521),
(1.612,-.488,.002,-.488,.003,-.489,.004,-.49,.004,-.491,.003,-.492,.003,-.493,.001,-.494,-.495)
]


def section(z, v, profiles):
    coeff = knots(z, profiles)
    tip = coeff[...,0]
    bottom = coeff[...,-1]
    controls = np.concatenate((vec(0,tip)[...,None,:],coeff[...,1:-1].reshape(z.shape+(7,2)),
                               vec(0,bottom)[...,None,:]),axis=-2)
    # Reflect the tangents at the midline.
    extra = np.concatenate((controls[...,1:2,:]*L(-1,1),controls,
                            controls[...,-2:-1,:]*L(-1,1)),axis=-2)
    i = np.minimum(v.astype(int),7)
    a,b,c,d = [np.take_along_axis(extra, (i+j)[...,None,None],axis=-2)[...,0,:] for j in range(4)]
    u = v-i
    return mix(b,c,u*u*(3-2*u))+.5*col(u*(1-u))*mix(c-a,b-d,u)


def eyespace(p):
    x,y,z = xyz(p)
    # tangent goes towards the ear, front normal towards the camera
    t = (.861*(np.abs(x)-.389)-.509*(z-.693))
    h = y-.314-.18*t
    depth = (.509*(np.abs(x)-.389)+.861*(z-.693))
    return t,h,depth


def scars(p):
    x,y,z = xyz(p)
    # Two healed furrows above one orbit, a shorter mark across the bridge
    # and a pale, puckered seam on the opposing cheek.
    s = np.zeros_like(y)
    for ox,oy,oz,k,w,l,skew in [
        (-.493,.535,.574,-.83,.031,.33,.23),
        (-.565,.471,.526,-.817,.023,.281,.26),
        (.311,.033,1.108,.385,.017,.19,-.372),
        (.689,.127,.443,.137,.043,.396,-.006),
        (-.757,.052,.377,.349,.035,.416,.109)]:
        a = (x-ox)*math.copysign(1,ox)
        b = y-oy
        d = (z-oz)
        g = a*.73-d*skew-k*b + .004*sin(41*b+ox*3)+.0023*sin(97*b)
        dist = (b/l)**2 + (d/(l*1.1))**2 + (a/l)**2*.38
        s += exp(-(g/(w*(1.+.117*sin(b*79-2*a)+.149*cos(d*111+95*b))))**2)*fade(1.25,.48,dist)
    return clamp(s)


def muzzle(p):
    x,y,z = xyz(p)
    return fade(.45,1.36,z)*(.68+.32*fade(-.28,.13,y))


def hide(p, jaw=False):
    x,y,z = xyz(p)
    u = np.abs(x)
    a = .5+.26*wave(p*4.85)+.13*wave(p*13.4)+.083*wave(p*37)+.034*wave(p*74)
    brown = mix(L(.117,.073,.054), L(.383,.251,.159),clamp(a))
    guard = clamp(.45+.28*wave(p*3.4+3)+.18*wave(p*16.1))
    lights = fade(-.51,.7,y)*(.53+.33*guard)
    f = mix(brown,L(.481,.362,.258),lights)
    f *= col(1+.14*wave(p*6.8)+.065*wave(p*17.4))
    if jaw:
        f = mix(brown,L(.504,.404,.306),fade(.68,1.48,z)*(.5+.47*guard))
        return f*col(.63+.37*fade(-.4,-.54,y))
    t,h,d = eyespace(p)
    mask = exp(-((t/.239)**2+(h/.175)**2+(d/.222)**2))
    cheek = exp(-((z-.58)**2/.125+(y+.064)**2/.089))
    f = mix(f,L(.317,.208,.127),cheek*.44)
    f = mix(f,L(.671,.566,.457),muzzle(p)*(.52+.37*guard))
    f = mix(f,L(.104,.061,.041),clamp(mask*1.42))
    nose = fade(1.49,1.71,z)*(.61+.39*fade(.15,.024,u))
    f = mix(f,L(.105,.077,.062),nose)
    f = mix(f,L(.22,.167,.135),fade(-.208,-.418,y)*fade(.57,1.04,z))
    f = mix(f,L(.63,.408,.317),scars(p)*clamp(.954+.195*wave(p*58)))
    return f


def face():
    for low,profile,nz,nq in [(False,CRANIUM,119,112),(True,MANDIBLE,62,68)]:
        # spend the resolution on bone, not on the receding neck
        u,v = grid(nz,nq,True)
        z = np.interp(v,np.linspace(0,1,len(profile)),np.array(profile)[:,0])
        b = (np.minimum(u,1-u)*16)
        x,y = xyz(section(z,b,profile))
        x = x*np.sign(.5-u)
        p = vec(x,y,z)
        if low:
            j = fade(-.43,.462,z)
            m = fade(1.,4.8,b)
            p += vec(x,-.7,z*.25)*col(m*(.005*wave(p*7)+.002*wave(p*21)))
            c = mix(L(.188,.09,.08),hide(p,True),m)
            geo.patch('Mandible • mental pad',p,c,FUR,j,wrap=True,
                      outward=vec(0,-.52,z),groom='jaw')
            continue
        t,h,d = eyespace(p)
        screen = exp(-(d/.183)**2)
        hollow = exp(-((t/.156)**2+(h/.096)**2))*screen
        brow = exp(-((t/.242)**2+((h-.107)/.068)**2))*screen
        ruff = exp(-((t/.215)**2+((h+.159)/.094)**2))*screen
        r = (brow*.081-.106*hollow+.035*ruff)
        p += vec(np.sign(x)*.509,.07,.861)*col(r)
        # Glabella and bridge. A V-fold above the stop and offset
        # corrugator folds under the inner corners of the brows.
        frontal = exp(-((z-.654)/.227)**2)*fade(.251,.5,y)
        crease = exp(-(x/.045)**2)
        wrinkles = .012*sin(56*z+cos(23*x)+6*x)*exp(-(x/.25)**2)
        p += vec(x*.45,.68,.74)*col(frontal*(.042-.076*crease+wrinkles))
        p += vec(0,1,.28)*col(fade(.8,.97,z)*fade(1.46,1.22,z)*
                               fade(.03,.24,y)*(.012*sin(z*31+x*4)+.015*sin(30*x-1)))
        # Jowls are heavier than the bridge. The short hairs on the muzzle
        # break at the centre, where the black philtrum meets the leather.
        phil = fade(1.58,1.67,z)*exp(-(x/.023)**2)
        # Dorsal pad meets the back of the nostril. Build the two
        # cheek pads around the hooked roots of the upper canines.
        pad = fade(1.13,1.58,z)*fade(1.69,1.58,z)*fade(-.083,.116,y)
        p[...,1] += .061*pad
        p[...,0] *= 1+.115*fade(.78,1.36,z)*fade(1.67,1.37,z)*fade(1.8,4.59,b)*fade(6.41,4.82,b)
        p[...,2] -= .024*phil
        p[...,1] += .027*phil
        skin = fade(7.1,5.8,b)
        direction = unit(vec(x,y+.13,fade(.44,1.74,z)*.4))
        rough = .012*wave(p*6.3)+.004*wave(p*17.45)+.002*wave(p*39)
        rough *= 1-.7*muzzle(p)
        p += direction*col((rough*(1-hollow) - .024*scars(p))*skin)
        lip = fade(.517,.976,z)*fade(2.82,5.92,b)*fade(7.5,6.34,b)
        lip = np.maximum(lip,fade(1.49,1.663,z)*fade(.035,-.372,y))
        j = fade(-.77,.45,z)*fade(.774,.464,z)*fade(4.62,7.44,b)*.72
        c = mix(L(.108,.048,.045),hide(p),skin)
        c *= col(1-.38*phil-.22*hollow)
        geo.patch('Vault • zygoma • muzzle',p,c,FUR,j,lip,wrap=True,
                  outward=vec(0,np.minimum(y+.04,-.131),z),groom='face')


    # Close both ends of the broadest lofts, including the cut at the
    # shoulder. A separate cap gives a continuous normal at the last ring.
    for region,part in geo.grooms[:2]:
        name,p,_,n,c,kind,weights,uv = part
        step = 68 if region=='jaw' else 112
        for sign,sl in ((1,slice(-step,None)),(-1,slice(None,step))):
            points = p[sl]
            pin = np.vstack((points,points.mean(0)))
            arc = np.arange(step)
            facets = vec(arc,(arc+1)%step,step)
            if sign>0:
                facets = facets[:,::-1]
            def closed(attr):
                return np.vstack((attr[sl],attr[sl].mean(0)))
            geo.add('End • '+name,pin,facets,np.vstack((n[sl],L(0,0,sign))),
                    closed(c),kind,closed(weights),closed(uv))


def ears():
    for s in (-1,1):
        u,v = grid(26,52,True)
        a = 2*pi*u
        # Inside the ear the helix bends over a dark concha, then the
        # surface rolls around the back of the pinna and into the ruff.
        rad,deep = xyz(knots(v,[(0,.008,-.094),(.24,.56,-.052),(.36,.67,.003),
                                 (.452,.72,.064),(.53,.847,.073),(.63,.995,.026),
                                 (.75,.92,-.079),(.93,.39,-.159),(1,.008,-.17)]))
        notch = exp(-((a-1.125)/.18)**2)*fade(.59,.98,rad) if s<0 else 0
        ru = rad*(1-.175*notch+.044*sin(3*a+.4*s)+.02*sin(6*a))
        x = .771+.193*ru*sin(a)
        y = .858+.227*ru*cos(a)
        z = -.167+deep-.42*(x-.75)-.25*(y-.74)
        p = vec(x*s+(.5-y)*(-s*.079),y,z)
        p += col(.008*wave(p*12))*vec(s,.41,.83)
        c = mix(L(.082,.043,.039),hide(p)*.93,fade(.14,.55,v))
        c = mix(c,L(.683,.501,.379),exp(-((v-.56)/.066)**2)*.3)
        geo.patch('Notched pinna',p,c,FUR,wrap=True,
                  outward=L(.785*s,.843,-.208),groom='ears')


def edge(z, b, low=False):
    return vec(*xyz(section(z,b,MANDIBLE if low else CRANIUM)),z)


def lips():
    halves = {False:[],True:[]}
    for s in (-1,1):
        for low in (False,True):
            t = np.linspace(0,1,65)
            tip = 1.605 if low else 1.686
            z = tip - (1-t)**1.39*(tip-.53)
            b = (2.78 if low else 5.94)+.04*sin(t*21)+0*t
            p = edge(z,b,low)
            p[:,0] *= s*fade(1.,.945,t)
            p[:,1] += (.012 if low else -.003)+.0045*sin(t*29+s)
            if low:
                p[:,1] += .019*fade(.63,.98,t)+.0045*cos(24*t+1.2*s)
                p[:,2] -= .004
            else:
                p[:,1] += .018*fade(.87,1.,t)-.015*fade(.66,.79,t)*fade(.945,.88,t)
            girth = (.015+.023*fade(.52,1.22,z)-(.003 if low else .019)*fade(1.25,1.68,z))*(1+.095*sin(t*27))
            color = mix(L(.055,.027,.024),L(.191,.126,.118),.41+.34*sin(t*13+s*3))
            j = t*0+1 if low else fade(-.77,.45,z)*fade(.774,.464,z)*fade(4.62,7.44,b)*.72
            lift = 0 if low else fade(.517,.976,z)
            girth *= 1+.106*sin(53*t+3.1*s)+.068*cos(57*t+.72*s)
            p[:,2] += (.0053*cos(t*43+s*12)+.0031*sin(t*74))*fade(.38,1.,t)
            halves[low].append((p,girth,color,j,np.broadcast_to(lift,z.shape)))
        # Commissure. Its upper and lower margins lie inside the respective
        # black lips. Let the skin tighten towards the hinge in a wide gape.
        u,v = grid(27,30)
        z = .315+.664*u
        top = edge(z,6+u*0)
        base = edge(z,3+u*0,True)
        top[...,1] += .023-.031*u**3
        base[...,1] -= .015-.019*u**3
        p = mix(top,base,v)
        p[...,0] *= s
        p[...,0] += s*(.026*sin(v*pi)-.024+.012*sin(38*u-17*v)*sin(v*pi))
        p[...,2] -= sin(pi*v)*u**2*.156
        j = mix(vec(fade(.774,.464,z)*.35,0),vec(1,0),v)[...,0]
        lip = fade(.517,.976,z)*(1-v)
        c = mix(L(.311,.134,.144), L(.124,.056,.064),fade(.47,.901,u))
        c *= col(.74+.28*wave(27*p))
        geo.patch('Buccal mucosa',p,c,GUM,j,lip,reverse=s>0)
        corner = p[:,-1,:]
        ridge = .032+.017*np.sin(10*v[:,-1])**2+.005*sin(35*v[:,-1]+s)
        tint = mix(L(.208,.091,.092),L(.053,.038,.045),.6+.17*cos(6*v[:,-1]))
        geo.tube('Mouth corner',corner,ridge,tint,LIP,j[:,-1],lip[:,-1],14,
                 axes=(0.,0.,1.),flat=.72)
        # Rucked folds at the lower end of the commissure, drawn out
        # as the jaw opens. The darker lateral rim stays in silhouette.
        inward = corner.copy()
        inward[:,0] -= s*.036
        inward[:,2] -= .024
        geo.tube('Wet rim',inward,.021+.004*cos(v[:,-1]*51),
                 L(.327,.166,.154),GUM,j[:,-1],lip[:,-1],11,axes=(0,0,1.))
        # Black pitted line beside the flews.
        q = np.linspace(.826,1.57,58)
        p = edge(q,5.63+q*0)
        p[:,0] = (p[:,0]+.0001)*s
        geo.tube('Flew crease',p,.008*fade(.826,1.2,q) + .001,L(.123,.078,.066),LIP,
                 fade(.774,.464,q)*.22,fade(.517,.976,q)*.97)
    # Join at the philtrum and at the mental pad. Avoid a sawed-off
    # end to each lip on the centre line in a frontal view.
    for low,(left,right) in halves.items():
        def join(a,b):
            return np.concatenate((a[:-1],.5*(a[-1:]+b[-1:]),b[-2::-1]),axis=0)
        data = [join(a,b) for a,b in zip(left,right)]
        p,girth,color,j,lift = data
        for array in data:
            array[61:68] = .25*array[60:67]+.5*array[61:68]+.25*array[62:69]
        geo.tube('Rolled black lip',p,girth,color,LIP,j,lift,16,flat=.87 if not low else .92)
    # Thick throat closes the view into the neck from low angles.
    u,v = grid(22,27)
    p = vec((u-.5)*.705,(.5-v)*.449-.281,.501+.18*(2*u-1)**2-.134*sin(pi*v))
    geo.patch('Throat',p,L(.023,.011,.014),FUR,v,reverse=True)


def tooth(s, x,y,z, size, low, canine=False, molar=False, seed=1):
    # Proximal cementum is dark. Streaks follow the taper along the tooth.
    w,h,d = size
    u,v = grid(36 if canine else 16, 32 if canine else 18,True)
    if not canine:
        v = 1-(1-v)**1.72
    a = u*2*pi
    if canine:
        # Rounded, worn point and elliptical cross-section. The outside
        # canine on the scarred side has lost its enamel at the tip.
        r = knots(v,[(0,.62),(.14,.964),(.26,1.),(.52,.81),(.77,.589),
                     (.90,.422),(.972,.29),(1,.015)])[...,0]
        r *= 1+.037*sin(4*a+v*1.6)+.021*cos(a*7)+.032*sin(3*a+5*v)
        zc = z + h*((.103 if not low else .13)*sin(pi*v)-.114*v*v)
        xc = x + w*((.69*v if low else .147*sin(v*pi)-.238*v**2)+.066*s*v)
        wear = (fade(.76,1.,v)*(.138+.089*sin(a)*fade(.997,.921,v)) if s==-1 and not low else 0)
    else:
        r = knots(v,[(0,.68),(.18,.93),(.44,1),(.72,.956),(.91,.814),(1,.774)])[...,0]
        r *= 1-.961*fade(.922,1.,v)**2
        r *= 1+.091*sin(4*a+.75)
        zc = z+.006*sin(v*pi)
        xc = x+.003*v+.0038*sin(1.73*seed)*v**1.5
        zc += .0031*v*sin(3*a+seed*3.1)
        wear = .039*fade(.7,.93,v)*(1+.68*sin(a*2+seed)*fade(.999,.948,v))
        if molar:
            wear += .154*fade(.48,.97,v)*(.51+.38*sin(4*a+1)*fade(1.,.945,v))
    yy = y + (1 if low else -1)*h*(v-wear+.006*sin(5*a+seed)*sin(v*pi))
    p = vec((xc+w*r*sin(a))*s,yy,zc+d*r*cos(a))
    erosion = .04*sin(a*7+seed+v)+.03*cos(a*13+2*v)+.02*sin(17*a+v*4.55)
    tint = fade(.17,.79,v+erosion-.065*cos(seed*47))
    c = mix(L(.496,.278,.113),L(.876,.701,.424),tint)
    c = mix(c,L(.89,.846,.72),fade(.65,.97,v+erosion)*.575)
    # Tea coloured dentine, calculus gathered at the gum and along
    # a chipped edge. No two incisors have identical wear.
    grain = wave(p*49+seed*.671)
    plaque = fade(.79,.29,v+.056*grain+.064*sin(11*a+seed))
    line = exp(-((cos(a+.81*s+.48*v)-.63)/.027)**2)
    c *= col(.95+.071*grain-.14*line*plaque)
    c = mix(c,L(.265,.091,.052),.64*plaque)
    if canine:
        c *= col(1-.17*fade(.85,.96,v)*float(s<0 and not low))
    else:
        c *= .729+.128*sin(seed)
    geo.patch('Canine' if canine else ('Molar' if molar else 'Incisor'),p,c,
              ENAMEL,float(low),wrap=True,outward=L(x*s,y,z)+vec(0,yy-y,0))


def jaws():
    for low in (False,True):
        sign = 1 if low else -1
        height = -.367 if low else -.224
        width = .189 if low else .221
        front = 1.465 if low else 1.541
        u,v = grid(60,16,True)
        a = u*2*pi
        b = (v-.5)*pi
        x = width*sin(b)
        z = front - .78*(1-cos(b))**2.51
        path = vec(x,0,z)
        ref = unit(np.cross(np.gradient(path,axis=0),L(0.,1.,0.)))
        bulge = .019*fade(.10,.19,np.abs(x))*fade(1.24,1.406,z)
        w = .045+.007*sin(137*x+35*z)+bulge
        p = path + ref*col(w*cos(a))
        p[...,1] = height + sign*((.041 if low else .055)*sin(a)+.0035*sin(29*x-65*z))
        c = mix(L(.143,.064,.076),L(.423,.227,.221),
                clamp(.36+.086*sin(2*a)+.189*wave(p*15)+.105*wave(p*5)))
        geo.patch('Dappled gum',p,c,GUM,float(low),wrap=True,outward=path+L(0,height,0))
        for s in [-1,1]:
            if low:
                tooth(s,.157,-.423,1.461,(.046,.198,.061),True,True)
            else:
                tooth(s,.206,-.172,1.371,(.054,.302 if s==1 else .291,.079),False,True)
            for k in range(3):
                x = (.022+.0448*k)*(.84 if low else 1)
                tooth(s,x,height-sign*.028,front-.002*k*k,
                      ((.0192 if low else .0236)*(.996+.047*k),
                       (.099 if low else .113)+.012*(k==2)+.009*sin(s*7+11*k),.031),
                      low,seed=12+s*4+k)
            # A large diastema precedes the broad grinding teeth.
            for k in range(4):
                z = (.790+.098*k-.006*k*k)+(.02 if low else 0.)
                tooth(s,width-.009,height-sign*.036,z,
                      (.043,.112+.016*cos(10*k+s),.051-.003*k),
                      low,molar=True,seed=k+3*s)
    # Rugae along the roof; the tongue is grooved, widest at its root.
    u,v = grid(47,30)
    x = .202*(2*u-1)
    z = .671+.859*v
    p = vec(x,-.204-.024*(x/.2)**2+.009*cos(64*z-21*np.abs(x)),z)
    c = mix(L(.18,.061,.055),L(.414,.196,.163),fade(.31,1.,v))
    geo.patch('Palate',p,c,GUM)
    u,v = grid(59,42,True)
    a = 2*pi*u
    round_tip = np.sqrt(clamp((1.00001-v)/.184))
    r = .214*(1-.338*v)*round_tip
    x = r*sin(a)
    z = .446+.894*v
    y = -.326-.029*v+.064*cos(a)*round_tip+.018*sin(v*9+1)+.03*fade(.38,.14,v)
    y -= .024*exp(-(x/.022)**2)*fade(-.17,.54,cos(a))*fade(1.,.844,v)
    p = vec(x+.019*sin(5*v),y,z)
    p[...,1] += (.006*wave(p*15)+.002*wave(p*49))*round_tip
    c = mix(L(.134,.039,.061),L(.467,.237,.263),fade(.09,1.,v))
    c *= col(.91+.083*wave(p*22)+.089*wave(p*63)-.33*exp(-(x/.018)**2))
    geo.patch('Tongue',p,c,TONGUE,.829+.171*v,wrap=True,outward=vec(0,-.331,z))


    # Filaments between the opposing wet lips. Their two endpoints
    # are anchored separately so they stretch with the lower jaw.
    for s,k in ((-1,0),(1,1)):
        z = 1.214+.081*s
        top = edge(L(z),L(5.96))[0]
        bottom = edge(L(z-.072),L(2.83),True)[0]
        top[0] *= s
        bottom[0] *= s
        t = np.linspace(0,1,29)
        p = mix(top,bottom,t)
        p[:,0] -= s*(.015+.043*sin(pi*t))
        p[:,2] -= .071*sin(t*pi)
        radius = .00135+.0051*(1.-sin(pi*t)**.28)+.003*exp(-((t-.247-.294*k)/.041)**2)
        geo.tube('Thread of saliva',p,radius,L(.487,.407,.347),SALIVA,t,1.-t,6,axes=(1.,0.,0.))


def nose():
    # One half of the planum, from the end of the nostril to the outer rim
    # and over into the fur. The slit opens laterally as in an ursid snout.
    rim = [
        (0,.081,.217,1.69),(.09,.168,.194,1.67),(.158,.218,.144,1.623),
        (.233,.238,.075,1.52),(.294,.235,.031,1.535),(.347,.213,-.005,1.615),
        (.431,.166,-.044,1.680),(.548,.076,-.073,1.717),(.63,.002,-.092,1.746),
        (.70,.0002,-.024,1.789),(.8,.0002,.095,1.801),(.915,.0002,.209,1.744),
        (1,.081,.217,1.69)]
    hole = [
        (0,.095,.166,1.767),(.086,.155,.14,1.734),(.15,.193,.094,1.69),
        (.235,.22,.076,1.636),(.278,.222,.067,1.594),(.335,.193,.039,1.655),
        (.395,.143,.044,1.740),(.5,.099,.034,1.771),(.6,.063,.050,1.782),
        (.7,.038,.082,1.786),(.788,.041,.134,1.786),(.91,.061,.16,1.778),
        (1,.095,.166,1.767)]
    for s in [-1,1]:
        u,v = grid(27,58,True)
        outside = knots(u,rim)
        inside = knots(u,hole)
        d = fade(.345,.83,v)
        p = mix(inside,outside,d)
        p[...,2] += (.031+.013*sin(9*u+2))*sin(pi*d)
        p[...,1] += .008*cos(u*9)*sin(pi*d)
        # Recessed cavity, rolled wet edge, and fleshy alar wing.
        pit = vec(.12+.007*sin(u*6.28),.096+.008*cos(u*6.28),1.685+.025*cos(u*6.28))
        p = mix(pit,p,fade(0,.35,v))
        p[...,2] -= .033*sin(fade(0,.35,v)*pi)
        p[...,2] -= .013*exp(-((u-.34)/.035)**2)*fade(.3,.57,v)
        p[...,2] -= .193*fade(.82,1.,v)
        p[...,2] -= .041*fade(.136,.22,p[...,0])*fade(.637,.938,v)
        p[...,1] += .064*cos(7*u)*fade(.82,.99,v)
        p[...,0] *= 1-.348*fade(.748,1.,v)
        p[...,1] -= .096*fade(.729,1.,v)*fade(.065,.19,p[...,1])
        p[...,1] += .029*fade(.803,1.,v)*fade(.043,-.063,p[...,1])
        p[...,2] -= .035*fade(.13,.21,p[...,1])*fade(.55,.886,v)
        p[...,1] -= .015*fade(.06,-.07,p[...,1])
        # A pair of rounded cartilages, joined across the bridge, with
        # a considerably narrower sulcus above than below the nares.
        center = fade(.042,.006,p[...,0])*fade(.049,.17,p[...,1])
        p[...,0] -= .0046*center
        p[...,2] += .017*center
        p[...,0] *= s
        nose_top = fade(.024,.199,p[...,1])
        p[...,1] += .003*fade(.32,.649,v)*nose_top
        p[...,2] += .017*fade(.31,.67,v)*nose_top
        p[...,1] -= .021*fade(1.667,1.806,p[...,2])*nose_top
        p[...,2] -= .025*fade(.03,-.084,p[...,1])*fade(.3,.66,v)
        p[...,1] += .032*exp(-((u-.237)/.055)**2)
        wr = wave(p*113+1.6)
        p += vec(.0014*s,.00125,.00246)*col(wr*fade(.24,.51,v))
        c = mix(L(.019,.009,.012),L(.133,.118,.111),fade(.245,.537,v))
        c *= col(.94+.263*wr+.171*wave(p*32))
        geo.patch('Nose • alar fold',p,c,NOSE,lip=fade(.06,-.10,p[...,1])*.135,
                  wrap=True,outward=L(.125*s,.091,1.66))
    t = np.linspace(0,1,29)
    p = vec(.002*sin(6*t),-.063-.291*t,1.715-.046*t)
    geo.tube('Philtrum',p,.013-.006*t,L(.077,.059,.046),LIP,lip=.13+.87*t,
             sides=12,axes=(1.,0.,0.))


def eyes():
    for s in (-1,1):
        centre = L(.382*s,.319,.687)
        normal = L(.509*s,0,.861)
        tangent = L(.861*s,0,-.509)
        vertical = L(0,1,0)

        def at(x,y,z):
            return centre+col(x)*tangent+col(y+x*.18)*vertical+col(z)*normal

        u,v = grid(25,60,True)
        a = 2*pi*u
        # The lower tear duct is more angular than the upper lid.
        width,depth = xyz(knots(v,[(0,.991,-.015),(.106,1.,.017),(.204,1.12,.021),
                             (.306,1.18,.006),(.40,1.38,.006),(.516,1.57,-.004),
                             (.63,1.89,.003),(.772,2.4,.001),(.88,2.79,-.014),(1,3.8,-.143)]))
        x = cos(a)*.071*width
        y = sin(a)*(.029+.001*sin(a))*(1-.178*cos(2*a))*width
        z = depth-.022*cos(a)**2+.007*fade(.5,.81,v)*sin(a)
        z += .002*sin(a*7)*sin(20*v)
        y += .012*fade(.5,.93,v)*sin(2*a)
        p = at(x,y,z)
        c = mix(L(.052,.031,.028),hide(p),fade(.181,.81,v))
        c *= col(.91+.14*wave(p*55))
        geo.patch('Eyelids • shadow',p,c,LIP,wrap=True,reverse=s>0)
        # Eye with separate pigment, limbal ring and dark pupil. The outer
        # border follows the tear film so no white shows in the corners.
        for kind,rx,ry,dz,res in [(EYE,.094,.069,0.,17), (IRIS,.035,.036,.0012,13),
                                    (PUPIL,.021,.022,.002,8)]:
            u,v = grid(res,40,True)
            a = 2*pi*u
            r = .001+.999*v
            x = rx*cos(a)*r
            y = ry*sin(a)*r
            if kind!=EYE:
                x -= .021
            # One continuous curvature for the cornea. Trace the coloured
            # ring over the same sphere, including the inward eye rotation.
            z = .032+dz-.069*((x/.094)**2+(y/.069)**2)
            p = at(x,y,z)
            c = L(.09,.044,.024)
            if kind==IRIS:
                c = mix(L(.488,.304,.121),L(.114,.064,.03),fade(.64,.99,r))
                c *= col(.8+.134*sin(29*a)+.08*cos(46*a-4*v))
            elif kind==PUPIL:
                c = L(.012,.009,.01)
            geo.patch('Eye',p,c,kind,wrap=True,reverse=s>0,uv=vec(x,y))
        # Thick glistening edge of the lower eyelid
        a = np.linspace(pi,2*pi,32)
        geo.tube('Tearline',at(.074*cos(a),.036*sin(a),.017-.022*cos(a)**2),
                 .004+.001*sin(a),L(.193,.109,.084),LIP,sides=6,axes=normal)


def whiskers():
    r = np.random.default_rng(6251)
    for s in (-1,1):
        for i in range(34):
            z = r.uniform(1.335,1.639)
            b = r.uniform(4.0,5.21)
            root = edge(np.array([z]),np.array([b]))[0]
            root[0] *= s
            root[0] -= s*.011
            u = np.linspace(0.,1.,7)
            length = r.uniform(.088,.301)
            base = vec(s*.87,r.uniform(-.48,.46),r.uniform(-.76,.39))
            p = root+length*col(u)*(base+col(u)*L(-s*.23,-.369,-.26))
            lip = fade(.517,.976,z)*fade(2.82,5.92,b)
            lip = max(lip,fade(1.49,1.663,z)*fade(.035,-.372,root[1]))
            color = L(.671,.528,.394) if r.random()<.54 else L(.161,.12,.093)
            geo.tube('Vibrissa',p,.0024*(1.025-u),color,SILK,lip=lip,sides=4)



def fans():
    # The mobile coat. Each fan has two sections and a sharp end.
    # No alpha sorting, one depth-tested surface together with the head.
    for ident,(region,surface) in enumerate(geo.grooms):
        count = {'face':24800, 'jaw':3100, 'ears':965}[region]
        strands,paint,radius,n,across,j = groom(region,surface,count,1,478+ident*877)
        root,knuckle,tip = strands[:,0],strands[:,1]*.6+strands[:,2]*.4,strands[:,3]
        r = np.random.default_rng(35851+ident)
        length = norm(tip-root)
        # Split the outline between thick down and thinner guard hairs.
        width = col(np.minimum(.018,.0039+.062*length)*r.uniform(.37,1.41,count))
        angle = col(r.normal(size=count)*.58)
        wing = unit(across*cos(angle)+n*sin(angle))
        pivot = root-.21*width*n
        edge = wing*width
        p = np.stack((pivot-edge,pivot+edge,knuckle-edge*.594,
                      knuckle+edge*.594,tip),axis=1)
        f = np.arange(count)[:,None,None]*5+np.array([(0,2,1),(1,2,3),(2,4,3)])
        shade = paint[:,None,:]*L(.61,.74,.928,1.042,1.134)[None,:,None]
        axis = unit(tip-root)
        # Use the normal of the undercoat for the reflected light, with a
        # small combed anisotropy per lock. Tangents must never cancel out.
        normals = unit(n[:,None]+wing[:,None]*L(-.25,.25,-.29,.29,.12)[None,:,None]
                       +axis[:,None]*L(0,.01,.095,.086,.173)[None,:,None])
        uv = np.broadcast_to(np.array([(0.,0.),(1.,0.),(.094,.413),(.896,.413),(.5,1.)]),(count,5,2))
        geo.add('Locks '+region,p,f,normals,shade,HAIR,np.repeat(j,5,axis=0),uv)


def write_mesh(parts, file):
    buffers = []
    indices = []
    index = 0
    for name,p,f,n,c,kind,weights,uv in parts:
        if np.any(norm(n)<.99):
            raise ValueError('null normal on '+name)
        buffers.append(np.column_stack((p,n,c,np.full(len(p),kind),uv,weights)))
        indices.append(f[:,::-1]+index)  # clockwise in Godot
        index += len(p)
    vertex = np.vstack(buffers).astype('<f')
    face = np.vstack(indices).astype('<i')
    assert np.isfinite(vertex).all()
    # Raw buffers are temporary. Convert once with bake.gd, not when
    # looking into the cave. A single immutable ArrayMesh for all cards.
    with open(opts.out/file,'wb') as stream:
        np.asarray([len(vertex),len(face)],dtype='<i').tofile(stream)
        vertex.tofile(stream)
        face.tofile(stream)
    log(file, len(vertex),'vertices,',len(face),'triangles')


def export():
    fans()
    write_mesh(geo.parts,'spelaeus.raw')


def build_body():
    face()
    ears()
    nose()
    eyes()
    lips()
    jaws()
    whiskers()



def groom_sites(region, surface, count, random, children_density):
    _,p,f,n,c,_,j,uv = surface
    x,y,z = xyz(p)
    u,v = xyz(uv)
    t,h,d = eyespace(p)
    coat = np.ones_like(x)
    part = np.minimum(u,1-u)*16
    if region=='face':
        # No growth through the eyelid, nose, palate or inside a scar.
        eye = fade(.79,1.35, (t/.113)**2+(h/.062)**2+(d/.147)**2)
        lip = fade(6.067,5.56,part)
        lip *= 1.-fade(1.47,1.66,z)*fade(4.81,5.78,part)
        coat *= 1-(1-lip)*fade(.34,.75,z)
        coat *= eye * (1.-.926*scars(p))
        coat *= 1-fade(1.526,1.683,z)*fade(-.108,.065,y)
        coat *= .424+.782*fade(-.57,.82,z)
        coat *= .85+.15*fade(-2.24,-1.47,z)
        coat *= 1-fade(6.09,7.09,part)*fade(-.15,.42,z)
        if children_density:
            coat *= 1.+1.78*fade(-1.41,-2.16,z)
        coat *= 1-.83*exp(-(((np.abs(x)-.739)/.24)**2+((y-.854)/.247)**2+((z+.148)/.35)**2))
    elif region=='jaw':
        coat *= fade(2.9,3.8,part)*fade(.104,.65,z)
    elif region=='paw':
        coat *= .21+.79*fade(.611,-.163,y)
    else:
        coat *= fade(.21,.49,v)*(1.+.681*exp(-((v-.493)/.079)**2))
    tris = p[f]
    area = norm(np.cross(tris[:,1]-tris[:,0],tris[:,2]-tris[:,0]))
    weight = area*coat[f].mean(axis=1)
    ids = random.choice(len(f),count,p=weight/weight.sum())
    abc = random.random((count,2))
    abc = np.where(col(abc.sum(-1)>1),1-abc,abc)
    abc = np.column_stack((abc,1-abc.sum(axis=1)))
    def point(b):
        return (b[f[ids]]*abc[...,None]).sum(axis=1)
    return point(p),unit(point(n)),point(c),point(j),point(uv)


def groom(region, surface, groups, children, seed):
    # A curl has one guide, loose down at its root and a few guard hairs
    # reaching past its tip. The GPU fan and Cycles curves grow from the
    # same rest surface. Bend and spread vary over the cheek and cape.
    r = np.random.default_rng(seed)
    q,n,c,j,uv = groom_sites(region,surface,groups,r,children>1)
    x,y,z = xyz(q)
    nx,ny,nz = xyz(n)
    side = np.sign(x)
    eye_t,eye_h,eye_d = eyespace(q)
    patch = .59*wave(q*4.76)+.22*wave(q*13.4)
    if region=='face':
        # Short velvety hair around the muzzle; two opposing currents part
        # along the nose, roll around the orbit and fan down the cheek.
        back = fade(1.08,-.14,z)
        pad = fade(.85,1.52,z)*fade(.16,-.134,y)
        brow = exp(-((eye_t/.273)**2+(eye_h/.235)**2+(eye_d/.283)**2))
        front = fade(.16,.86,z)
        coast = fade(.087,.566,y)
        flow = vec(x*(1.12*front+.32)+side*(.35*pad+.33*brow),
                   -.75+1.23*front*coast-.34*pad+.21*coast+.19*sin(z*8+2*x),
                   -.862+.42*pad+.32*back)
        flow += vec(side*.29,np.tanh(eye_h*15)*.64,-.151)*col(brow)
        hair = (.046+.133*back+.089*fade(.603,.121,z)+.023*fade(.21,-.429,y))
        hair *= (1-.36*pad)*(1-.59*brow)
        hair *= 1-.34*fade(1.4,1.69,z)
        hair *= 1-.31*fade(.613,1.25,y)
        hair *= 1-.795*exp(-(((np.abs(x)-.76)/.247)**2+((y-.799)/.259)**2+((z+.08)/.47)**2))
        height = .309+.183*back+.123*brow
        guard = .088+.047*back
        # Loose tufts on either bank of an old cut, short in the groove.
        cut = scars(q)
        hair *= 1-.739*cut
        flow[...,0] += .56*(scars(q+L(.016,0,0))-scars(q-L(.016,0,0)))
        c = mix(c,L(.636,.516,.422),.42*cut)
    elif region=='paw':
        flow = vec(x*.61,.71+.29*ny,-.37+.27*nz)
        hair = .072+.161*fade(-.28,.615,y)
        height = .314+.20*fade(-.1,.78,y)
        guard = .123
    elif region=='jaw':
        flow = vec(.77*x,-.769,-.75+.32*fade(.99,1.44,z))
        hair = .082+.131*fade(1.5,.57,z)
        height = .42+0*x
        guard = .086
    else:
        flow = vec(.27*side-.25*nz,.57+.31*ny,-.69)
        hair = .019+.065*fade(.47,.76,uv[:,1])
        height = .64+0*x
        guard = .118
    swirl = vec(wave(q*5.31),wave(q*6.28+9),wave(q*7.9+2))
    flow += .194*swirl + r.normal(size=q.shape)*.094
    tang = unit(flow-col((flow*n).sum(-1))*n)
    across = unit(np.cross(n,tang))
    hair *= np.clip(.944+.169*patch+r.normal(size=groups)*.215,.43,1.83)
    long = r.random(groups)<guard
    hair *= np.where(long,1.53,1.)
    height = np.clip(height+.085*patch+.091*r.normal(size=groups),.201,.998)
    curl = np.clip(.123*r.normal(size=groups)+.039*wave(q*11),-.369,.369)
    c *= col(np.clip(.984+.161*r.normal(size=groups)+.103*patch,.53,1.52))
    c = mix(c,L(.697,.637,.583),long.astype(float)*r.uniform(.023,.321,groups))
    # Offset follicles in the tangent plane of the guide. Mix the tips
    # back together, but retain individual twist and length.
    def dup(x):
        return np.repeat(x,children,axis=0)
    count = groups*children
    n,tang,across,j = map(dup,(n,tang,across,j))
    tuft = col(dup(hair))
    rel = np.clip(r.normal(.955,.123,(count,1)),.546,1.331)
    if children>1:
        rel[::children]=1.098
    amount = np.minimum(.017,tuft*.093)
    offset = amount*(across*r.normal(size=(count,1))+tang*r.normal(size=(count,1)))
    radius = np.clip(np.sqrt(tuft)*.0046,.00089,.00233)
    root = dup(q)+offset-n*radius*3
    texel = r.normal(size=(count,1))
    w = r.normal(size=(count,1))*.098
    spin = col(dup(curl))+.056*texel
    rise = col(dup(height))+w*.77
    bend = unit(tang+rise*n+spin*across)*tuft*rel
    lift = tuft*rise*.243
    wiggle = across*tuft*spin*.36
    shapes = [
        root,
        root+.308*bend + lift*n-wiggle,
        root+.69*bend+.79*lift*n+wiggle-.29*offset,
        root+bend-.43*offset-n*tuft*.104+across*w*tuft*.56,
    ]
    curve = np.stack(shapes,axis=1)
    pigment = dup(c)*np.clip(.992+.139*texel,.43,1.63)
    return curve,pigment,np.maximum(.00064,radius*(1+.203*texel)),n,across,j


def coat():
    from render import material
    m = material(HAIR,ROUGH[HAIR],True)
    ns = {'face':54600,'jaw':6160,'ears':2775,'paw':3250}
    total = 0
    for i,(region,surface) in enumerate(geo.grooms):
        groups = int(ns[region]*opts.coat)
        for k in range(0,groups,7500):
            strands,paint,radius,_,_,j = groom(region,surface,min(7500,groups-k),10,441+i*1024+k)
            points = blender(pose(strands,j[:,None,:],opts.jaw,opts.snarl))
            count = len(strands)
            data = bpy.data.hair_curves.new('Groom • '+region)
            data.add_curves([4]*count)
            data.attributes['position'].data.foreach_set('vector',points.ravel())
            rad = data.attributes.new('radius','FLOAT','POINT')
            rad.data.foreach_set('value',(radius*L(1,.93,.533,.029)).astype('f').ravel())
            color = data.attributes.new('pigment','FLOAT_COLOR','POINT')
            c = lin(paint[:,None,:]*L(.62,.908,1.07,1.167)[None,:,None]).reshape(-1,3)
            color.data.foreach_set('color',np.column_stack((c,np.ones(len(c)))).astype('f').ravel())
            data.materials.append(m)
            obj = bpy.data.objects.new('Pelt • '+region,data)
            bpy.context.collection.objects.link(obj)
            total += count
    log('Coat',total,'fibres')


def scene():
    from render import material, add_mesh, rig, frame
    for name,p,f,n,c,kind,weights,uv in geo.parts:
        if kind==HAIR:
            continue
        if kind not in geo.mats:
            geo.mats[kind] = material(kind, ROUGH[kind])
        target = pose(p, weights, opts.jaw, opts.snarl)
        obj = add_mesh(name,blender(target),f,lin(c),geo.mats[kind])
        if opts.save and np.any(weights):
            obj.shape_key_add(name='Display')
            for k,ang,lift in [('Rest',0.,0.),('Snarl',0.,1.),('Roar',1.,1.)]:
                shape = obj.shape_key_add(name=k)
                shape.data.foreach_set('co',blender(pose(p,weights,ang,lift)).ravel())
    if opts.coat:
        coat()
    camera = rig(sc,opts)
    for view in opts.views.split(','):
        if not view:
            continue
        log('lighting',view)
        frame(camera,view)
        if opts.save:
            bpy.ops.wm.save_as_mainfile(filepath=str(opts.out/'spelaeus.blend'),compress=True)
            opts.save=False
        sc.render.filepath = str(opts.out/(view+'.png'))
        bpy.ops.render.render(write_still=True)
        log('done',view)


def main():
    sys.path.insert(0,str(Path(__file__).parent))
    build_body()
    log('Body', sum(len(part[2]) for part in geo.parts), 'triangles')
    if opts.pack:
        export()
    if opts.views and opts.views!='skip':
        scene()


if __name__ == '__main__':
    main()
