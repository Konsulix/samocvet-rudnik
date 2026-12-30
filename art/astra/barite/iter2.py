"""Assemble the original card panels pixel-for-pixel, with labels in the margins.

Run in this worktree with py art/astra/barite/iter2.py. The inputs in work/
come from cards.gd, census.gd and the Astra studio. The old strip stays intact.
"""
from pathlib import Path
from collections import Counter
import csv
import re
from PIL import Image, ImageDraw, ImageFont

BASE = Path(__file__).parent
WORK = BASE / "work"
FONTS = Path("C:/Windows/Fonts")
PANEL = (14, 115, 376, 729)
W, H = PANEL[2] - PANEL[0], PANEL[3] - PANEL[1]
GAP, PAD, HEADER, PITCH = 18, 54, 166, H+122
WIDTH = PAD*2+W*6+5*GAP
INK, GOLD, PAPER, SILVER, LINE = "#0e1218", "#dbb67c", "#faf1e0", "#b6c8d7", "#465058"
OLD = [319, 50, 1587, 1059, 329, 313]
PLAIN = [57, 115, 205, 141, 74, 234]
GENES = [
    ("barite_blue", "Cornflower", [73, 118]),
    ("barite_honey", "Wild honey", [93, 119]),
    ("barite_pink", "Tea rose", [21, 85]),
    ("barite_teal", "Glacial lake", [125, 55]),
    ("zoned", "Zoned", [47, 54]),
    ("irid", "Rainbow film", [46, 2]),
    ("phantom", "Phantom", [3, 1059]),
    ("iris_veil", "Iris veil", [20, 78]),
    ("druzy", "Druzy", [5, 18]),
    ("atypical", "Atypical habit", [120, 7]),
    ("floater", "Floater", [17, 69]),
    ("sprout", "Living druse", ["grow1_-80", "grow275_-80"]),
    ("barite_rose", "Spar rose", [41, 1587]),
    ("barite_antipodes", "Antipodes", [329, 390]),
    ("barite_veins", "Living veins", [313, 260]),
]
MIXED = [75, 166, 854, 4]
GARDENS = [8, 86]
DAMAGE = [50, "50_0_80", "50_0_60", "50_0_30"]


def seed(job):
    return int(re.search(r"\d+", str(job)).group())


def label(draw, point, text, size, color=PAPER, font="segoeui", anchor="lm"):
    face = ImageFont.truetype(str(FONTS / (font+".ttf")), size)
    draw.text(point, text, font=face, fill=color, anchor=anchor)


def column(i):
    return PAD+i*(W+GAP)


def source(job, flora=False):
    for series in (["flora"] if flora else ["scale", "last", "pure", "types"]):
        path = WORK / f"{series}_{job}.png"
        if path.exists():
            with Image.open(path) as im:
                assert im.size == (390, 844)
                return im.crop(PANEL).convert("RGB")
    raise FileNotFoundError(job)


class Sheet:
    def __init__(self, rows, title, note):
        self.image = Image.new("RGB", (WIDTH, HEADER+rows*PITCH+18), INK)
        self.draw = ImageDraw.Draw(self.image)
        self.checks = []
        label(self.draw, (PAD, 51), "GEMCORE    /    ASTRA    ·    02", 21, GOLD, "segoeuib")
        label(self.draw, (PAD, 108), title, 53, font="georgia")
        label(self.draw, (WIDTH-PAD, 105), note, 26, SILVER, anchor="rm")

    def heading(self, row, start, span, name, extra=""):
        x = column(start)
        end = column(start+span)-GAP
        y = HEADER+row*PITCH
        self.draw.line((x, y, end, y), fill=LINE, width=2)
        self.draw.line((x, y, x+58, y), fill=GOLD, width=3)
        label(self.draw, (x, y+31), name, 29, PAPER, "segoeuib")
        if extra:
            label(self.draw, (end, y+31), extra, 24, GOLD, anchor="rm")

    def card(self, row, col, job, detail="", flora=False, panel=None):
        x, y = column(col), HEADER+row*PITCH+60
        part = source(job, flora) if panel is None else panel
        assert part.size == (W, H)
        self.image.paste(part, (x, y))
        self.checks.append((x, y, part.tobytes()))
        label(self.draw, (x+5, y+H+24), "№ "+str(seed(job)), 22, SILVER, "segoeuib")
        if detail:
            label(self.draw, (x+W-5, y+H+24), detail, 21, SILVER, anchor="rm")

    def save(self, suffix):
        path = BASE.parent / ("iter2_barite"+suffix+".png")
        self.image.save(path)
        with Image.open(path) as saved:
            for x, y, pixels in self.checks:
                assert saved.crop((x, y, x+W, y+H)).tobytes() == pixels
            print(path.name, saved.size, len(self.checks), "unaltered card panels")
            saved.thumbnail((1472, 3100), Image.Resampling.LANCZOS)
            saved.save(WORK / ("review"+suffix+".png"))


def before():
    page = Sheet(2, "Барит до и после", "Шесть одинаковых семян     ·     целые образцы")
    page.heading(0, 0, 6, "Первая итерация", "Исходные карточки")
    page.heading(1, 0, 6, "Вторая итерация", "Карточки после изменений")
    with Image.open(BASE.parent / "final_barite.png") as strip:
        assert strip.size == (390*6, 844)
        for i, sd in enumerate(OLD):
            box = tuple(a+(390*i if j%2==0 else 0) for j, a in enumerate(PANEL))
            page.card(0, i, sd, panel=strip.crop(box).convert("RGB"))
            page.card(1, i, sd)
    page.save("_before")


def catalogue():
    with (WORK / "census5.csv").open(encoding="utf-8-sig") as file:
        data = {int(r["seed"]): r for r in csv.DictReader(file)}
    assert len(data) == 2000
    genes = {k: v["genes"].split() for k, v in data.items()}
    counts = Counter(k for g in genes.values() for k in g)
    assert set(counts) == {s[0] for s in GENES}
    page = Sheet(8, "Барит", "46 игровых карточек     ·     15 признаков     ·     частоты по 2 000 семян")
    page.heading(0, 0, 6, "Обычные находки", "Nacre    ·    без значков")
    for i, sd in enumerate(PLAIN):
        assert not genes[sd]
        page.card(0, i, sd, "High table" if data[sd]["form"] == "barite_tablet" else "Cockscomb")
    for j, (key, name, jobs) in enumerate(GENES):
        row, x = j//3+1, 2*(j%3)
        pct = f"{counts[key]/20:.2f} %".replace(".", ",")
        page.heading(row, x, 2, name, pct)
        assert len(set(map(seed, jobs))) == 2
        for i, job in enumerate(jobs):
            sd = seed(job)
            assert key in genes[sd], (key, sd)
            detail = ""
            if key == "zoned":
                detail = {"IRON": "Железистая кайма", "SILK": "Шёлковый пояс"}[data[sd]["zone"]]
            page.card(row, x+i, job, detail)
    page.heading(6, 0, 4, "Сочетания признаков")
    for i, sd in enumerate(MIXED):
        assert len(genes[sd]) >= 3
        page.card(6, i, sd, f"{len(genes[sd])} признака")
    page.heading(6, 4, 2, "Жизнь на породе")
    for i, sd in enumerate(GARDENS):
        page.card(6, 4+i, sd, flora=True)
    page.heading(7, 0, 4, "Один образец в четырёх состояниях", "№ 50")
    for i, (job, grade) in enumerate(zip(DAMAGE, [100, 80, 60, 30])):
        page.card(7, i, job, f"Целостность {grade}")
    page.heading(7, 4, 2, "Живые жилки", "Крупный план")
    x, y = column(4), HEADER+7*PITCH+60
    with Image.open(WORK / "macro_313_17.png") as im:
        w = 2*W+GAP
        box = (im.width//2-w//2, im.height//2-H//2, im.width//2+w//2, im.height//2+H//2)
        page.image.paste(im.crop(box), (x, y))
    label(page.draw, (x+5, y+H+24), "№ 313", 22, SILVER, "segoeuib")
    label(page.draw, (x+w-5, y+H+24), "Поворот на 17°", 21, SILVER, anchor="rm")
    page.save("")


if __name__ == "__main__":
    before()
    catalogue()
