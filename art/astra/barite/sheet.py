"""Join unedited game screenshots in the specified order.

py art/astra/barite/sheet.py 1 4 9 2 7 3 --final
Without --final this builds small labelled proofs in work/.
"""
from pathlib import Path
import argparse
from PIL import Image, ImageDraw

base = Path(__file__).parent
tmp = base / "work"


def join():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("seeds", nargs="+")
    p.add_argument("--final", action="store_true")
    p.add_argument("--prefix", default="")
    p.add_argument("--cols", default=4, type=int)
    p.add_argument("--size", type=int)
    p.add_argument("--out", default="proof")
    p.add_argument("--cards", action="store_true")
    p.add_argument("--rock", action="store_true")
    a = p.parse_args()
    count = len(a.seeds)
    cols = min(count, a.cols)
    if a.final:
        assert count == 6 and len(set(a.seeds)) == count
        cols = 6
        a.prefix = "card_"
    for i, key in enumerate(a.seeds):
        with Image.open(tmp / f"{a.prefix}{key}.png") as file:
            im = file.convert("RGB")
        if a.final:
            assert im.size == (390, 844)
        else:
            if a.cards:
                im = im.crop((20, 167, 370, 517))
            if a.rock:
                start = 0.55
                im = im.crop((0, round(start*im.height), im.width, round((start+0.44)*im.height)))
            if a.size:
                im.thumbnail((a.size, a.size), Image.Resampling.LANCZOS)
            ImageDraw.Draw(im).text((5, 6), key, fill="white", stroke_width=2, stroke_fill="black")
        w, h = im.size
        if not i:
            grid = Image.new("RGB", (w*cols, h*((count+cols-1)//cols)), (9, 10, 23))
        grid.paste(im, (w*(i % cols), h*(i//cols)))
    dest = base.parent / "final_barite.png" if a.final else tmp / (a.out+".png")
    grid.save(dest)
    print(dest, grid.size)


if __name__ == "__main__":
    join()
