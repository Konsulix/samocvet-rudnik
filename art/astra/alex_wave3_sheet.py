"""Use --render for a new SpecView session, or assemble existing paired frames."""
import json
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
cache = here / "_alex" / "w3" / "proof"
cache.mkdir(parents=True, exist_ok=True)
rows = [
    ("Дендрит", "Dendrite", "6d 6w 206d 7w"),
    ("Радужная вуаль", "Iris veil", "73d 85w 182d 182w"),
    ("На породе", "Tufts   /   Crystal crust", "1w 43d 1048d 173w"),
    ("Форма", "Trilling   /   Twin   /   Atypical habit", "4d 34w 30d 61w"),
    ("Сочетания", "Четыре и пять генов", "1010w 103d 170w 217d"),
]

if "--render" in sys.argv:
    seeds = dict.fromkeys(k[:-1] for _, _, line in rows for k in line.split())
    with cache.with_suffix(".log").open("wb") as log:
        subprocess.run([Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe",
                        "--path", here.parents[1] / "godot", "--resolution", "390x844",
                        "--audio-driver", "Dummy", "--disable-vsync", "-s", here / "alex_wave3_view.gd",
                        "--", cache, "1024", ",".join(seeds)], stdout=log, stderr=subprocess.STDOUT,
                       check=True, creationflags=subprocess.CREATE_NO_WINDOW)

genes = {}
for line in cache.with_suffix(".log").read_text(encoding="utf-8").splitlines():
    if line.startswith("VIEW "):
        _, seed, record = line.split(" ", 2)
        genes[seed] = json.loads(record.replace("\\'", "'"))

paper, gold, mint, rose, dim = "#f4efe3", "#e7c68c", "#8ce3c2", "#f7a9ba", "#aec1c3"
gap, pad, tile = 14, 54, 486
width = pad*2 + 4*tile + 3*gap
height = 162 + len(rows)*674 + 390
sheet = Image.new("RGB", (width, height), "#0b151a")
draw = ImageDraw.Draw(sheet)

def font(size, face="segoeui"):
    return ImageFont.truetype(f"C:/Windows/Fonts/{face}.ttf", size)

def write(x, y, text, size, color=paper, face="segoeui", anchor="lt"):
    draw.text((x, y), text, fill=color, font=font(size, face), anchor=anchor)

def rule(y):
    draw.line((pad, y, width-pad, y), fill="#486062", width=2)

write(pad, 26, "GEMCORE    /    ASTRA                                        ТРЕТЬЯ ВОЛНА", 22, gold, "segoeuib")
write(pad, 71, "Александрит", 67, paper, "georgia")
write(width-pad, 45, "ДНЕВНОЙ СВЕТ", 23, mint, "segoeuib", "rt")
write(width-pad, 86, "ПОД ЛАМПОЙ", 23, rose, "segoeuib", "rt")
for i, (heading, label, keys) in enumerate(rows):
    y = 162+i*674
    rule(y)
    write(pad, y+20, f"0{i+1}", 30, gold, "segoeuib")
    write(pad+74, y+16, heading, 36, paper, "georgia")
    write(width-pad, y+20, label, 28, dim, "segoeui", "rt")
    for j, k in enumerate(keys.split()):
        x = pad + j*(tile+gap)
        sd, day = k[:-1], k[-1]=="d"
        image = Image.open(cache / (sd+("_day.png" if day else "_lamp.png")))
        sheet.paste(image.resize((tile, tile), Image.Resampling.LANCZOS), (x, y+68))
        write(x+15, y+84, "№ "+sd, 25, paper, "segoeuib")
        write(x+tile-15, y+87, "ДЕНЬ" if day else "ЛАМПА", 20, mint if day else rose, "segoeuib", "rt")
        tags = list(genes[sd].values())
        if i==4:
            assert 4 <= len(tags) <= 5
        lines = [""]
        for tag in tags:
            trial = "   ·   ".join(filter(None, (lines[-1], tag)))
            if font(23).getlength(trial)>tile-15:
                lines.append(tag)
            else:
                lines[-1] = trial
        assert len(lines)<=3
        for n, line in enumerate(lines):
            write(x+3, y+568+31*n, line, 23, dim)

y = 162+len(rows)*674
rule(y)
write(pad, y+22, "Значки до и после", 38, paper, "georgia")
write(pad, y+91, "БЫЛО   /   20", 24, gold, "segoeuib")
write(pad+350, y+91, "Twin обозначал циклический тройник. Остальные 19 значков перечислены ниже.", 26)
write(pad, y+143, "СТАЛО   /   24", 24, mint, "segoeuib")
write(pad+350, y+143, "Тройник получил Trilling, двойник сохранил Twin. Добавились Dendrite, Tufts и Crystal crust.", 26)
write(pad, y+198, "БЕЗ ИЗМЕНЕНИЙ", 24, dim, "segoeuib")
for n, line in enumerate([
        "Atypical habit   ·   Floater   ·   Cat's eye   ·   Gold fern   ·   Sun core   ·   Ink tips   ·   Iris veil   ·   Rutile   ·   Anomaly",
        "Enhydro   ·   Phantom   ·   Zoned   ·   Rainbow film   ·   Druzy coat   ·   Silver   ·   Limonite stains   ·   Living druse   ·   Coral   ·   Bubbles"]):
    write(pad+350, y+198+41*n, line, 25)
write(pad, y+310, "БЕЗ ЗНАЧКА", 24, dim, "segoeuib")
write(pad+350, y+310, "Призма, веер, две вершины, жила, стопка и каскад. Цвет остаётся в данных для зелёной ленты.", 26)
sheet.save(here / "rollout3_alexandrite.png")
