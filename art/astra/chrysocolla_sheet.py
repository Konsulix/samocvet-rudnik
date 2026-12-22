"""Contact sheets of unretouched Godot captures. Run with Python 3 and Pillow.

python art/astra/chrysocolla_sheet.py --capture <path-to-Godot>
Omit --capture to reuse the four plate folders in .chrysocolla/release.
"""
import argparse
from pathlib import Path
import subprocess

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent.parent / "godot"
ROWS = (
    (("Ural sky", "10", "38"), ("Taiga water", "26", "6"),
     ("Gem silica", "246", "147"), ("Mistress' spindle", "13", "1009")),
    (("Copper reflux", "62", "3"), ("Keeper's loom", "35", "402"),
     ("Drowned sky", "25", "451"), ("Dendrite", "159", "15")),
    (("Druzy coat", "51", "41"), ("Limonite stains", "126", "290"),
     ("Atypical habit", "109", "22"), ("Malachite", "19", "34")),
    (("Quartz", "2", "74"), ("Cuprite", "12", "207"),
     ("Четыре гена", "50", "58"), ("Пять генов", "1152", "1388")),
    (("Целостность", "11", "11_78", "11_58", "11_27"),
     ("Брекчия и карман", "29", "56"), ("Жизнь на камне", "life1", "life22")),
)
STRIP = ("11", "1388", "15", "58", "41", "28")
ANGLES = "-4,9,-7,-5,0,20"
CROP = (19, 111, 371, 733)  # whole reveal panel, including buttons and badges
CARD = (390, 844)


def capture(godot, folder):
    cards = [key for row in ROWS for _, *keys in row for key in keys]
    for part, items in zip("ABCD", (cards[:16], cards[16:32], cards[32:], STRIP)):
        name = "plate" + part
        dest = folder / name
        dest.mkdir(exist_ok=True, parents=True)
        args = [godot, "--path", PROJECT, "--resolution", "390x844",
                "--fixed-fps", "12", "--disable-vsync", "-s", HERE / "chrysocolla_card.gd",
                "--", "save=astra_chry_" + name, "quiet", "area=1", "card_h=186",
                f"shot=user://chrysocolla_{name}.png", "after=3600", f"dest={dest}",
                "cards=" + ",".join(items)]
        if part in "AB":
            args.append("callouts=1")
        if part == "D":
            args.append("angles=" + ANGLES)
        subprocess.run(args, check=True)


def card(folder, part, key):
    path = folder / ("plate" + part) / (key + ".png")
    with Image.open(path) as source:
        if source.size != CARD:
            raise ValueError(f"{path} has size {source.size}")
        return source.convert("RGB")


def strip(folder, out):
    w, h = CARD
    image = Image.new("RGB", (w * len(STRIP), h))
    for i, key in enumerate(STRIP):
        image.paste(card(folder, "D", key), (i * w, 0))
    image.save(out / "final_chrysocolla.png")


def font(size, bold=False):
    for path in (("segoeuib.ttf", "DejaVuSans-Bold.ttf") if bold else
                 ("segoeui.ttf", "DejaVuSans.ttf")):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    raise OSError("Please install Segoe UI or DejaVu Sans")


def atlas(folder, out):
    w, h = CROP[2] - CROP[0], CROP[3] - CROP[1]
    margin, small, gap = 48, 10, 32
    pair = 2 * w + small
    top, step = 132, h + 92
    width = 2 * margin + pair * 4 + gap * 3
    height = top + step * len(ROWS) + 22
    image = Image.new("RGB", (width, height), "#0b151b")
    draw = ImageDraw.Draw(image)
    white, mint, brass = "#f4f0e2", "#98ddda", "#e7b87e"
    title, heading, number, info = font(64, True), font(30, True), font(26), font(29)
    draw.text((margin, 66), "Хризоколла", white, title, anchor="lm")
    draw.text((margin + 448, 74), "МЕДНАЯ ГОРА", mint, heading, anchor="lm")
    draw.text((width - margin, 72), "7 собственных генов     /     4 общих гена     /     3 спутника",
              brass, info, anchor="rm")
    for row_index, row in enumerate(ROWS):
        part = "AABBC"[row_index]
        y = top + step * row_index
        x = margin
        for title_text, *keys in row:
            n = len(keys)
            block = (pair + gap) * (n // 2) - gap
            draw.line((x, y, x + block - 1, y), fill="#436165", width=2)
            draw.text((x + 2, y + 34), title_text, white, heading, anchor="lm")
            ids = "   ·   ".join("№ " + k.removeprefix("life") for k in keys)
            if n == 4:
                ids = "№ 11       /       100     ·     78     ·     58     ·     27"
            draw.text((x + block - 2, y + 35), ids, mint, number, anchor="rm")
            for j, key in enumerate(keys):
                left = x + (j // 2) * (pair + gap) + (j % 2) * (w + small)
                shot = card(folder, part, key)
                # The frame is centred vertically. A single line of
                # badges makes it 11 pixels shorter on both sides.
                inset = 0 if shot.getpixel((195, 113))[0] > 90 else 11
                x0, y0, x1, y1 = CROP
                panel = shot.crop((x0, y0 + inset, x1, y1 - inset))
                image.paste(panel, (left, y + 66 + inset))
            x += block + gap
    image.save(out / "genes_chrysocolla.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", type=Path, help="Godot executable")
    parser.add_argument("--folder", type=Path, default=HERE / ".chrysocolla" / "release")
    parser.add_argument("--out", type=Path, default=HERE)
    opts = parser.parse_args()
    base = opts.folder.resolve()
    if opts.capture:
        capture(opts.capture, base)
    opts.out.mkdir(exist_ok=True, parents=True)
    strip(base, opts.out)
    atlas(base, opts.out)
