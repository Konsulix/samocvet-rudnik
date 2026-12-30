"""Lay out unmodified Godot captures in the requested seed order."""
import argparse
from pathlib import Path
from PIL import Image

root = Path(__file__).parent / "_work"
arg = argparse.ArgumentParser()
arg.add_argument("prefix")
arg.add_argument("seeds")
arg.add_argument("--columns", type=int, default=4)
arg.add_argument("--angles", default="0")
arg.add_argument("--out", type=Path)
opts = arg.parse_args()
seeds = opts.seeds.split(",")
angles = opts.angles.split(",")
files = [root / f"{opts.prefix}_{s}_{a}.png" for s in seeds for a in angles]
images = [Image.open(p) for p in files]
w, h = images[0].size
cols = opts.columns
rows = (len(images)+cols-1)//cols
sheet = Image.new("RGB", (w*cols, h*rows))
for i, frame in enumerate(images):
    assert frame.size == (w, h)
    sheet.paste(frame, (i%cols*w, i//cols*h))
sheet.save(opts.out or root / (opts.prefix+"_sheet.png"))
