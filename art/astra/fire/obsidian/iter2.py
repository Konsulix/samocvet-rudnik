"""Assemble the unscaled game cards. Run with --capture to retake the current build."""
import argparse
from pathlib import Path
import subprocess
from PIL import Image, ImageChops, ImageDraw, ImageFont
from sheet import HERE, ASTRA, PROJECT, DEFAULT

BATCHES = {
    "fixed1": "4:7:8,28:-4:10,58:4:8,52:-3:11,106:3:8,105:-5:9,78:8:10,94:-9:10,8:6:9,36:-8:7,77:-4:9,85:4:8,45:7:10,51:-8:7,156:4:10,183:-6:9,13:2:8,279:-6:9,117:6:9,443:-4:9",
    "fixed2": "101:4:8,96:-4:8,731:0:8,23:5:8,132:-3:8,56:3:8,47:3:8,11:-4:9,48:3:9,59:-5:9,1:3:10,44:-6:10,60:4:10,223:-6:8,56:3:8:100,56:3:8:80,56:3:8:60,56:3:8:30,81:-3:7",
    "motion": "126:-5:10,170:1:10,12:-6:7,101:4:8,147:-6:8,179:4:9,29:4:9,471:-7:10,739:-7:10,957:-6:10,3:0:12:100:life,101:2:12:100:life,132:-3:11:100:life,77:5:13:100:life",
}
OLD = BATCHES["fixed2"].split(",")[:6]
# Six game cards per line. Frame numbers are from the live animation after
# the tap, or from the ordinary Reveal clock for falls, pulses and flight.
ROWS = [
    ("Ordinary finds", [
        ("Flake", 4), ("Cleft", 28), ("Lava fan", 58), ("Flow", 52), ("Cleft", 106), ("Lava fan", 105)]),
    ("Signature forms and atypical habit", [
        ("Apache tears", 78, 94), ("Night rose", 8, 36), ("Atypical habit", 77, 85)]),
    ("Free growth and druses", [
        ("Floater", 45, 51), ("Druzy", 156, 183), ("Living druse", 126, 170)]),
    ("Colour and inclusions", [
        ("Mahogany", 47, 11), ("Snowflake", 48, 59), ("Gold sheen", 1, 44)]),
    ("Inside the glass", [
        ("Rainbow film", 23, 60), ("Hidden horizon", 81, 223), ("Backflow", 12, 101)]),
    ("Moving glass", [
        ("Oracle", 147, 179), ("Aftershock", 29, 471), ("Glassfall", 739, 957)]),
    ("Combinations and life on the tuff", [
        ("Three genes", 13, 279, 117, 443), ("Plants and butterflies", "3L", "77L")]),
    ("One stone in four conditions", [
        ("Whole", "56-100"), ("Slight wear", "56-80"), ("Chipped", "56-60"), ("Broken", "56-30"),
        ("Hidden horizon", "detail")]),
]
PHASE = {126: 23, 170: 22, 12: 11, 101: 5, 147: 9, 179: 6, 29: 11, 471: 1, 739: 8, 957: 5,
         "3L": 12, "77L": 24}
# Include the frame, title, statistics, chips and both buttons. Omit only the
# surrounding dimmed game HUD. One row of badges adds 30 pixels to Reveal.
CROP = (18, 136, 372, 708)
W, H = CROP[2] - CROP[0], CROP[3] - CROP[1]
GAP, MARGIN, HEAD, LINE = 16, 36, 116, H + 118
WIDTH = 2 * MARGIN + 6 * W + 5 * GAP
CREAM, OCHRE, PAPER = "#f4e8d2", "#dbb580", "#101113"
MAIN = ASTRA / "iter2_obsidian.png"
PAIRS = ASTRA / "iter2_obsidian_before.png"


def capture(src, godot):
    options = [godot, "--path", PROJECT, "--single-window", "--position", "0,0", "--audio-driver", "Dummy"]
    for batch, poses in BATCHES.items():
        dest = src / batch
        dest.mkdir(parents=True, exist_ok=True)
        subprocess.run(options + ["--resolution", "390x844", "--fixed-fps", "30",
                                  "-s", HERE / "cards.gd", "--", "save=obsidian_gallery", "quiet", "area=0",
                                  "reveal=4", "astra=obsidian", f"dest={dest}",
                                  "frames=26" if batch == "motion" else "frames=1", "list=" + poses], check=True)
    (src / "macro").mkdir(exist_ok=True)
    subprocess.run(options + ["--resolution", "96x96", "--fixed-fps", "15", "-s", ASTRA / "studio.gd",
                              "--", "obsidian", "56,13,279", src / "macro/@_%.png", "858",
                              "3,10,-8", "8", "1.43", "portrait"], check=True)


def frame_key(pose):
    fields = pose.split(":")
    if len(fields) == 5:
        return fields[0] + "L"
    if len(fields) == 4:
        return fields[0] + "-" + fields[3]
    return int(fields[0])


def card(path, rows=1):
    with Image.open(path) as shot:
        assert shot.size == (390, 844), path
        edge = 15 * (rows - 1)
        return shot.convert("RGB").crop((CROP[0], CROP[1]-edge, CROP[2], CROP[3]+edge))


def xpos(col):
    return MARGIN + (W + GAP) * col


class Sheet:
    def __init__(self, rows, title, annotation, adjustments=None):
        adjustments = adjustments or {}
        self.tops = []
        cursor = HEAD
        for row in range(rows):
            self.tops.append(cursor)
            cursor += LINE + adjustments.get(row, 0)
        self.sheet = Image.new("RGB", (WIDTH, cursor + 14), PAPER)
        self.draw = ImageDraw.Draw(self.sheet)
        self.sources = []
        self.text((MARGIN, 55), title, 53, "georgiab.ttf")
        self.text((WIDTH - MARGIN, 60), annotation, 28, "arial.ttf", OCHRE, "rm")
        self.rule(HEAD - 8)

    def text(self, pt, text, size, face, colour=CREAM, anchor="lm"):
        self.draw.text(pt, text, fill=colour, font=ImageFont.truetype(face, size), anchor=anchor)

    def rule(self, y):
        self.draw.line((MARGIN, y, WIDTH - MARGIN, y), fill="#534638", width=2)

    def header(self, row, name):
        y = self.tops[row]
        self.text((MARGIN, y + 34), f"{row+1:02d}", 24, "arialbd.ttf", OCHRE)
        self.text((MARGIN + 58, y + 32), name, 32, "georgiab.ttf")
        return y + 98

    def label(self, x, y, cols, name, seeds):
        self.text((x + 4, y - 25), name, 23, "arialbd.ttf")
        right = x + cols * (W + GAP) - GAP
        self.text((right - 5, y - 25), seeds, 22, "arial.ttf", OCHRE, "rm")

    def place(self, panel, x, y):
        assert panel.height in (H-30, H, H+30)
        self.sources.append((panel, x, y))
        self.sheet.paste(panel, (x, y))

    def save(self, path, count):
        assert len(self.sources) == count
        self.sheet.save(path)
        with Image.open(path) as check:
            for src, x, y in self.sources:
                diff = ImageChops.difference(check.crop((x, y, x + src.width, y + src.height)), src)
                assert diff.getbbox() is None, (path, x, y)
        print(path, self.sheet.size, count, "panels verified")


def compare(src):
    sheet = Sheet(2, "Obsidian", "Six original seeds   /   Matched views")
    names = ["Cleft", "Apache tears", "Night rose", "Flow", "Lava fan", "Flake"]
    for row, folder in enumerate(("before", "fixed2")):
        y = sheet.header(row, ["Before", "After"][row])
        for col, pose in enumerate(OLD):
            path = src / folder / (pose.replace(":", "_") + ".png")
            x = xpos(col)
            if row == 0 and not path.exists():
                # On a fresh checkout the historical frames survive in the
                # committed comparison. Never recreate them with the new roll.
                with Image.open(PAIRS) as previous:
                    panel = previous.convert("RGB").crop((x, y, x + W, y + H))
            else:
                panel = card(path)
            sheet.label(x, y, 1, names[col], "№ " + pose.split(":")[0])
            sheet.place(panel, x, y)
    sheet.save(PAIRS, 12)


def gallery(src):
    paths = {}
    for batch, poses in BATCHES.items():
        for pose in poses.split(","):
            key = frame_key(pose)
            phase = f"_{PHASE.get(key, 0):02d}" if batch == "motion" else ""
            paths[key] = src / batch / (pose.replace(":", "_") + phase + ".png")
    sheet = Sheet(len(ROWS), "Obsidian", "46 game cards   /   2,000 finds surveyed", {0: -30, 6: 30})
    for row, (title, items) in enumerate(ROWS):
        y = sheet.header(row, title)
        col = 0
        for label, *seeds in items:
            if seeds == ["detail"]:
                with Image.open(src / "macro/56_3.png") as original:
                    x0, y0 = (original.width - 2*W - GAP)//2, (original.height - H)//2
                    photo = original.convert("RGB").crop((x0, y0, x0 + 2*W + GAP, y0 + H))
                sheet.label(xpos(col), y, 2, label, "№ 56   /   Detail")
                sheet.place(photo, xpos(col), y)
                col += 2
                continue
            for key in seeds:
                x = xpos(col)
                num = str(key).rstrip("L").split("-")
                ref = "№ " + num[0] + ("   ·   " + num[1] + "%" if len(num) > 1 else "")
                sheet.label(x, y, 1, label, ref)
                lines = 0 if row == 0 else (2 if str(key).endswith("L") else 1)
                sheet.place(card(paths[key], lines), x, y + (15 if row == 6 and lines == 1 else 0))
                col += 1
        assert col == 6
    sheet.save(MAIN, 47)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", action="store_true")
    parser.add_argument("--godot", type=Path, default=DEFAULT)
    parser.add_argument("--source", type=Path, default=HERE / "work/iter2")
    options = parser.parse_args()
    if options.capture:
        capture(options.source, options.godot)
    compare(options.source)
    gallery(options.source)
