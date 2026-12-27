"""Photograph the six live Reveal cards and three macro views, or reassemble them."""
import argparse
from pathlib import Path
import subprocess

from PIL import Image, ImageChops, ImageDraw, ImageFont
from sheet import ASTRA, DEFAULT, HERE, PROJECT

# Two (pose, frame) pairs per column and the studio yaw for its first seed.
GENES = (
    ("Oracle", ("215:8:9", 18), ("250:-7:9", 6), 16),
    ("Aftershock", ("449:7:9", 21), ("471:-7:10", 5), 0),
    ("Glassfall", ("957:-6:10", 2), ("739:-7:10", 6), 6),
)
YAWS = "0,-8,3,-12,9,16,-3,6"
CARD = (390, 844)
SIDE = 2 * CARD[0]
GUTTER = 15
LEGEND = 66


def capture(godot, cards, portraits):
    cards.mkdir(parents=True, exist_ok=True)
    portraits.mkdir(parents=True, exist_ok=True)
    start = [godot, "--path", PROJECT, "--single-window", "--position", "0,0",
             "--audio-driver", "Dummy"]
    poses = [pose for _, first, second, _ in GENES for pose, _ in (first, second)]
    subprocess.run(start + ["--resolution", "390x844", "--fixed-fps", "30",
                            "-s", HERE / "cards.gd", "--", "save=obsidian_gallery",
                            "quiet", "area=0", "reveal=4", "astra=obsidian",
                            f"dest={cards}", "frames=22", "list=" + ",".join(poses)],
                   check=True)
    # The order of the sweep also determines the phases of the moving glass.
    seeds = [p.split(":")[0] for p in poses[::2]]
    subprocess.run(start + ["--resolution", "96x96", "--fixed-fps", "10",
                            "-s", ASTRA / "studio.gd", "--", "obsidian",
                            ",".join(seeds), portraits / "@_%.png", str(SIDE),
                            YAWS, "10", "1.58", "portrait"], check=True)


def assemble(cards, portraits, path):
    width = GUTTER + len(GENES) * (SIDE + GUTTER)
    bar = GUTTER + CARD[1]
    result = Image.new("RGB", (width, bar + LEGEND + SIDE + GUTTER), "#08090b")
    draw = ImageDraw.Draw(result)
    title = ImageFont.truetype("georgiab.ttf", 28)
    detail = ImageFont.truetype("arial.ttf", 21)
    panels = []

    def place(source, xy, size):
        with Image.open(source) as image:
            if image.size != size:
                raise ValueError(f"{source} has size {image.size}, expected {size}")
            result.paste(image.convert("RGB"), xy)
            panels.append((source, xy))

    for col, (name, first, second, yaw) in enumerate(GENES):
        x = GUTTER + col * (SIDE + GUTTER)
        for i, (pose, frame) in enumerate((first, second)):
            filename = f"{pose.replace(':', '_')}_{frame:02d}.png"
            place(cards / filename, (x + i * CARD[0], GUTTER), CARD)
        a, b = [pose.split(":")[0] for pose, _ in (first, second)]
        draw.rectangle((x, bar, x + SIDE - 1, bar + LEGEND - 1), "#151516")
        mid = bar + LEGEND // 2
        draw.text((x + 22, mid), name, "#f7e9ca", title, anchor="lm")
        draw.text((x + SIDE // 2, mid), f"Seeds   {a}   ·   {b}", "#d4c2a8", detail, anchor="mm")
        draw.text((x + SIDE - 22, mid), f"Detail   {a}", "#d4c2a8", detail, anchor="rm")
        place(portraits / f"{a}_{yaw}.png", (x, bar + LEGEND), (SIDE, SIDE))
    path.parent.mkdir(parents=True, exist_ok=True)
    result.save(path)
    with Image.open(path) as output:
        for source, (x, y) in panels:
            with Image.open(source) as original:
                panel = output.crop((x, y, x + original.width, y + original.height))
                if ImageChops.difference(panel, original.convert("RGB")).getbbox():
                    raise ValueError(f"Pixels changed in {source}")
    print(path, result.size, len(panels), "panels verified")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", action="store_true")
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--source", type=Path, default=HERE / "work/wonders")
    parser.add_argument("--out", type=Path, default=ASTRA / "wonders_obsidian.png")
    args = parser.parse_args()
    folder = args.source.resolve()
    screens, macros = folder / "cards", folder / "macro"
    if args.capture:
        capture(args.godot, screens, macros)
    assemble(screens, macros, args.out)
