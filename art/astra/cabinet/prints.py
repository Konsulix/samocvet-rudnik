"""Print register for the loom and the bookbinder.

Only flat artwork goes into this atlas. Its coordinates in pixels refer
to the approved design sheets. No perspective render of an object is
used for a texture. Keep a wide gutter for the two smallest useful mips.
"""
from pathlib import Path

SIZE = (2048,1024)
# design, origin of its sheet region in the atlas, source box on sheet
SWATCHES = {
    "fossil": ("carpet", (0,0), (0,0,964,1012)),
    "mine": ("tapestry", (1012,18), (44,48,744,916)),
    "plates": ("desk", (1770,108), (162,823,408,979))
}


def uv(name,x,y):
    _,(u,v),(x0,y0,_,_) = SWATCHES[name]
    return (u+x-x0)/SIZE[0],(v+y-y0)/SIZE[1]


def compile_atlas():
    from PIL import Image
    here = Path(__file__).resolve().parent
    cloth = Image.new("RGB",SIZE,"#4c2920")
    for sheet,p,region in SWATCHES.values():
        with Image.open(here/"things"/(sheet+".jpg")) as design:
            cloth.paste(design.crop(region),p)
    cloth.save(here.parents[2]/"godot/assets/cabinet3d/prints.png")


if __name__ == "__main__":
    compile_atlas()
