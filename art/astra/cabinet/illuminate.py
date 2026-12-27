"""Light atlas for lodge.glb. Run with the venv in requirements.txt.
The ray queries are only a production tool. On the phone: one bilinear
sample, no real-time lights, shadow maps or per-frame CPU light updates.

Use 'draft' to check joinery, no flag for the final bake. 'grade' just
recomposes cached channels with new lamp colours / relative intensities.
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
CHANNELS = 13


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
    # A distant moon through the actual mullions, slight penumbra from
    # its angular size. Lower and cooler than the lights inside the house.
    sky = np.array([-.083,-1.,.569],F)
    sky /= np.linalg.norm(sky)
    c = n@sky
    on = (c>0) & (np.abs(p[:,0]+p[:,2]*sky[0]/sky[2]) < 2.6)
    o = p[on]
    count = 9 if draft else 52
    for v in samples(count)*.0063:
        d = np.empty_like(o)
        d[:] = sky + v
        result[on,6] += (scene.run(o,d,query="OCCLUDED")==-1)*c[on]/count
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


def grade(directory, furniture):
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
    c = color(.038+.962*ao**2,(.076,.084,.085))
    c += color(ao*bounce,(.534,.184,.062))
    c += color(ao/(2.+dist2(0,-4.32,1.24)),(.086,.355,.463))
    c += color(ao/(1.+dist2(2.83,2.83,1.52)),(.076,.224,.364))
    c += color(shade*lamp, lamps[lamps[:,2]>3][0,3:6]*(.211,.245,.31))
    c += color(shade*fire, lamps[lamps[:,2]<1][0,3:6]*.52)
    conical = lamps[lamps[:,8]>0]
    c += color(shade*niche, (.53,.295,.088))
    c += color(shade*picture, conical[conical[:,2]>2.1][0,3:6]*.53)
    c += color(shade*garden, lamps[(lamps[:,8]==0) & (lamps[:,2]>1) & (lamps[:,2]<3)][0,3:6]*.55)
    c += (.333+.551*shade)[:,None]*data[:,9:12]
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
        c += color(gain * np.square(np.maximum(0.,1.-dist2(x,y,z)/(reach*reach))) * ao,
                   (1.,.51,.22))
    # Diffuse light scattered through the sloping glass. The reflected
    # sky breaks up over the floor and fades into the foot of the case.
    x,y,z = p.T
    pool = np.exp(-((x-.367+.116*(y-2.67))/.579)**2-((y-2.63)/1.12)**2)
    pool *= .54+.46*np.sin((x+.132*y)*6.13)**2
    pool *= np.exp(-z*z*6.28)
    c += color(ao*pool,(.041,.318,.466))
    c += color(ao/(1.+dist2(1.41,2.11,.45)),(.026,.058,.099))
    c += color(shade*window,(.118,.498,.791))
    c += color(shade*bay,(.111,.427,.612))
    c += color(shade*roof,(.156,.620,.892))
    # Compand irradiance into 8 bits per channel. This is data, not sRGB.
    light = np.sqrt(np.clip(c,0.,100.))
    pixels = np.zeros((SIZE*SIZE,3),np.uint8)
    pixels[a["texel"]] = np.uint8(np.clip(255.*light/(1.+light)+.5,0,255))
    name = "inlay.png" if furniture else "light.png"
    Image.fromarray(pixels.reshape(SIZE,SIZE,3)).save(ASSETS / name)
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
            grade(root, props)
