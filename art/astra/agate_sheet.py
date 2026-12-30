"""Assemble the two Svalbard Agate plates from unscaled 390 × 844 game captures."""

import argparse
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
OLD = ("17", "37", "15", "106", "178", "16")
ROWS = (
    (("Обычные находки", "37 57 42 28 36 55"),),
    (("Soundings", "15 48"), ("Polar dusk", "67 133"), ("Zoned", "1 19")),
    (("Botryoidal", "106 124"), ("Atypical habit", "52 96"), ("Floater", "69 222")),
    (("Quartz cave", "50 84"), ("Dendrite", "20 31"), ("Enhydro", "74 182")),
    (("Rainbow film", "21 184"), ("Time braid", "178 30"), ("Living frost", "16 58")),
    (("Living druse", "1740 1857"), ("Сочетания генов", "43 87 46 11")),
    (("Сохранность", "17 17-80 17-60 17-30"), ("Растения и бабочки", "life15 life16")),
)
KEYS = dict.fromkeys((*OLD, *(key for row in ROWS for _, batch in row for key in batch.split())))

# Only the dimmed game behind the reward panel is cropped. The panel,
# including its title, badges, measurements and buttons, stays at 1:1.
CROP = (7, 110, 383, 734)
W, H = CROP[2] - CROP[0], CROP[3] - CROP[1]
PAD, GAP, HEADER, LABEL = 44, 16, 136, 84
WIDTH = PAD * 2 + 6 * W + 5 * GAP
INK, IVORY, GOLD, ICE = "#0b121a", "#f7edd9", "#d9b685", "#b2d8ec"


def font(name, size):
    return ImageFont.truetype(name + ".ttf", size)


def caption(key, group):
    if group == "Сохранность":
        return "№ 17  ·  " + (key.partition("-")[2] or "100") + " %"
    return "№ " + key.removeprefix("life")


def plate(directory, before=False):
    rows = ((("Было", " ".join(OLD)),), (("Стало", " ".join(OLD)),)) if before else ROWS
    title = "Те же шесть образцов до и после изменений" if before else "42 игровые карточки"
    archive = Image.open(HERE / "final_agate.png").convert("RGB") if before else None
    if before and archive.size != (390 * len(OLD), 844):
        raise ValueError("Unexpected original contact sheet size")
    image = Image.new("RGB", (WIDTH, HEADER + len(rows) * (LABEL + H) + PAD), INK)
    draw = ImageDraw.Draw(image)
    draw.text((PAD, 72), "Svalbard Agate", font=font("georgia", 61), fill=IVORY, anchor="lm")
    draw.text((WIDTH - PAD, 75), title, font=font("segoeui", 32), fill=ICE, anchor="rm")
    group_font, number_font = font("georgiab", 26), font("seguisb", 24)
    crops = []
    for r, row in enumerate(rows):
        y = HEADER + r * (H + LABEL)
        col = 0
        for group, batch in row:
            keys = batch.split()
            x = PAD + col * (W + GAP)
            end = x + len(keys) * (W + GAP) - GAP
            draw.line((x, y + 20, end, y + 20), fill="#514437", width=2)
            draw.line((x, y + 20, x + 64, y + 20), fill=GOLD, width=3)
            draw.text((x, y + 52), group, fill=IVORY, font=group_font, anchor="lm")
            for key in keys:
                x = PAD + col * (W + GAP)
                text = caption(key, group)
                if key == keys[0]:
                    room = W - draw.textlength(text, font=number_font)
                    assert draw.textlength(group, font=group_font) + 12 < room, group
                draw.text((x + W, y + 52), text, fill=ICE, font=number_font, anchor="rm")
                if before and r == 0:
                    frame = archive.crop((390 * col, 0, 390 * (col + 1), 844))
                else:
                    with Image.open(directory / (key + ".png")) as card:
                        frame = card.convert("RGB")
                if frame.size != (390, 844):
                    raise ValueError("Unexpected card size for " + key)
                tile = frame.crop(CROP)
                image.paste(tile, (x, y + LABEL))
                crops.append(((x, y + LABEL, x + W, y + LABEL + H), tile))
                col += 1
        assert col == 6
    name = "iter2_agate_before" if before else "iter2_agate"
    path = HERE / (name + ".png")
    image.save(path)
    with Image.open(path) as saved:
        for rect, tile in crops:
            assert ImageChops.difference(tile, saved.crop(rect)).getbbox() is None
    print(path.name, image.size, len(crops), "cards verified")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", nargs="?", type=Path, default=HERE / "agate_work" / "iter2" / "selected")
    parser.add_argument("--keys", action="store_true", help="Print the keys for agate_cards.gd")
    args = parser.parse_args()
    if args.keys:
        print(",".join(KEYS))
    else:
        plate(args.directory)
        plate(args.directory, before=True)
