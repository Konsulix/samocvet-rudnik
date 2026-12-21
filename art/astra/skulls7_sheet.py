"""Assemble the unscaled reveal frames from the skull_cards test scene."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ART = Path(__file__).parent
ROWS = [
    "amethyst2/human:10,garnet/wolf:12,fluorite/deer:149,alexandrite/raven:95,quartz/triceratops:187",
    "gold/human:95,calcite/wolf:151,smoky/deer:171,fluorite/raven:14,pyrite/triceratops:79",
    "fluorite/human:3959,amethyst2/wolf:721@land,roll:3056,roll:5511@land",
    "roll:1990,roll:717,roll:24,gold/triceratops:34@land",
]
if "--keys" in sys.argv:
    print(",".join(ROWS))
    raise SystemExit

BG, GOLD, PAPER, DIM = "#0e1118", "#deb877", "#fff3da", "#b8c2c8"
W = 1924
sheet = Image.new("RGB", (W, 3158), BG)
draw = ImageDraw.Draw(sheet)


def label(x, y, text, size, colour, font="segoeui", anchor="lm"):
    face = ImageFont.truetype(f"C:/Windows/Fonts/{font}.ttf", size)
    draw.text((x, y), text, fill=colour, font=face, anchor=anchor)


def heading(y, title, caption):
    label(44, y, title, 43, PAPER, "georgia")
    label(W-44, y+5, caption, 21, DIM, anchor="rm")
    draw.line((44, y+48, W-44, y+48), "#454548", 2)


def row(y, index):
    items = ROWS[index].split(",")
    step = 370 if len(items) == 5 else 444
    for i, key in enumerate(items):
        name = key.replace("/", "_").replace(":", "_")
        image = Image.open(ART / ".skull_tmp" / f"{name}.png").convert("RGB")
        assert image.size == (390, 844)
        # One or two rows of chips. The top highlight is gold across the frame.
        top = max((118, 134), key=lambda t: sum(image.getpixel((x, t))[0] for x in range(60, 320)))
        frame = image.crop((19, top-2, 371, 846-top))
        x = round(W/2 + (i-(len(items)-1)/2)*step)
        sheet.paste(frame, (x-176, y+(614-frame.height)//2))
        seed = key.split(":")[1].split("@")[0]
        label(x, y+643, f"Сид {seed}", 20, GOLD, anchor="mm")


label(44, 44, "СТАРАЯ ШТОЛЬНЯ     /     ЧЕРЕПА     /     ИТЕРАЦИЯ  07", 19, GOLD, "seguisb")
label(W-44, 44, "18  НАХОДОК", 19, GOLD, "seguisb", "rm")
heading(108, "Черепа в породе", "Пять сканов   /   Девять минералов")
row(182, 0)
row(868, 1)
heading(1594, "Жизнь на камне", "Мох, папоротники, цветы, грибы и бабочки на каждой находке")
row(1666, 2)
heading(2380, "Свободные черепа", "Мох у тираннозавра   /   Лишайник у барана   /   Бабочки на всех четырёх")
row(2452, 3)
sheet.save(ART / "skulls7.png")
