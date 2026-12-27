"""Light atlas for lodge.glb. Run with the venv in requirements.txt.
The ray queries are only a production tool. On the phone: one bilinear
sample, no real-time lights, shadow maps or per-frame CPU light updates.

Use 'draft' to check joinery, no flag for the final bake. 'grade' just
recomposes cached channels with new lamp colours / relative intensities.
The default writes one pair of maps per night. For example, 'grade moon'
rebuilds only the two moonlit maps without re-tracing any rays.
"""
import sys
import time
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image
from embreex import rtcore_scene, mesh_construction

ASSETS = Path(__file__).resolve().parents[3] / "godot/assets/cabinet3d"
SIZE = 2048
F = np.float32
TAU = np.pi*2
CHANNELS = 14


def texels(a):
    charts = a["charts"]
    x, y, w, h, swap = a["layout"].T
    # In shelf order for coherent ray packets. The guard against an
    # island's edge is in world units, independent of atlas resolution.
    order = np.argsort(y*SIZE+x)
    counts = (w*h)[order]
    idx = np.repeat(order, counts)
    offset = np.arange(len(idx))-np.repeat(np.cumsum(counts)-counts, counts)
    i, j = offset%w[idx], offset//w[idx]
    texel = (y[idx]+j)*SIZE+x[idx]+i
    def coord(i, n):
        k = n[idx]
        return np.where(k>1, i/np.maximum(k-1, 1), .5).astype(F)
    s, t = coord(i, w), coord(j, h)
    u, v = np.where(swap[idx], t, s), np.where(swap[idx], s, t)
    def inset(st, axis):
        margin = np.minimum(.35,.0028/charts[idx,axis])
        return st*(1-2*margin)+margin
    p = charts[idx,:3]+charts[idx,3:6]*inset(u,12)[:,None]+charts[idx,6:9]*inset(v,13)[:,None]
    n = np.ascontiguousarray(charts[idx,9:12])
    sn = n
    if "normals" in a:
        coeff = a["normals"]
        sn = coeff[idx,0]+coeff[idx,1]*u[:,None]+coeff[idx,2]*v[:,None]
        sn /= np.sqrt(np.maximum(dot(sn,sn),1.e-6))[:,None]
        # Smooth seams without lighting the back of a silhouette.
        wrong = dot(sn,n)<.515
        sn[wrong] = n[wrong]
    return texel, p+.0018*n, n, sn


def dot(a,b):
    return np.einsum("ij,ij->i", a,b)


def samples(n):
    k = np.arange(n, dtype=F)+.5
    azimuth = k*2.39996323
    height = 1.-2.*k/n
    r = np.sqrt(np.maximum(0, 1.-height**2))
    return np.stack((r*np.cos(azimuth), r*np.sin(azimuth), height), 1)


def weather_rays(scene, p, n, draft):
    # A distant moon through the actual mullions, with penumbra from
    # its angular size. Match the disc in cabinet_night.gdshader.
    sky = np.array([-.061,-1.,.506],F)
    sky /= np.linalg.norm(sky)
    c = n@sky
    on = (c>0) & (np.abs(p[:,0]+p[:,2]*sky[0]/sky[2]) < 2.6)
    o = p[on]
    moon = np.zeros(len(p),F)
    count = 9 if draft else 52
    for v in samples(count)*.0063:
        d = np.empty_like(o)
        d[:] = sky + v
        moon[on] += (scene.run(o,d,query="OCCLUDED")==-1)*c[on]/count

    # In a blizzard the hot part of the flame rises above the grate.
    # Trace a tighter light here. The lamp down in the embers still
    # supplies the diffuse pool and the coloured bounce on the walls.
    delta = np.array([3.59,.022,.757],F)-p
    l2 = dot(delta,delta)
    f = dot(n,delta)/np.sqrt(l2+.0001)
    on = (f>0) & (p[:,2]<2.62) & (l2<61.)
    o = p[on]
    d = delta[on]
    count = 7 if draft else 32
    high = np.zeros(len(p),F)
    limit = np.full(len(o),.999,F)
    for v in samples(count)*.078:
        high[on] += (scene.run(o,d+v,dists=limit,query="OCCLUDED")==-1)/count
    high *= np.maximum(0.,f)**.39 / (1.+l2*.072)
    high *= np.clip((2.62-p[:,2])*.63,0.,1.)
    return moon, high


def trace(scene, lamps, p, n, lighting_normal, seed, draft):
    result = np.zeros((len(p),CHANNELS),F)
    rng = np.random.default_rng(seed)
    # Cosine-weighted ambient occlusion, shorter and longer reach.
    # Rotate the low discrepancy pattern at every sample to avoid stripes.
    count = 10 if draft else 72
    spin = rng.random(len(p),dtype=F)*TAU
    cs, sn = np.cos(spin),np.sin(spin)
    weight = np.zeros(len(p),F)
    for x,y,z in samples(count):
        d = np.column_stack((x*cs-y*sn, x*sn+y*cs, np.full(len(p),z,F)))
        cos = dot(n,d)
        d[cos<0] *= -1
        limit = np.full(len(p),1.6,F)
        dist = scene.run(p,d,query="DISTANCE",dists=limit)
        weight += np.abs(cos)
        result[:,0] += np.abs(cos)*dist/(.27+dist)*1.169

    result[:,0] /= np.maximum(.001,weight)
    n = lighting_normal
    # Analytic falloff, area samples on each emitter. Sources clustered
    # in the same fixture share a channel so grading doesn't require rays.
    pmin, pmax = p.min(axis=0), p.max(axis=0)
    for light in lamps:
        source, r, soft, cone, reach = light[:3], *light[6:]
        if reach:
            # Furniture lamps have their own reach and colour. Most atlas
            # tiles lie completely outside each of these small pools.
            channel = 9
            if np.any((source < pmin-reach) | (source > pmax+reach)):
                continue
        elif source[2] > 3:
            channel, reach = 1, 10.
        elif source[2] < 1:
            channel, reach = 2, 8.
        elif cone:
            channel, reach = (3,1.55) if source[2] < 2.1 else (4,3.55)
        else:
            channel, reach = 5, 5.
        d = source-p
        l2 = dot(d,d)
        cos = dot(d,n)
        on = (l2 < reach*reach) & (cos > -r*.28)
        inv = 1/np.sqrt(np.maximum(1e-6,l2[on]))
        intensity = np.clip((cos[on]+.28*r)*inv,0,1)*np.square(1-l2[on]/(reach*reach))
        intensity /= l2[on]+soft*soft
        if cone:
            intensity *= np.clip(d[on,2]*inv*1.35+.10,0.,1.)**1.6
        if not len(intensity):
            continue
        count = (3 if draft else 17) if channel in (3,4,9) else (5 if draft else 28)
        vis = np.zeros(len(intensity), F)
        o = p[on]
        delta = d[on]
        for offset in samples(count)*r:
            vis += scene.run(o,delta+offset,dists=np.full(len(o),.997,F),query="OCCLUDED") == -1
        if channel == 9:
            result[on,9:12] += (intensity*vis/count)[:,None]*light[3:6]
        else:
            result[on,channel] += intensity*vis/count
    result[:,6], result[:,13] = weather_rays(scene,p,n,draft)
    # Window, bay, overhead glass. The diffuse sky can still reach
    # surfaces under the eaves that never see the moon directly.
    for channel, pos, radius in [(7,(3.36,3.36,1.92),1.43),(8,(0,-5.43,2.44),1.91),
                                 (12,(0,-3.49,4.35),1.57)]:
        d = np.array(pos,F)-p
        l2 = dot(d,d)
        on = (l2<30) & (dot(d,n)>-.4)
        o, delta, normal = p[on],d[on],n[on]
        count = 5 if draft else 48
        shade = np.zeros(len(o),F)
        for v in samples(count)*radius:
            vec = delta+v
            vis = scene.run(o,vec,dists=np.full(len(o),.999,F),query="OCCLUDED")==-1
            shade += np.maximum(0,dot(normal,vec))/np.sqrt(dot(vec,vec)+.01)*vis
        result[on,channel] = shade/count*np.maximum(0,1-l2[on]/30)/(1+.18*l2[on])
    return result


def bake(directory, draft, furniture):
    t0 = time.perf_counter()
    a = np.load(directory / ("detail.npz" if furniture else "surfaces.npz"))
    scene = rtcore_scene.EmbreeScene()
    mesh = mesh_construction.TriangleMesh(scene,a["triangles"])
    scene.run(np.zeros((1,3),F), np.ones((1,3),F))  # commit the shared scene
    ix,p,n,sn = texels(a)
    lamps = a["lights"]
    print(len(p), "samples", "draft" if draft else "full", flush=True)
    data = np.zeros((len(p),CHANNELS),np.float16)
    stride = 49152
    def batch(i):
        s = slice(i,i+stride)
        data[s] = trace(scene, lamps, p[s], n[s], sn[s], i+5173, draft)

    # Limit parallel work: other production tasks share this machine.
    with ThreadPoolExecutor(4) as pool:
        for i,_ in enumerate(pool.map(batch,range(0,len(p),stride))):
            if i%10 == 0:
                print(round(100*i*stride/len(p)), "%", round(time.perf_counter()-t0,1), "s", flush=True)
    path = "local.npz" if furniture else "channels.npz"
    np.savez(directory / path, data=data, texel=ix.astype(np.int32), p=p.astype(np.float16),
             lamps=lamps)
    print("Baked in %.1f s" % (time.perf_counter()-t0), flush=True)


NIGHTS = ("rain","moon","storm")


def grade(directory, furniture, weather):
    a = np.load(directory / ("local.npz" if furniture else "channels.npz"))
    p, lamps = a["p"].astype(F),a["lamps"]
    data = a["data"].astype(F)
    ao, lamp, fire, niche, picture, garden, moon, window, bay = data[:,:9].T
    roof = data[:,12]
    lamps = lamps[lamps[:,9] == 0]
    def color(mask, values):
        return mask[:,None] * np.asarray(values,F)
    # A little sky light also returns from the walls. The oil lantern
    # under the ridge now barely reaches the perimeter of the room.
    dist2 = lambda x,y,z: (p[:,0]-x)**2+(p[:,1]-y)**2+(p[:,2]-z)**2
    bounce = 1/(.64+dist2(3.26,0,.62))
    shade = .11+.89*np.clip(ao,0,1)**2.12
    if weather == "moon":
        ambient, high = (.062,.088,.131), (.111,.152,.225)
        hearth, mantel, oil = (.367,.147,.057), .42, .694
    elif weather == "storm":
        ambient, high = (.054,.059,.073), (.103,.147,.223)
        hearth, mantel, oil = (.697,.19,.04), 1.23, .79
    else:
        ambient, high = (.076,.084,.085), (.211,.245,.31)
        hearth, mantel, oil = (.534,.184,.062), .52, 1.
    c = color(.038+.962*ao**2,ambient)
    c += color(ao*bounce,hearth)
    if weather == "rain":
        c += color(ao/(2.+dist2(0,-4.32,1.24)),(.086,.355,.463))
        c += color(ao/(1.+dist2(2.83,2.83,1.52)),(.076,.224,.364))
    c += color(shade*lamp, lamps[lamps[:,2]>3][0,3:6]*high)
    c += color(shade*fire, lamps[lamps[:,2]<1][0,3:6]*mantel)
    conical = lamps[lamps[:,8]>0]
    c += color(shade*niche*oil, (.53,.295,.088))
    c += color(shade*picture*oil, conical[conical[:,2]>2.1][0,3:6]*.53)
    c += color(shade*garden*oil, lamps[(lamps[:,8]==0) & (lamps[:,2]>1) & (lamps[:,2]<3)][0,3:6]*.55)
    c += (.333+.551*shade)[:,None]*data[:,9:12]*oil
    # Bounce from the wide reflecting surfaces: desk, workbench, velvet
    # and the back of the display cases. Keep contact with the floor.
    for x,y,z,reach,gain in [(2.28,2.05,.95,1.43,.15),(-1.88,3.05,1.19,1.69,.251),
                             (0,3.43,1.79,1.63,.132),(-2.51,-2.61,1.32,1.38,.175),
                             (-.42,3.31,.493,1.24,.343),(-2.68,2.39,.92,.89,.152),
                             (-2.43,3.44,1.695,.86,.093),(-3.17,2.52,1.59,1.04,.157),
                             (-2.86,2.86,1.70,1.28,.091),
                             (2.80,2.04,1.17,.81,.41),(-1.84,3.34,1.28,.79,.369),
                             (3.15,-1.92,.94,1.31,.105),(3.36,.1,1.63,1.11,.071),
                             (-1.14,-4.29,.715,1.20,.31),(.95,-4.47,.74,1.46,.086),
                             (0.,3.55,2.52,1.14,.135),(-2.39,-2.74,2.18,1.147,.119)]:
        c += color(gain * oil * np.square(np.maximum(0.,1.-dist2(x,y,z)/(reach*reach))) * ao,
                   (1.,.51,.22))
    # Diffuse light scattered through the sloping glass. The reflected
    # sky breaks up over the floor and fades into the foot of the case.
    x,y,z = p.T
    spill = None
    if weather == "rain":
        pool = np.exp(-((x-.367+.116*(y-2.67))/.579)**2-((y-2.63)/1.12)**2)
        pool *= .54+.46*np.sin((x+.132*y)*6.13)**2
        pool *= np.exp(-z*z*6.28)
        c += color(ao*pool,(.041,.318,.466))
        c += color(ao/(1.+dist2(1.41,2.11,.45)),(.026,.058,.099))
        c += color(shade*window,(.118,.498,.791))
        c += color(shade*bay,(.111,.427,.612))
        c += color(shade*roof,(.156,.620,.892))
    elif weather == "moon":
        c += color(ao/(2.+dist2(0,-4.32,1.24)),(.32,.68,1.68))
        c += color(ao/(1.+dist2(2.83,2.83,1.52)),(.246,.463,1.17))
        c += color(ao/(1.94+dist2(.37,2.32,.259)),(.153,.472,1.31))
        c += color(shade*window,(.381,.742,1.83))
        c += color(shade*bay,(.43,.88,1.99))
        c += color(shade*roof,(.52,1.26,2.97))
        # The older, more oblique roof panes transmit less light. The
        # brightest shaft runs between the telescope and the chair.
        beam = np.exp(-((x-.22+.067*y)/1.17)**2)
        moon = moon*(.186+.814*beam)
        c += color(shade*moon,(.562,1.036,2.94))
        # A single distant source, including the actual bars and roof.
        # Keep its mask separate for the silver sheen on cloth and wood.
        spill = np.sqrt(moon*(.28+.72*shade))*(.54+.46*beam)
    else:
        # The air outside is black. Very little returns from the panes.
        # A high fire reaches the lower half of the room and casts the
        # shadows of the furniture through the orange pool on the boards.
        c += color(shade*(window+bay+roof),(.046,.064,.109))
        low = ao*np.exp(-((x-2.85)/4.3)**2-(y/3.82)**2-((z-.24)/1.14)**2)
        high_fire = data[:,13]*(.38+.62*shade)
        c += color(low,(.102,.044,.017))
        c += color(high_fire,(.811,.251,.052))
        spill = .092*low+1.195*high_fire
    # Compand irradiance into 8 bits per channel. This is data, not sRGB.
    light = np.sqrt(np.clip(c,0.,100.))
    pixels = np.zeros((SIZE*SIZE,3),np.uint8)
    pixels[a["texel"]] = np.uint8(np.clip(255.*light/(1.+light)+.5,0,255))
    name = "inlay" if furniture else "light"
    image = Image.fromarray(pixels.reshape(SIZE,SIZE,3))
    if spill is not None:
        # Inverse coverage. Even at full strength alpha is never zero,
        # so the importer's bleed fix cannot replace valid RGB samples.
        alpha = np.full(SIZE*SIZE,255,np.uint8)
        alpha[a["texel"]] = np.uint8(255.5-224*np.clip(spill,0.,1.))
        image.putalpha(Image.fromarray(alpha.reshape(SIZE,SIZE)))
        name += "_"+weather
    name += ".png"
    image.save(ASSETS / name)
    print(name, "saved.")


if __name__ == "__main__":
    root = Path(sys.argv[1])
    for props in [False, True]:
        if props and ("house" in sys.argv or not (root/"detail.npz").exists()):
            continue
        if not props and "furniture" in sys.argv:
            continue
        if "grade" not in sys.argv:
            bake(root, "draft" in sys.argv, props)
        if "trace" not in sys.argv:
            for night in [w for w in NIGHTS if w in sys.argv] or NIGHTS:
                grade(root, props, night)
