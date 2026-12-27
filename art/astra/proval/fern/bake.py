"""Bake scalar fields for the split and a CPU survey from the owner's scans.

Run from the worktree root with Python 3, numpy and Pillow. No image is
read back by the game. The top renders and all source OBJs stay untouched.
The crop polygons exclude the museum labels and unrelated matrix only.
"""
from collections import Counter, defaultdict
import struct
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).parent
ASSETS = HERE.parents[3] / "godot/assets"
OUT = ASSETS / "astra/fern"
FOREST = ASSETS / "specimen/fern3d"
TOP = Path.home() / "Desktop/fossil_plants/top"
OUT.mkdir(exist_ok=True)
TMP = HERE / "tmp"
TMP.mkdir(exist_ok=True)

PROOF = []


def sat(x):
    return np.clip(x, 0, 1)


def u8(x):
    return np.rint(sat(x) * 255).astype(np.uint8)


def blur(x, r):
    # Constant memory box passes, including at the limb of a scan.
    return np.asarray(Image.fromarray(u8(x)).filter(ImageFilter.GaussianBlur(r)), np.float32)/255


def emit(name, density, relief, grain, scale=1, trim=True):
    # A border of barren silt prevents repetition at a broken edge.
    field = np.stack((sat(density), sat(0.5+relief), sat(0.5+grain)), -1)
    if trim:
        y, x = np.where(density > 0.26)
        field = field[y.min():y.max()+1, x.min():x.max()+1]
    h, w = field.shape[:2]
    k = min(scale, 1008/max(h, w))
    w, h = round(w*k), round(h*k)
    the_map = Image.fromarray(u8(field)).resize((w, h), Image.Resampling.LANCZOS)
    tex = Image.new("RGB", (w+16, h+16), (0, 128, 128))
    tex.paste(the_map, (8, 8))
    tex.save(OUT / (name+".png"), optimize=True)
    sample = tex.getchannel(0)
    survey = sample.resize((48, 48), Image.Resampling.BOX)
    sample.thumbnail((357, 270))
    PROOF.append(sample)
    print(name, tex.size, round(np.asarray(survey).mean()/255, 3), flush=True)
    if trim:
        return np.array([x.min()-.5, y.min()-.5]), (w, h), (np.ptp(x)+1, np.ptp(y)+1)


def fossil(name, shape, reference=750):
    raw = np.asarray(Image.open(TOP/(name+"_col.png")), np.float32)/255
    hgt = np.asarray(Image.open(TOP/(name+"_hgt.png")), np.float32)[..., 0]/255
    r, g, b, a = raw.transpose(2, 0, 1)
    val = r*.31 + g*.58 + b*.11
    # Museum inventory, support tags, ink and adjoining fossils are outside.
    if shape:
        area = Image.new("L", (a.shape[1], a.shape[0]))
        k = a.shape[1]/reference
        ImageDraw.Draw(area).polygon([(round(x*k), round(y*k)) for x, y in shape], fill=255)
        a = a * blur(np.asarray(area, np.float32)/255, 3)
    mid = blur(val, 19)
    fine = val - blur(val, 3.2)
    height = blur(hgt, 1.5) - blur(hgt, 13)
    # Differences are measured in the original, unlit scan channels.
    if name == "fern":
        density = sat((.55-val)*5.8 + (mid-val)*1.5) * sat((.18-b+r)*10)
        # Keep the lighter impression that passes through the surviving
        # dark pinnules. Slightly broader than a surviving carbon flake.
        cloud = blur(density, 53)
        density = np.maximum(density, sat((val-.56)*2.6)*sat((cloud-.14)*5)*.49)
    elif name == "eremopteris":
        # The graphite and the bed are only a few shades apart.
        density = sat((blur(val, 41)-val+.008)*11.8 + (.52-val)*2.65)
        density = sat((blur(density, 1.8)-.21)*1.68 + fine*(-1.75))
    elif name == "ginkgo":
        density = sat((.53-val)*4.2 + (mid-val)*1.23)
    elif name == "redwood":
        density = sat((.426-val)*6.7 + (mid-val)*2.7)
    elif name == "lepido":
        density = sat((.51-val)*5.5+(b-r)*3.1)
    elif name == "calamites":
        density = sat(.88 - (val-mid)*2.7 - (val-.56)*1.2)
    if shape:
        # Lose the transition over a band of real grain, not a crop line.
        edge = blur(np.asarray(area, np.float32)/255, 23)
        a *= sat(1.7*edge-.5+1.9*fine)
    density *= a
    # The outer mould and broken ribs remain even where the film has worn away.
    relief = (height*10.0 - 1.2*fine - (val-mid)*.38)*a
    tone = (2.12*fine+1.4*(val-mid)+(val-.45)*.34)*a
    if name=="ginkgo":
        # Pick up the penumbra of missing laminae in the stone around
        # the two dark fans. Leave the holes in the carbon itself.
        residual = sat((blur(density, 33)-.16)*2.4)*sat((.645-val)*5.2)
        # A subdued, locally closed silhouette gives the surviving
        # carbon islands a common mould. No outline is drawn by hand.
        mask = Image.fromarray(u8(density)).resize((256,194),Image.Resampling.BOX)
        closed = mask.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.MinFilter(13))
        mould = np.asarray(closed.resize((a.shape[1],a.shape[0]),Image.Resampling.BILINEAR),np.float32)/255
        ghost = sat(.28*residual+.42*mould+.045*blur(density,13))
        density = np.maximum(density,ghost*a)
        relief += (mould-blur(mould,11))*.28*a
    if name in ("calamites", "lepido"):
        # The joints and leaf scars register best in relative albedo on
        # these two moulds. Carry both their light and their shadow side.
        texture = (val-blur(val, 8))*3.6 + (val-mid)*1.35
        tone = texture*a
        relief = (.53*relief - texture*.44)*a
    emit(name, density, relief, tone)


def projection(name, root, az=0.0):
    """Orthographic z buffer of a real frond, +Y along the x axis of the map."""
    verts, uvs, faces = [], [], []
    for line in (root/(name+".obj")).read_text().splitlines():
        if line.startswith("v "):
            verts.append([float(c) for c in line.split()[1:]])
        if line.startswith("vt "):
            uvs.append([float(c) for c in line.split()[1:]])
        if line.startswith("f "):
            faces.append([[int(c)-1 for c in i.split("/")[:2]] for i in line.split()[1:]])
    tex = np.asarray(Image.open(root/(name+"_d.png")).convert("L"), np.float32)/255
    p = np.array(verts)
    x, y, z = p.T
    normal = z*np.cos(az) + x*np.sin(az)
    q = np.stack((y, x*np.cos(az) - z*np.sin(az)), -1)
    q = (q-q.min(axis=0)) * (1450 / np.ptp(q,axis=0).max()) + 6
    w, h = np.ceil(q.max(axis=0)).astype(int)+7
    uv = np.array(uvs)
    uv[:, 1] = 1 - uv[:, 1]
    uv *= np.array(tex.shape[::-1])-1
    depth = np.full((h, w), -9., dtype=np.float32)
    value = np.zeros_like(depth)
    for face in np.asarray(faces):
        iv, it = face.T
        a, b, c = q[iv]
        m, n = b-a, c-a
        det = m[0]*n[1]-n[0]*m[1]
        if abs(det) < 1e-8:
            continue
        x1, y1 = np.ceil(q[iv].min(axis=0)).astype(int)
        x2, y2 = q[iv].max(axis=0).astype(int)
        if x1>x2 or y1>y2:
            continue
        v, u = np.ogrid[y1:y2+1, x1:x2+1]
        t = ((u-a[0])*n[1]-(v-a[1])*n[0])/det
        s = ((v-a[1])*m[0]-(u-a[0])*m[1])/det
        weights = np.stack((1-t-s, t, s), -1)
        zval = weights @ normal[iv]
        yy, xx = np.where((weights.min(axis=-1)>=0) & (zval > depth[y1:y2+1, x1:x2+1]))
        st = weights[yy, xx] @ uv[it]
        depth[yy+y1, xx+x1] = zval[yy, xx]
        value[yy+y1, xx+x1] = tex[st[:, 1].astype(int), st[:, 0].astype(int)]
    mask = (depth > -1).astype(np.float32)
    depth = np.where(mask>0, depth+.5, 0)
    height = mask*(depth - blur(depth, 9)/np.maximum(.05,blur(mask, 9)))
    diffuse = mask*(value - blur(value, 13)/np.maximum(.05,blur(mask, 13)))
    if name.startswith("frond"):
        low, inner, span = emit(name, mask, height*7.1 + diffuse*1.04, diffuse*3.62 + mask*(value-.4)*.46)
        st = ((q-low)/span*inner + 8)/(np.array(inner)+16)
        solid(name, np.column_stack((st, normal)), np.array(faces)[:,:,0])
    else:
        # Smooth the low-poly decimation of a woolly shoot but retain
        # its rolled centre, texel variation and scan silhouette.
        dome = mask*(depth-blur(depth, 64)/np.maximum(.05,blur(mask, 64)))
        wool = blur(.5+height*4, 3)-.5
        stain = blur(.5+diffuse, 2)-.5
        grain = blur(.5+wool+stain*.45, 7)-.5
        emit(name, mask*sat(.91+dome*3.6+stain), dome*1.8+grain*.87+stain*.29,
             stain*1.52+grain*1.04+mask*(value-.4)*.12)


def solid(name, points, faces):
    # Seal the short unmatched half-edge loops left by the scan optimiser.
    edges = Counter((int(a),int(b)) for face in faces for a,b in zip(face, np.roll(face,-1)))
    missing = Counter({(b,a): n for (a,b),n in edges.items()}) - edges
    patch = defaultdict(list)
    for a,b in missing.elements():
        patch[a].append(b)
    fixed = faces.tolist()
    for start in list(patch):
        while patch[start]:
            loop = [start]
            while True:
                k = patch[loop[-1]].pop()
                if k == start:
                    break
                loop.append(k)
            for i in range(2,len(loop)):
                fixed.append([start,loop[i-1],loop[i]])
    oriented = Counter((a,b) for a,b,c in fixed for a,b in [(a,b),(b,c),(c,a)])
    assert all(n == oriented[b,a] for (a,b),n in oriented.items())
    with (TMP/(name+".bin")).open("wb") as stream:
        stream.write(struct.pack("<I", len(points)))
        stream.write(np.asarray(points, "<f4").tobytes())
        stream.write(np.asarray(fixed, "<i4").tobytes())


def fans():
    """Maidenhair layout. Use the actual forking stipes and the two
    neighbouring fan impressions. No synthetic veins or blade outlines."""
    trace = Image.open(OUT/"eremopteris.png")
    leaf = Image.open(OUT/"ginkgo.png")
    bed = np.zeros((1220,1360,3), np.uint8)
    bed[:,:,1:] = 128
    # Retain short branching sections either side of the main rachis.
    sample = np.asarray(trace)[:, :825].copy()
    y, x = np.indices(sample.shape[:2])
    w = sat((272-abs(y-578))/96) * sat((815-x)/180)
    sample[...,0] = (sample[...,0]*w).astype(np.uint8)
    bed[26:26+len(sample),40:865] = sample
    # Mounts on visible breaks in that specific frond, in scan pixels.
    branches = [(200,443, -10, 290), (374,438, 22, 303), (548,450, 64, 259),
                (716,523, 52, 310), (789,597, 92, 267), (613,685, 134, 327),
                (467,758, 159, 251), (285,737, 171, 370), (112,661, 198, 185)]
    parts = [leaf.crop((0,0,468,562)), leaf.crop((125,529,646,895))]
    for i,(px,py,angle,length) in enumerate(branches):
        length = round(length*.86)
        piece = parts[i%2].transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        if i%3==0:
            piece = piece.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        piece = piece.resize((round(length*(1.06 if i%2 else .79)),length),Image.Resampling.LANCZOS)
        piece = piece.rotate(-angle,Image.Resampling.BICUBIC,expand=True,fillcolor=(0,128,128))
        a = np.radians(angle)
        left = round(px+.39*length*np.sin(a)-piece.width/2)
        top = round(py-.39*length*np.cos(a)-piece.height/2)
        x0,y0 = max(0,left),max(0,top)
        region = bed[y0:top+piece.height,x0:left+piece.width]
        data = np.asarray(piece)[y0-top:y0-top+region.shape[0],x0-left:x0-left+region.shape[1]]
        np.copyto(region,data,where=(data[:,:,:1]>region[:,:,:1]))
    m,h,d = (bed.astype(np.float32)/255).transpose(2,0,1)
    emit("maidenhair",m,h-.5,d-.5)


def proof():
    page = Image.new("L", (360*3, 275*((len(PROOF)+2)//3)), 31)
    for i, sample in enumerate(PROOF):
        page.paste(sample, (i%3*360, i//3*275))
    page.save(TMP/"footprints.png")


if __name__ == "__main__":
    fossil("fern", [(36,194),(79,99),(228,53),(372,89),(525,151),(611,168),(615,237),
                    (716,217),(731,327),(360,400),(83,401),(26,307)])
    fossil("eremopteris", [(15,305),(44,189),(125,148),(194,44),(287,65),(345,143),
                          (380,210),(459,261),(506,324),(393,374),(382,442),
                          (188,480),(122,528),(59,502),(12,360)], 599)
    fossil("ginkgo", [(313,224),(414,172),(549,166),(579,277),(553,333),(558,414),
                      (489,470),(439,501),(366,442),(395,366),(315,323)])
    fossil("redwood", [(224,194),(282,162),(475,161),(544,153),(539,186),(477,208),
                        (447,239),(327,246),(218,231)])
    fossil("calamites", [(28,39),(661,1),(710,108),(660,267),(60,247)])
    fossil("lepido", [(145,117),(288,64),(493,23),(572,4),(667,33),(725,110),
                      (712,159),(459,202),(268,196),(120,166)])
    for tag in ("frond_a", "frond_b", "curl_a", "curl_b", "bracken_a", "bracken_b", "bracken_c"):
        projection(tag, FOREST if tag.startswith("frond") else ASSETS/"astra/life/shoots",
                   {"bracken_a": 0.58, "bracken_c": -0.3, "curl_b": 0.55}.get(tag, 0.0))
    fans()
    proof()
