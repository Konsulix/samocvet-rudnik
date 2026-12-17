"""Bake the apprentice (Proval's boss) for the game (<godot>/assets/boss/apprentice/), on the 1-pt grid like Brontes
(export_brontes.py): every mood x line-boil variants of his four phases, one per board (p1_* the Serpent's shard awake,
p2_* the Mistress's, p3_* the Kraken's, p4_* the Smith's); a mood a phase lacks falls back to its base, a phase base
missing - to p_base (the picture they are all edited from). Sources: art/boss/src/apprentice/.
python export_apprentice.py <scratch dir> <font> <godot dir>
The background and the board frames stay what boss.json and kit/ already hold until their own pictures exist
(bg.png here - src/apprentice/bg.png if drawn)."""
import sys, json, os
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

HERE = os.environ.get('BOSS_ART', 'C:/Users/Максим/Documents/samocvet-rudnik/art/boss')
MY = sys.argv[1:]
src = open(HERE + '/anim.py', encoding='utf-8').read()
sys.argv = ['x'] + MY[:2] + [HERE]
__file__ = HERE + '/anim.py'
exec(src[:src.index("# --- boss moods")])
S = HERE + '/src/apprentice/'
DST = MY[2].rstrip('/') + '/assets/boss/apprentice/'
os.makedirs(DST, exist_ok=True)
SPR_W = 390


def pic(name, fallback):
    return name if os.path.exists(S + name + '.png') else fallback


def keyed(path):
    """magenta off strictly (his tentacles are purple, near magenta), the magenta-tinted rim pulled to grey"""
    im = np.asarray(Image.open(path).convert('RGB'), dtype=float)
    d = np.sqrt((im[..., 0] - 255) ** 2 + im[..., 1] ** 2 + (im[..., 2] - 255) ** 2)
    alpha = Image.fromarray(np.where(d < 120, 0, 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
    rim = (np.asarray(alpha.filter(ImageFilter.MinFilter(5))) == 0) & (np.asarray(alpha) > 0)
    a = im.copy()
    mn = np.minimum(a[..., 0], a[..., 2])
    spill = rim & (mn - a[..., 1] > 40)
    a[..., 0][spill] = a[..., 1][spill] + (a[..., 0][spill] - mn[spill]) * 0.5 + 20
    a[..., 2][spill] = a[..., 1][spill] + (a[..., 2][spill] - mn[spill]) * 0.5 + 20
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA')
    out.putalpha(alpha)
    return out


MOODS = ['idle', 'blink', 'hurt', 'cast', 'scream', 'rage', 'fall', 'defeated']
BOILP = {'idle': (1.6, 3), 'blink': (1.6, 3), 'hurt': (3.0, 1), 'cast': (3.0, 2), 'scream': (5.5, 1), 'rage': (2.4, 2),
         'fall': (3.0, 2), 'defeated': (1.0, 4)}
PHASES = (('', 'p1_'), ('p2_', 'p2_'), ('p3_', 'p3_'), ('p4_', 'p4_'))
REST = {'rage': 'base'}
moods = {}
for prefix, sp in PHASES:
    base = pic(sp + 'base', 'p_base')
    P = {m: pic(sp + REST.get(m, m), base) for m in MOODS}
    pics = sorted(set(P.values()))
    hi = {n: keyed(S + n + '.png') for n in pics}
    cell = hi[P['idle']].width / SPR_W
    pal = shared_palette([hi[n] for n in pics], 72)
    for mood, p in P.items():
        for b in range(BOIL):
            to_pixels(boil(hi[p], b, BOILP[mood][0]), cell, pal).save(DST + '%s%s_%d.png' % (prefix, mood, b))
        moods[prefix + mood] = list(BOILP[mood])
    print('phase', prefix or 'p1', 'from', pics)

if os.path.exists(S + 'bg.png'):
    bgsrc = Image.open(S + 'bg.png').convert('RGB')
    s = max(W / bgsrc.width, H / bgsrc.height)
    bgc = bgsrc.resize((int(bgsrc.width * s), int(bgsrc.height * s)), Image.LANCZOS)
    bgc = bgc.crop(((bgc.width - W) // 2, 0, (bgc.width - W) // 2 + W, H))
    bgc.save(MY[0] + '/apprentice_bg_fit.png')
    ImageEnhance.Brightness(pixel_sprite(MY[0] + '/apprentice_bg_fit.png', W, 40, keyed=False).convert('RGB')).enhance(0.9).save(DST + 'bg.png')

old = json.load(open(DST + 'boss.json')) if os.path.exists(DST + 'boss.json') else {}
sw, sh = Image.open(DST + 'idle_0.png').size
meta = {k: v for k, v in old.items() if k not in ('temp',)}
meta.update({
    'boil': BOIL, 'moods': moods, 'size': [sw, sh], 'x': 0, 'sink': 40, 'phases': 4,
    'dust_at': [round(sw * 0.45), round(sh * 0.75)], 'neck_at': [round(sw * 0.33), round(sh * 0.45)],
    'head_at': [round(sw * 0.33), round(sh * 0.22)],
    # bits off him as he falls: frost, gold scale, malachite, tentacle
    'pebbles': ['#dfe9ef', '#b8902e', '#2f7a52', '#5a2a4a'],
})
meta.pop('sinks', None)
json.dump(meta, open(DST + 'boss.json', 'w'), indent=1)
print('exported', sw, sh, len(moods), 'moods')

# the frames round his four boards (apprentice_frame.py, run first into <boss art>/frame_out_apprentice/)
import shutil
FR = HERE + '/frame_out_apprentice/'
if os.path.exists(FR + 'kit_stage0.png'):
    os.makedirs(DST + 'kit', exist_ok=True)
    for i in range(4):
        shutil.copy(FR + 'kit_stage%d.png' % i, DST + 'kit/stage%d.png' % i)
        shutil.copy(FR + 'kit_stage%d.json' % i, DST + 'kit/stage%d.json' % i)
    json.dump({'cell_pt': 37.0, 'offset': 0.35, 'canvas': 3.0, 'straight': 10.0, 'tail_frames': 0, 'pieces': False},
              open(DST + 'kit/kit.json', 'w'), indent=1)
    shutil.copy(FR + 'avatar.png', DST + 'kit/avatar.png')
    shutil.copy(FR + 'avatar.json', DST + 'kit/avatar.json')
    print('frames', FR)
