"""Grain and shallow relief, all built offline. Run with ordinary Python.
One sample per surface in the game. R = value around 0.5, GB = slopes.
All input is CC0. See source/README.md for the scans.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[2] / "godot/assets"
OUT = ASSETS / "cabinet3d"
rng = np.random.default_rng(12271)


def scan(name):
    if (f := HERE / "source" / (name + "_2k.jpg")).exists():
        return np.asarray(Image.open(f).convert("L"), np.float32)
    return np.asarray(Image.open(ASSETS / "textures" / name / (name + "_diff_1k.jpg")).convert("L"), np.float32)


def std(a):
    return np.clip((a - a.mean()) / max(a.std(), .01), -3.2, 3.2)


def blur(a, sigma):
    return nd.gaussian_filter(a, sigma, mode="wrap")


def noise(h, w, shape):
    s = rng.standard_normal((h, w), np.float32)
    return nd.zoom(s, (shape[0] / h, shape[1] / w), mode="grid-wrap", grid_mode=True)


def slopes(v, relief):
    # The softer of two scales keeps a broad ripple as the camera passes over a board.
    h = blur(relief, 1.3) * .63 + relief * .37
    du = np.roll(h, 1, 1) - np.roll(h, -1, 1)
    dv = np.roll(h, 1, 0) - np.roll(h, -1, 0)
    return np.stack((.5 + v, .5 + du, .5 + dv), -1)


def save(name, pic):
    OUT.mkdir(exist_ok=True)
    data = np.uint8(np.clip(pic * 255 + .5, 0, 255))
    Image.fromarray(data).save(OUT / (name + ".png"))


def planks():
    # Keep a whole board in a strip. These are the seams in the 2K scans.
    def cut_boards(src, ys):
        a = np.concatenate((src, src))
        return [a[i+13:j-13, :] for i, j in zip(ys, ys[1:])]

    oak = cut_boards(scan("wood_planks"), [1,280,512,760,969,1179,1426,1634,1844,2047])
    worn = cut_boards(scan("weathered_planks").T, [124,344,573,806,1032,1262,1493,1724,1947,2172])
    grain = cut_boards(scan("weathered_brown_planks"), [80,237,393,552,710,868,1025,1181,1338,1496,1653,1813,1973,2128])
    shape = (128, 2048)

    def strip(src):
        sample = nd.zoom(src, (128 / src.shape[0], 1), order=1)
        return std(np.roll(sample, rng.integers(2048), axis=1))

    result = []
    for i in range(16):
        # The first strips are the broad, softer floor, the second the harder framing oak.
        a = strip(oak[i % 9])
        b = strip(grain[(i * 3) % 13])
        c = strip(worn[(i * 5) % 9])
        rough = i >= 8
        streak = noise(120, 26, shape)
        old = noise(15, 75, shape)
        mixed = std((.52 if rough else 1.0)*a + (.97 if rough else .58)*b + .54*c)
        fibre = std(mixed - blur(mixed, (2.8, 9.0)) + .33*streak)
        cuts = np.maximum(0, -blur(fibre, (.42, 3.7)) - .99) * (1.2 + .38 * old)
        v = .078*mixed + .031*fibre - .10*cuts + .023*old
        dt = (.128 if rough else .095) * (mixed*.8 + fibre*.6 - .8*cuts + .42*streak)
        result.append(slopes(v, dt))
    save("oak", np.concatenate(result))


def mineral():
    shape = (1024, 1024)
    trowel = std(scan("concrete_moss"))
    pit = std(scan("rock_pitted_mossy"))
    ash = std(scan("rock_04"))
    clouds = std(sum(noise(k, k, shape) for k in (6, 12, 21, 43, 97, 233)))
    flake = std(trowel*.68 - pit*.53 + .22*ash)
    # Patches of old lime through tinted plaster. No lines at the tile boundaries.
    v = .054 * clouds + .048 * flake + .034 * np.tanh((clouds + .35*flake)*3)
    save("lime", slopes(v, .121*flake + .057*clouds))
    vein = std(scan("rock_face_03"))
    chips = std(ash + .75 * pit)
    r = std(.62 * vein + .62 * chips + .37 * clouds)
    save("slate", slopes(.12 * r + .02*ash, .198*r + .050*chips))

    # Tile of advectable noise for the flame. Its scales drift independently.
    def fbm():
        return std(sum(noise(k, k, (256, 256)) * (.67**j) for j, k in enumerate((5, 10, 20, 40, 80, 160))))
    save("draught", np.stack([.5 + .18*fbm() for _ in range(3)], -1))


if __name__ == "__main__":
    planks()
    mineral()
