"""Photograph game cards at fixed angles, then compose the rollout sheet."""
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
cache = here / "_alex" / "rollout"
cache.mkdir(parents=True, exist_ok=True)
godot = Path.home() / "Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"


def capture(spec):
    seed, angle, life = (spec.split("/") + ["0", ""])[:3]
    dest = cache / spec.replace("/", "_")
    args = [godot, "--path", here.parents[1] / "godot", "--resolution", "390x844",
            "--audio-driver", "Dummy", "--fixed-fps", "12", "--disable-vsync",
            "-s", here / "alex_rollout_card.gd", "--", f"save=astra_roll{seed}", "quiet",
            "area=0", f"reveal={seed}", "astra=alexandrite", "after=90",
            f"alex_out={dest}", "settle=5", f"turn={angle}"]
    if life:
        args.append("astra_life=moss,fern,flowers,fungi,flies,lichen")
    with dest.with_suffix(".log").open("wb") as out:
        subprocess.run(args, stdout=out, stderr=subprocess.STDOUT, check=True,
                       creationflags=subprocess.CREATE_NO_WINDOW)
    print(spec, flush=True)


# Each entry names a game screenshot. The labels above the card identify
# the seed and lighting. All chips, prices and artwork are in-game pixels.
groups = [
    ("Anomaly", "33_day 362_lamp 51_day"),
    ("Enhydro", "26_day 1089_lamp 120_day"),
    ("Rainbow film", "2_day 58_lamp 694_day"),
    ("Phantom", "18_day 3_lamp 37_day"),
    ("Zoned", "27_lamp 63_day"),
    ("Floater", "17_day 6_lamp"),
    ("Atypical habit", "21_day 55_lamp"),
    ("Living druse", "11_lamp 359_lamp"),
    ("Coral", "35_day 40_lamp"),
    ("Bubbles", "49_day 56_lamp"),
    ("Four and five genes", "20_day 34_lamp 52_pulse 60_day"),
    ("Life on rock", "8_0_life_day 19_-24_life_day"),
]


def sheet():
    from PIL import Image, ImageDraw, ImageFont
    def font(n, bold=False):
        return ImageFont.truetype("C:/Windows/Fonts/segoeui"+("b" if bold else "")+".ttf", n)
    w, h = 376, 708
    out = Image.new("RGB", (6*w+52, 5*h+132), "#0c131a")
    pen = ImageDraw.Draw(out)
    pen.text((36, 16), "ALEXANDRITE", font=font(46, True), fill="#f3e5bf")
    pen.text((36, 77), "GEMCORE    /    ASTRA    /    30 GAME CARDS", font=font(17, True), fill="#9faebb")
    pen.text((out.width-42, 48), "DAYLIGHT     /     WINE LIGHT", font=font(23, True), fill="#d3bf99", anchor="ra")
    idx = 0
    for group, names in groups:
        x, y = 36+(idx%6)*w, 122+(idx//6)*h
        pen.line((x,y,x+w*len(names.split())-20,y),fill="#627277",width=2)
        pen.text((x,y+6),group,font=font(25,True),fill="#ffdc95")
        for key in names.split():
            x = 36+(idx%6)*w
            label = "DAY" if key.endswith("_day") else "WINE"
            pen.text((x+353,y+49),label,font=font(17,True),anchor="ra",
                     fill="#7bdbc3" if label=="DAY" else "#fa98a7")
            pen.text((x,y+44),"#"+key.split("_")[0],font=font(20,True),fill="#cedbe6")
            image = Image.open(cache/(key+".png"))
            # The second chip row extends both ends of the game card.
            wide = any(image.getpixel((x, 154))[1]>185 for x in range(46,205))
            card = image.crop((17,114,373,731) if wide else (17,130,373,715))
            out.paste(card,(x,y+76))
            idx+=1
    assert idx==30
    out.save(here/"rollout_alexandrite.png")


if __name__ == "__main__":
    if sys.argv[1:]==["--all"]:
        for _, names in groups:
            for name in names.split():
                capture(name.rsplit("_",1)[0].replace("_","/"))
        sheet()
        sys.exit()
    if len(sys.argv)==1: sheet()
    for arg in sys.argv[1:]:
        try:
            capture(arg)
        except subprocess.CalledProcessError:
            print("RETRY",arg,flush=True)
