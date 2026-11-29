"""A TEMPORARY look for the apprentice's fight (Proval), until his boss art is drawn: his story portrait
(godot/assets/story/brother_<mood>.png) brought to the bosses' 1-pt pixel grid, over one of Proval's level backgrounds
gone dark. No generation: only what the game already has.
    py art/boss/temp_apprentice.py <godot>
-> godot/assets/boss/apprentice/{idle,blink,hurt,cast,rage,scream,fall,defeated}_0.png, bg.png, boss.json"""
import sys, os, json
from PIL import Image, ImageEnhance

GODOT = sys.argv[1]
OUT = os.path.join(GODOT, "assets/boss/apprentice")
os.makedirs(OUT, exist_ok=True)
W, H = 330, 220                 # the sprite's canvas, pt (as Poloz's)
CROP = (0, 0, 795, 760)         # head to belt
MOOD = {"idle": "calm", "blink": "calm", "hurt": "haunted", "cast": "offer", "rage": "angry", "scream": "angry",
        "fall": "haunted", "defeated": "haunted"}
DROP = {"fall": 14, "defeated": 46}

def pixel(im, colours=56):
    """to the grid: shrink, harden the edge, a small palette"""
    a = im.getchannel("A").point(lambda v: 255 if v > 110 else 0)
    q = im.convert("RGB").quantize(colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q.putalpha(a)
    return q

for mood, face in MOOD.items():
    src = Image.open(os.path.join(GODOT, "assets/story/brother_%s.png" % face)).convert("RGBA").crop(CROP)
    h = H
    w = round(src.width * h / src.height)
    small = pixel(src.resize((w, h), Image.LANCZOS))
    if mood == "defeated":
        small = Image.merge("RGBA", (*ImageEnhance.Brightness(small.convert("RGB")).enhance(0.55).split(), small.getchannel("A")))
    can = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    can.alpha_composite(small, ((W - w) // 2, DROP.get(mood, 0)))
    can.save(os.path.join(OUT, mood + "_0.png"))

bg = Image.open(os.path.join(GODOT, "assets/ui/level_bg/4_2.png")).convert("RGB").resize((390, 844), Image.LANCZOS)
bg = ImageEnhance.Brightness(ImageEnhance.Color(bg).enhance(0.7)).enhance(0.42)
bg.quantize(40, dither=Image.Dither.NONE).convert("RGB").save(os.path.join(OUT, "bg.png"))

meta = {"temp": True, "boil": 1, "size": [W, H], "x": -36, "sink": 30,
        "moods": {"idle": [1.6, 3], "blink": [1.6, 3], "hurt": [3.0, 1], "cast": [3.0, 2], "rage": [2.4, 2],
                  "scream": [5.5, 1], "fall": [3.0, 2], "defeated": [1.0, 4]},
        "dust_at": [165, 190], "neck_at": [185, 70], "head_at": [196, 44],
        "pebbles": ["#cfe4f2", "#7fa6c4", "#3a4a5c"]}
json.dump(meta, open(os.path.join(OUT, "boss.json"), "w"), indent=1)
print("ok", OUT)
