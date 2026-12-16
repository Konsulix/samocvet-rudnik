"""The lapidary's wheel sounds (Lapidary), synthesised: numpy only.
usage: py lap_sounds.py <out dir> <ffmpeg>
  lap_hum.ogg    a loop (2 s): the lap's motor hum and the soft hiss of the wet disc
  lap_grind.ogg  a stone pressed to the lap: a gritty rising screech (0.5 s)
  lap_chip.ogg   a chip flies: a sharp crack and a little rattle (0.4 s)
"""
import sys, wave, subprocess, os
import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def lowpass(x, a):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def bandpass(x, lo_a, hi_a):
    return lowpass(x, hi_a) - lowpass(x, lo_a)


def save(path, x, ff):
    x = x / max(1e-6, np.max(np.abs(x))) * 0.85
    w = path[:-4] + ".wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run([ff, "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    os.remove(w)


def main():
    out, ff = sys.argv[1], sys.argv[2]
    # hum: 2 s, every partial a whole number of cycles in 2 s so the loop is seamless
    n = SR * 2
    t = np.arange(n) / SR
    hum = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(50, 1.0), (100, 0.55), (150, 0.3), (200, 0.18), (350, 0.08)])
    hum *= 1.0 + 0.08 * np.sin(2 * np.pi * 3.0 * t)          # the belt's wobble
    hiss = bandpass(rng.standard_normal(n), 0.05, 0.35)
    hiss = np.roll(hiss, n // 2) * np.minimum(1, np.abs(np.linspace(-1, 1, n)) * 6) + hiss * (1 - np.minimum(1, np.abs(np.linspace(-1, 1, n)) * 6))
    save(os.path.join(out, "lap_hum.ogg"), hum * 0.35 + hiss * 0.25, ff)
    # grind
    n = int(SR * 0.5)
    t = np.arange(n) / SR
    env = np.minimum(1, t / 0.03) * np.exp(-np.maximum(0, t - 0.25) * 9)
    f = 2200 + 1400 * t / 0.5
    tone = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.4 + 0.3 * np.sin(2 * np.pi * 37 * t))
    grit = bandpass(rng.standard_normal(n), 0.08, 0.7) * (0.6 + 0.4 * (rng.random(n) > 0.97))
    save(os.path.join(out, "lap_grind.ogg"), (tone * 0.5 + grit) * env, ff)
    # chip
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    crack = rng.standard_normal(n) * np.exp(-t * 60)
    rattle = sum(rng.standard_normal(n) * np.exp(-np.maximum(0, t - d) * 80) * (t > d) * 0.4 for d in (0.07, 0.13, 0.2, 0.26))
    save(os.path.join(out, "lap_chip.ogg"), bandpass(crack + rattle, 0.02, 0.6), ff)


if __name__ == "__main__":
    main()
