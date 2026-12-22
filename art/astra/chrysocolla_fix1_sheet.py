"""Pair full reveal panels from two chrysocolla_card.gd 'moments' runs.

Use the generator at 097224c1 and the corrected generator with the same
capture script. In both runs pass cards=65,23,25,451,51,41 moments and
dest=<absolute path to .chrysocolla/fix1_before or .chrysocolla/fix1_after>.
"""
from pathlib import Path
from PIL import Image, ImageDraw

from chrysocolla_sheet import CARD, CROP, HERE, font

ROWS = (("Living tide", 65, 23), ("Drowned sky", 25, 451), ("Druzy coat", 51, 41))
BASE = HERE / ".chrysocolla"
W, H = CROP[2]-CROP[0], CROP[3]-CROP[1]
EDGE, PAIR, GAP, HEADER, ROW = 42, 2*W+8, 30, 134, H+84
WIDTH = EDGE*2 + 3*PAIR + 2*GAP
WHITE, AQUA, OCHRE = "#f7eddc", "#80e3d4", "#e7b480"


def make():
    sheet = Image.new("RGB", (WIDTH, HEADER+6*ROW+EDGE), "#0c181e")
    pen = ImageDraw.Draw(sheet)
    pen.text((EDGE, 57), "Хризоколла", WHITE, font(58, True), anchor="lm")
    pen.text((WIDTH-EDGE, 60), "МЕДНАЯ ГОРА    /    ПРАВКА 1", AQUA, font(30, True), anchor="rm")
    pen.text((EDGE, 112), "Один номер в каждом ряду. В каждой паре совпадают поворот и время.",
             "#abc2c5", font(25), anchor="lm")
    row = 0
    for name, first, second in ROWS:
        for seed in (first, second):
            y = HEADER + row*ROW
            for j, angle in enumerate(("−23°", "0°", "+23°")):
                x = EDGE + j*(PAIR+GAP)
                pen.line((x, y+10, x+PAIR-1, y+10), "#36565c", width=2)
                pen.text((x, y+42), f"{name}   № {seed}", WHITE, font(27, True), anchor="lm")
                stamp = f"{angle}    /    {2.0+j*1.1:.1f} с".replace(".", ",")
                pen.text((x+PAIR, y+42), stamp, "#abc2c5", font(24), anchor="rm")
                for col, (version, label, colour) in enumerate((
                        ("before", "ДО", OCHRE), ("after", "ПОСЛЕ", AQUA))):
                    left = x + col*(W+8)
                    pen.text((left+W//2, y+71), label, colour, font(19, True), anchor="mm")
                    path = BASE / ("fix1_"+version) / f"{seed}_{j}.png"
                    with Image.open(path) as card:
                        assert card.size == CARD
                        # Only the old card 23 wraps its badges to two rows.
                        # Align the top frames, retaining both lines of text.
                        pad = 0 if seed == 23 and version == "before" else 11
                        box = (CROP[0], CROP[1]+pad, CROP[2], CROP[3]-pad)
                        sheet.paste(card.crop(box), (left, y+84))
            row += 1
    sheet.save(HERE / "fix1_chrysocolla.png")


if __name__ == "__main__":
    make()
