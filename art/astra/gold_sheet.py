"""Arrange native-resolution crops of game cards from gold_cards.py."""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).parent
shots = here / "_gold" / "rollout"
with (here / "rollout_gold.csv").open() as source:
    census = {row["seed"]: row for row in csv.DictReader(source)}

groups = [
    [("Floater", [278, 61, 15]), ("Anomaly", [20, 25, 474])],
    [("Rainbow film", [132, 68]), ("Zoned", [31, 19]), ("Atypical habit", [30, 34])],
    [("Living druse", [44, 295]), ("Coral", [24, 35]), ("Bubbles", [49, 60])],
    [("Four and five genes", [533, 1023, 1043, 795]), ("Life on rock", ["5L", "48L"])],
]
sheet = Image.new("RGB", (2310, 2906), "#0d131e")
draw = ImageDraw.Draw(sheet)
cream, brass, blue = "#fbecd2", "#edbc6d", "#abc9de"


def label(x, y, value, size, color, bold=False, anchor="lm"):
    font = "segoeuib.ttf" if bold else "segoeui.ttf"
    draw.text((x, y), value, font=ImageFont.truetype("C:/Windows/Fonts/"+font, size),
              fill=color, anchor=anchor)


label(36, 52, "Native Gold", 48, cream, True)
label(2270, 55, "ASTRA    /    COMMON MODULES     +     24 CARDS", 23, brass, True, "rm")
for r, sections in enumerate(groups):
    col = 0
    y = 110 + r * 695
    for title, seeds in sections:
        x = 33 + col * 376
        width = 376 * len(seeds) - 12
        draw.line((x, y, x + width, y), "#655235", 2)
        label(x + 6, y + 29, title, 26, brass, True)
        for sd in seeds:
            raw = str(sd).rstrip("L")
            row = census[raw]
            log = (shots / f"card{sd}.log").read_text(encoding="utf-8")
            assert "CAPTURE" in log
            if "sprout" in row["genes"]:
                assert log.count("PULSE 10000.0") > 0
                if title == "Living druse":
                    assert log.count("PULSE 10000.0") == log.count("RETURN -1000.0")
            if str(sd).endswith("L"):
                assert "OURLIFE" in log and "flowers" in log
            if title.startswith("Four"):
                assert int(row["count"]) in (4, 5)
            x = 33 + col * 376
            label(x + 354, y + 30, "#" + raw, 22, blue, True, "rm")
            image = Image.open(shots / f"card{sd}.png")
            assert image.size == (390, 844)
            assert max(image.getpixel((i, y0))[0] for y0 in (157,174) for i in range(45,235,2)) > 200, sd
            top = 111 if int(row["count"])>3 else 126
            sheet.paste(image.crop((13, top, 377, 839-top)), (x, y+54+top-111))
            col += 1
sheet.save(here / "rollout_gold.png")
