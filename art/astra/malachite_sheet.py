"""Lay out unmodified 390 x 844 captures from malachite_card.gd.

    python malachite_sheet.py --keys
    python malachite_sheet.py <capture directory> <census.json> [output directory]

Only the bands between the atlas rows are added. Each cell retains the HUD,
full game card, callouts when selected, weight, condition, price and buttons.
"""
from pathlib import Path
import argparse
import json
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
FONT = HERE.parents[1] / "godot/assets/fonts/NunitoSans.ttf"
W, H, BAND = 390, 844, 54
CUP = "27:100:0.19:0.29"
FINAL = ["1563:100:0.14:0.13", "74:100:-0.20:0.155", "128:100:0.16:0.16",
         "400:100:-0.19:0.21", "48:100:0.23:0.25", CUP]
PAIRS = [
    ("malachite_chalice", "Danila's cup", "tag" + CUP, "tag143"),
    ("malachite_after_azurite", "Azurite cast", "tag74", "tag300"),
    ("atypical", "Atypical habit", "tag60", "tag103"),
    ("malachite_gaze", "Mistress's gaze", "tag7", "tag128"),
    ("malachite_seam", "Casket seam", "tag69", "tag161"),
    ("malachite_counterflow", "Counterflow", "tag79", "tag400"),
    ("malachite_birch", "Birch silk", "tag14", "tag20"),
    ("malachite_peacock", "Peacock green", "tag44", "tag16"),
    ("tufts", "Tufts", "tag59", "tag94"),
    ("limonite", "Limonite stains", "tag29", "tag24"),
    ("azurite", "Azurite", "tag21", "tag92"),
    ("chrysocolla", "Chrysocolla", "tag19", "tag320"),
]
MIXED = [("Four genes", "tag48"), ("Four genes", "tag84"),
         ("Five genes", "tag467"), ("Five genes", "tag230")]
HABITS = [("Kidney crust", "10"), ("Stalagmites", "120")]
CONDITIONS = [("Pristine", "5:100"), ("Fine", "5:77"),
              ("Chipped", "5:57"), ("Damaged", "5:25")]
GARDENS = [("Life on rock", "life4"), ("Life on rock", "life43")]
ATLAS = [(name, k) for _, name, a, b in PAIRS for k in (a, b)]
ATLAS += MIXED + HABITS + CONDITIONS + GARDENS


def seed(key):
    return int(key.split(":")[0].removeprefix("tag").removeprefix("life"))


def validate(data):
    genes = {int(row["seed"]): row["genes"] for row in data}
    all_names = {k for g in genes.values() for k in g}
    assert len(genes) == 2000 and len(FINAL) == 6 and len(ATLAS) == 36
    assert {gene for gene, *_ in PAIRS} == all_names
    assert {k for v in FINAL for k in genes[seed(v)]} == all_names
    for gene, name, a, b in PAIRS:
        assert seed(a) != seed(b)
        for key in (a, b):
            assert genes[seed(key)][gene] == name, (key, name)
    for count, key in MIXED:
        assert len(genes[seed(key)]) == (5 if count.startswith("Five") else 4)
    assert len({seed(k) for _, k in CONDITIONS}) == 1


def font(size, weight):
    f = ImageFont.truetype(str(FONT), size)
    f.set_variation_by_axes([weight, 100, 12, 500])
    return f


def render(folder, out):
    heading, number = font(22, 800), font(19, 650)
    final = Image.new("RGB", (W * 6, H))
    atlas = Image.new("RGB", (W * 6, (H + BAND) * 6), "#102323")
    draw = ImageDraw.Draw(atlas)

    def shot(key):
        with Image.open(folder / (key.replace(":", "_") + ".png")) as card:
            assert card.size == (W, H), (key, card.size)
            return card.convert("RGB")

    for i, key in enumerate(FINAL):
        final.paste(shot(key), (W * i, 0))
    for j, (name, key) in enumerate(ATLAS):
        col, row = j % 6, j // 6
        x, y = col * W, row * (H + BAND)
        tone = "#123432" if col // 2 == 1 else "#112725"
        draw.rectangle((x, y, x + W - 1, y + BAND - 1), fill=tone)
        draw.text((x + 20, y + 27), name, font=heading, fill="#f1e7cd", anchor="lm")
        draw.text((x + W - 20, y + 27), "Seed " + str(seed(key)), font=number,
                  fill="#8cdbc2", anchor="rm")
        atlas.paste(shot(key), (x, y + BAND))
    out.mkdir(exist_ok=True, parents=True)
    for name, sheet in [("final", final), ("genes", atlas)]:
        path = out / (name + "_malachite.png")
        sheet.save(path, compress_level=8)
        print(path.name, sheet.size)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--keys", action="store_true")
    p.add_argument("folder", type=Path, nargs="?")
    p.add_argument("census", type=Path, nargs="?")
    p.add_argument("out", type=Path, nargs="?", default=HERE)
    args = p.parse_args()
    if args.keys:
        print(",".join(FINAL + [key for _, key in ATLAS]))
    else:
        validate(json.loads(args.census.read_text(encoding="utf-8")))
        render(args.folder, args.out)
