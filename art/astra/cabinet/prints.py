"""Print register for the loom and the bookbinder.

Only flat artwork goes into this atlas. Its coordinates in pixels refer
to the approved design sheets. No perspective render of an object is
used for a texture. Keep a wide gutter for the two smallest useful mips.
"""
from pathlib import Path
import io
import json
import struct

SIZE = (2048,1024)
# design, origin of its sheet region in the atlas, source box on sheet
SWATCHES = {
    "fossil": ("carpet", (0,0), (0,0,964,1012)),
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


def compile_atlas():
    from PIL import Image
    here = Path(__file__).resolve().parent
    cloth = Image.new("RGB",SIZE,"#4c2920")
    for sheet,p,region in SWATCHES.values():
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
