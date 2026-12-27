"""Reproduce the two review sheets on Windows from raw card captures.

Use cards.gd in an isolated save at 390x844, --fixed-fps 30. The
finalA/finalB arguments are printed by --jobs. The separate macro is
studio.gd -- sphalerite 75 <work>/macro.png 794 1 11 1 portrait.
The first iteration is taken from the six original cards in this tree.
"""
import csv
import os
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

art = Path(__file__).resolve().parents[2]
work = Path(__file__).resolve().parent / "_work" / "iter2"
fonts = Path(os.environ["WINDIR"]) / "Fonts"
old = ["42", "31_9", "979_-16", "239_7", "75_1", "845_4"]
ordinary = ["122", "270_-8", "18_8", "81", "294_9", "9_-6"]
layouts = ["Tetrahedron", "Comb twin", "Ore pocket", "Intergrowth", "Comb twin", "Tetrahedron"]
pairs = [
    ("Ruby blende", "sph_ruby", "50_7", "139"),
    ("Black jack", "sph_black", "255", "103_-9"),
    ("Cleiophane", "sph_green", "11", "127_6"),
    ("Zoned", "zoned", "543", "582"),
    ("Hopper", "hopper", "130", "249"),
    ("Galena", "sph_galena", "109", "38"),
    ("Rainbow film", "irid", "37", "2_-6"),
    ("Phantom", "phantom", "6_0_100", "84"),
    ("Iris veil", "iris_veil", "78", "88"),
    ("Atypical habit", "atypical", "3", "49_7"),
    ("Druzy", "druzy", "76", "17"),
    ("Floater", "floater", "79", "390"),
    ("Living druse", "sprout", "171", "253"),
    ("Rising sand", "sph_hourglass", "845_4", "1232"),
    ("Fault harp", "sph_harp", "75_1", "331"),
]
mixed = ["71", "192", "357", "379"]
condition = ["6_0_100", "6_0_80", "6_0_60", "6_0_30"]
garden = ["238_0_land", "314_0_land"]
batch_a = old + ordinary + [s for _, _, a, b in pairs[:6] for s in (a, b)]
batch_b = [s for _, _, a, b in pairs[6:] for s in (a, b) if s not in old]
batch_b += mixed + condition[1:] + garden
if "--jobs" in sys.argv:
    for tag, jobs in (("finalA", batch_a), ("finalB", batch_b)):
        print(f"reveal={jobs[0]} astra=sphalerite tag={tag} cards=" + ",".join(jobs))
    sys.exit()

with (work / "seeds.csv").open(encoding="utf-8") as f:
    census = {row["seed"]: row["genes"].split() for row in csv.DictReader(f)}


def seed(key):
    return key.split("_")[0]


assert len(census) == 2000 and all(not census[seed(k)] for k in ordinary)
assert {k for genes in census.values() for k in genes} == {row[1] for row in pairs}
for _, gene, a, b in pairs:
    assert seed(a) != seed(b) and all(gene in census[seed(s)] for s in (a, b))
assert all(len(census[k]) >= 3 for k in mixed)
assert len(set(map(seed, condition))) == 1

paper, ink, gold, rule = "#101014", "#f3e5ce", "#dcab6e", "#62432e"
width, header, line = 2514, 145, 948
title = ImageFont.truetype(str(fonts / "georgiab.ttf"), 52)
large = ImageFont.truetype(str(fonts / "georgia.ttf"), 33)
label = ImageFont.truetype(str(fonts / "segoeuib.ttf"), 23)
number = ImageFont.truetype(str(fonts / "segoeui.ttf"), 22)


def left(col):
    return 36 + (col // 2) * 824 + (col % 2) * 404


def top(row):
    return header + row * line + 76


class Proof:
    def __init__(self, rows, heading, detail):
        self.img = Image.new("RGB", (width, top(rows - 1) + 880), paper)
        self.draw = ImageDraw.Draw(self.img)
        self.draw.text((36, 67), heading, font=title, fill=ink, anchor="lm")
        self.draw.text((width - 36, 69), detail, font=label, fill=gold, anchor="rm")
        self.draw.line((36, 128, width - 36, 128), fill=rule, width=2)
        self.checks = []

    def name(self, col, row, heading, text="", count=2):
        x, y = left(col), top(row)
        end = left(col + count - 1) + 390
        font = label if count == 1 else large
        self.draw.text((x, y - 43), heading, font=font, fill=ink, anchor="lm")
        self.draw.text((end, y - 41), text, font=number, fill=gold, anchor="rm")
        self.draw.line((x, y - 10, end, y - 10), fill=rule, width=2)

    def card(self, col, row, key, src=None):
        if src is None:
            tag = "finalA" if key in batch_a else "finalB"
            src = Image.open(work / f"{tag}_{key}_0.png")
        assert src.size == (390, 844)
        x, y = left(col), top(row)
        self.img.paste(src, (x, y))
        self.checks.append(((x, y, x + 390, y + 844), src.convert("RGB").tobytes()))

    def save(self, suffix, total):
        path = art / f"iter2_sphalerite{suffix}.png"
        assert len(self.checks) == total
        self.img.save(path)
        with Image.open(path) as saved:
            for box, rgb in self.checks:
                assert saved.crop(box).tobytes() == rgb
        print(path.name, self.img.size, total, "verified cards")


page = Proof(8, "Сфалерит", "ASTRA    /    II      ·      46 КАРТОЧЕК      ·      2 000 СЕМЯН")
for i, key in enumerate(ordinary):
    page.name(i, 0, layouts[i], "№ " + seed(key), 1)
    page.card(i, 0, key)
for i, (name, _, a, b) in enumerate(pairs):
    x, y = 2 * (i % 3), 1 + i // 3
    page.name(x, y, name, f"№ {seed(a)}    /    № {seed(b)}")
    page.card(x, y, a)
    page.card(x + 1, y, b)
page.name(0, 6, "Сочетания четырёх генов", "     /     ".join("№ " + k for k in mixed), 4)
for i, key in enumerate(mixed):
    page.card(i, 6, key)
page.name(4, 6, "Струны арфы", "№ 75    /    крупный план")
macro = Image.open(work / "macro.png")
assert macro.size == (794, 794)
page.img.paste(macro, (left(4), top(6) + 25))
page.name(0, 7, "Состояние одного образца", "№ 6       /       100       ·       80       ·       60       ·       30", 4)
page.name(4, 7, "Растения и бабочки", "    /    ".join("№ " + seed(s) for s in garden))
for i, key in enumerate(condition + garden):
    page.card(i, 7, key)
page.save("", 46)

before = Proof(2, "Сфалерит   /   До и после", "ASTRA    /    II      ·      ТЕ ЖЕ СЕМЕНА И РАКУРСЫ")
source = Image.open(art / "final_sphalerite.png")
assert source.size == (2340, 844)
for i, k in enumerate(old):
    before.name(i, 0, "До", "№ " + seed(k), 1)
    before.name(i, 1, "После", "№ " + seed(k), 1)
    before.card(i, 0, k, source.crop((390 * i, 0, 390 * (i + 1), 844)))
    before.card(i, 1, k)
before.save("_before", 12)
