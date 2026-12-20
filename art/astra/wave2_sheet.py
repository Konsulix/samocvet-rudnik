"""Lay out unscaled game-card crops, preserving the original chips."""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
with (here / "wave2_quartz.csv").open() as source:
    results = {int(r["seed"]): r for r in csv.DictReader(source)}

groups = [
    ("irid", "Rainbow film", [44, 58, 1471]),
    ("phantom", "Phantom", [18, 27, 31]),
    ("zoned", "Zoned", [7, 85, 15]),
    ("floater", "Floater", [13, 26, 79]),
    ("sprout", "Living druse", [11, 22, 52]),
    ("coral", "Coral", [8, 35, 57]),
    ("bubbles", "Bubbles", [38, 56, 60]),
    ("atypical", "Atypical habit", [51, 71, 109]),
]
mix = [854, 257, 403, 530]
seeds = [n for _, _, group in groups for n in group] + mix
assert len(set(seeds)) == 28
sheet = Image.new("RGB", (1552, 4820), "#10161e")
draw = ImageDraw.Draw(sheet)
cream, gold, ice = "#f7e9c9", "#f0c77e", "#accfe2"

def label(x, y, string, size, color, bold=False, align="la"):
    font = "segoeuib.ttf" if bold else "segoeui.ttf"
    draw.text((x, y), string, font=ImageFont.truetype("C:/Windows/Fonts/"+font, size),
              fill=color, anchor=align)

def card(x, y, n):
    img = Image.open(here / f"w2_{n}.png")
    assert img.size == (390, 844)
    chips = results[n]["genes"].split()
    if "sprout" in chips:
        log = (here / f"w2shot{n}.log").read_text(encoding="utf-8", errors="replace")
        assert log.count("PULSE 10000.0") == log.count("RETURN -1000.0") > 0
    # The game expands the lower panel by one line on cards with many chips.
    top = 113 if img.getpixel((195, 118))[0] > 45 else 129
    sheet.paste(img.crop((17, top, 373, 732 if top == 113 else 715)), (x, y))
    label(x+4, y-31, f"№ {n}", 18, ice, True)
    if n in mix:
        detail = f"{len(chips)} гена" if len(chips)==4 else "5 генов"
    elif "irid" in chips:
        detail = f"{float(results[n]['irid_area']):.1%}".replace(".", ",") + " площади"
    elif "sprout" in chips:
        detail = "после касания"
    else:
        detail = ""
    label(x+351, y-30, detail, 17, ice, align="ra")

label(32, 15, "Горный хрусталь", 42, cream, True)
label(1520, 34, "ВТОРАЯ ВОЛНА ГЕНОВ      /      28 КАРТОЧЕК", 20, gold, True, "ra")
for index, (key, title, group) in enumerate(groups):
    x = 32 + index % 4 * 377
    y = 87 + index // 4 * 2005
    draw.line((x, y, x+356, y), fill="#556572", width=2)
    label(x+3, y+6, title, 26, gold, True)
    for j, seed in enumerate(group):
        assert key in results[seed]["genes"].split()
        card(x, y+80+j*640, seed)
draw.line((32, 4100, 1519, 4100), fill="#556572", width=2)
label(35, 4107, "Сочетания", 26, gold, True)
for i, seed in enumerate(mix):
    assert len(results[seed]["genes"].split()) in (4, 5)
    card(32+377*i, 4190, seed)
sheet.save(here / "wave2_quartz.png")
