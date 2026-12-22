"""The lapidary's bench from field recordings (Freesound, all CC0 — assets/audio/CREDITS.md).
usage: py lap_sounds_rec.py <folder of <id>.mp3> <ffmpeg> <out dir> <1|2|3>
  1 — a printing press's flywheel (637769), a blade on a whetstone (574187)
  2 — a wool spinning wheel (785157), a knife on a whetstone (759963)
  3 — a singing glass (447799), the same knife, lower
  → lap_run.ogg (a loop), lap_grind.ogg, and preview.mp3: 12 s as the game plays them, raised by 14 dB"""
import sys, subprocess, os, wave
import numpy as np

SR = 44100
D, FF, OUT, V = sys.argv[1:5]
os.makedirs(OUT, exist_ok=True)


def rd(i):
    return np.frombuffer(subprocess.run([FF, "-loglevel", "error", "-i", f"{D}/{i}.mp3", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                                        capture_output=True).stdout, np.float32).astype(float)


def pitch(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def band(x, lo, hi, p=6):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (lo / np.maximum(f, 1)) ** p) / (1 + (f / hi) ** p), len(x))


def loud(x):   # A-weighted level, dB
    P = np.abs(np.fft.rfft(x)) ** 2
    f2 = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1) ** 2
    a = 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2)) * 1.259
    return 10 * np.log10((P * a * a).sum() / P.sum() * (x * x).mean() + 1e-12)


def level(x, db): return x * 10 ** ((db - loud(x)) / 20)


def loop(x, fade=1.2):   # its end laid over its start
    n = int(fade * SR)
    w = np.sin(np.linspace(0, np.pi / 2, n))
    y = x[n:].copy()
    y[-n:] = y[-n:] * w[::-1] + x[:n] * w
    return y


def even(x, win=0.5):   # one loudness all through
    k = int(win * SR)
    m = np.sqrt(np.add.reduceat(x * x, np.arange(0, len(x), k)) / k) + 1e-6
    e = np.interp(np.arange(len(x)), np.arange(len(m)) * k + k / 2, m)
    return x / e * e.mean()


def stroke(x, lo, hi, k, length):   # the loudest stroke of a stretch
    x = pitch(band(x, lo, hi), k)
    n = int(length * SR)
    e = np.convolve(np.abs(x), np.ones(n // 4) / (n // 4), "same")[::200]
    at = min(max(0, int(np.argmax(e)) * 200 - n // 3), len(x) - n)
    t = np.linspace(0, 1, n)
    return x[at:at + n] * np.minimum(1, t / 0.12) * np.minimum(1, (1 - t) / 0.45) ** 1.5


def save(name, x):
    w = f"{OUT}/{name}.wav"
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    return w


if V == "1":
    run = loop(even(pitch(band(rd(637769)[2 * SR:21 * SR], 70, 1500), 0.72)))
    grind = stroke(rd(574187)[5 * SR:24 * SR], 500, 4200, 0.8, 0.6)
elif V == "2":
    run = loop(even(pitch(band(rd(785157)[3 * SR:19 * SR], 90, 1300), 0.8)))
    grind = stroke(rd(759963)[4 * SR:20 * SR], 400, 4200, 0.78, 0.6)
else:
    g = pitch(band(rd(447799)[int(0.8 * SR):int(3.8 * SR)], 200, 3000), 0.42)
    g = g * np.sin(np.linspace(0, np.pi, len(g))) ** 2
    n = int(len(g) * 2)
    run = np.zeros(n)
    for j in range(4): np.add.at(run, (j * n // 4 + np.arange(len(g))) % n, g * (1.0 if j % 2 else 0.8))
    grind = stroke(rd(759963)[4 * SR:20 * SR], 300, 3000, 0.6, 0.65)
# in the game: the loop at -18 dB, the stroke at -20 dB
run, grind = level(run, -30.0), level(grind, -19.0)
print(V, "loop %.1fs peak %.2f | grind peak %.2f" % (len(run) / SR, np.abs(run).max(), np.abs(grind).max()))
for nm, x in (("lap_run", run), ("lap_grind", grind)):
    w = save(nm, x)
    subprocess.run([FF, "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", w[:-4] + ".ogg"], check=True)
p = np.tile(run, 3)[:12 * SR] * 10 ** (-4 / 20)
for at in (3, 5.5, 8): p[int(at * SR):int(at * SR) + len(grind)] += grind * 10 ** (-6 / 20)
w = save("preview", p)
subprocess.run([FF, "-y", "-loglevel", "error", "-i", w, "-b:a", "160k", w[:-4] + ".mp3"], check=True)
