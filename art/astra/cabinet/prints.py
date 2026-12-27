"""Print register for the loom and the bookbinder.

The rug is procedural. Other coordinates refer to the approved flat
artwork on the design sheets. Leave a gutter for the smallest mips.
"""
from pathlib import Path
import io
import json
import struct

SIZE = (2048,1024)
# design, origin of its sheet region in the atlas, source box on sheet
SWATCHES = {
    "braid": (None, (0,0), (0,0,990,990)),
    "mine": ("tapestry", (1012,18), (44,48,744,916)),
    "plates": ("desk", (1770,108), (162,823,408,979))
}
MACHINE = Path(__file__).resolve().parents[3] / "godot/assets/lapidary/machine.glb"
DECALS = {"lap": (1776,322,240,240), "plate": (1776,596,240,128)}


def uv(name,x,y):
    _,(u,v),(x0,y0,_,_) = SWATCHES[name]
    return (u+x-x0)/SIZE[0],(v+y-y0)/SIZE[1]


def decal(name,s,t):
    x,y,w,h = DECALS[name]
    return (x+1+s*(w-2))/SIZE[0],(y+1+(1-t)*(h-2))/SIZE[1]


def braid():
    """Concentric plaits of undyed wool. Count whole stitches on each
    loop, including the two strands that meet along the raised spine."""
    import numpy as np
    from scipy.ndimage import gaussian_filter
    from PIL import Image
    rng = np.random.default_rng(815)
    y,x = np.indices((990,990),np.float32)-494.5
    def grain(size):
        a = rng.standard_normal(x.shape,dtype=np.float32)
        g = gaussian_filter(a,size)
        return g/g.std()

    r = np.hypot(x,y) + .58*grain(15) + .174*grain(3)
    turns = np.arctan2(y,x)/(2*np.pi)
    row = r/14.22
    i = np.floor(row).astype(int)
    v = row-i-.5
    fleck = grain(.36)
    # Offset neighbouring loops. Stitches lean in towards the spine
    # and dive under one another on its far side.
    u = turns*np.round(7.43*(i+.5)) + rng.uniform(size=80)[i] + .012*fleck
    phase = u - np.abs(v)*1.23 + np.sign(v)*.091
    stitch = np.sin(2*np.pi*phase)
    height = np.maximum(0.,1.-4.*v*v)**.49
    height *= .824+.176*stitch
    height -= .175*np.exp(-np.square(v/.063))
    fibre = np.sin((phase*.67+u*.33)*6*np.pi + .38*fleck)
    value = .34+.648*height+.058*stitch+.039*fibre
    value += .059*fleck+.031*grain(2)+.029*grain(15)+rng.normal(0,.026,80)[i]
    # Keep a pair of height derivatives in GB. The lamp picks up the
    # shoulders of every stitch, including in the low light at the rim.
    dy,dx = np.gradient(gaussian_filter(height,.78))
    cloth = np.dstack((.652*value,.5-1.6*dx,.5-1.6*dy))
    return Image.fromarray(np.uint8(np.clip(255*cloth,0,255)))


def compile_atlas():
    from PIL import Image
    here = Path(__file__).resolve().parent
    cloth = Image.new("RGB",SIZE,"#4c2920")
    for sheet,p,region in SWATCHES.values():
        if not sheet:
            cloth.paste(braid(),p)
            continue
        with Image.open(here/"things"/(sheet+".jpg")) as design:
            cloth.paste(design.crop(region),p)
    # Read the original embedded colour maps. Keep the annular wear on
    # the wheel and the maker's name without extra textures at run time.
    b = MACHINE.read_bytes()
    n = struct.unpack_from("<I",b,12)[0]
    data = json.loads(b[20:20+n])
    for image in data["images"]:
        name = image["name"]
        if name in DECALS:
            view = data["bufferViews"][image["bufferView"]]
            i = 28+n+view["byteOffset"]
            x,y,w,h = DECALS[name]
            with Image.open(io.BytesIO(b[i:i+view["byteLength"]])) as tex:
                cloth.paste(tex.resize((w,h),Image.Resampling.LANCZOS),(x,y))
    cloth.save(here.parents[2]/"godot/assets/cabinet3d/prints.png")


if __name__ == "__main__":
    compile_atlas()
