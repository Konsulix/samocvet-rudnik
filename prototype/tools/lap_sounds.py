"""The lapidary's bench (Lapidary), mixed from the game's own recordings — no synthesised hiss (22.12: "just white noise").
usage: py lap_sounds.py <godot/assets/audio> <ffmpeg> <out dir> [a|b|c]
  lap_run.ogg    a loop, 23 s. w (in the game) — the stone wheel alone: it sings low, over a soft roll; for a bench with its
                 crank in sight: a — the wooden drive (teeth, a creak a turn), b — the drive and the singing wheel, c — no roll
  lap_grind.ogg  a stone pressed to the wet wheel: a soft rasp in beats and the wheel's own note rising
The chip (lap_chip.ogg) is the older one."""
import sys, subprocess, os, wave
import numpy as np

SR = 44100
A, FF, OUT = sys.argv[1:4]
KIND = sys.argv[4] if len(sys.argv) > 4 else "w"
rng = np.random.default_rng(7)
TURN = 2 * np.pi / 1.1                    # one turn of the crank (Lapidary.CRANK_SPEED), s


def rd(p):
    return np.frombuffer(subprocess.run([FF, "-loglevel", "error", "-i", os.path.join(A, p), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                                        capture_output=True).stdout, np.float32).astype(float)


def pitch(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def unit(x):
    return x / (np.abs(x).max() + 1e-9)


def put(y, x, at, g):   # (round the loop's end)
    i = (int(at * SR) + np.arange(len(x))) % len(y)
    np.add.at(y, i, x * g)


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    w = os.path.join(OUT, name + ".wav")
    with wave.open(w, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run([FF, "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(w)


def run():
    n = int(4 * TURN * SR)
    y = np.zeros(n)
    teeth = [unit(band(pitch(rd(f"amb/copper/clank_{i}.ogg"), 0.62), 120, 1500)) for i in (0, 1, 2)]
    creaks = [unit(band(pitch(rd(f"amb/copper/creak_{i}.ogg"), k), 150, 1800)) for i, k in ((1, 0.72), (0, 0.66), (1, 0.8), (2, 0.6))]
    q = {"a": (0.2, 0.3, 0.16, 0.0), "b": (0.12, 0.2, 0.08, 0.2), "c": (0.16, 0.34, 0.0, 0.0), "w": (0.0, 0.0, 0.1, 0.22)}[KIND]
    per = 10                                  # teeth heard a turn
    for t in range(4):
        for k in range(per):
            put(y, teeth[(k * 2 + t) % 3], (t + (k + rng.uniform(-0.07, 0.07)) / per) * TURN, q[0] * rng.uniform(0.55, 1.0))
        put(y, creaks[t], (t + 0.3 + rng.uniform(-0.04, 0.04)) * TURN, q[1] * rng.uniform(0.75, 1.0))
    if q[2]:                                  # the drive's roll: a mine cart far below, its end laid over its start
        c = band(rd("amb/cart_0.ogg"), 60, 420)[int(0.6 * SR):int(3.4 * SR)]
        w = np.sin(np.linspace(0, np.pi, len(c))) ** 2
        step = len(c) // 2
        m = max(2, round(n / step))
        for k in range(m):
            put(y, unit(c) * w, k * n / m / SR, q[2])
    if q[3]:                                  # the wheel sings: a bowl's note, held
        b = pitch(rd("sfx/bowl_ping.ogg"), 0.5)
        b = unit(b[int(0.4 * SR):int(4.4 * SR)])
        b *= np.sin(np.linspace(0, np.pi, len(b))) ** 2
        m = 7
        for k in range(m):
            put(y, b, k * n / m / SR, q[3])
    return y


def grind():
    n = int(0.62 * SR)
    t = np.arange(n) / SR
    env = np.minimum(1, t / 0.05) * np.exp(-np.maximum(0, t - 0.3) * 8)
    s = np.tile(rd("amb/cart_1.ogg")[int(0.8 * SR):int(2.8 * SR)], 1)[:n]
    rasp = unit(band(pitch(np.tile(s, 3), 2.2)[:n], 700, 3200)) * (0.45 + 0.55 * np.abs(np.sin(2 * np.pi * 13 * t)))
    b = rd("sfx/bowl_ping.ogg")
    pos = np.cumsum(2.0 + 0.5 * t / t[-1])
    note = unit(np.interp(pos + 0.02 * SR, np.arange(len(b)), b))
    return (rasp * 0.55 + note * 0.45) * env


save("lap_run", run(), 0.5)
save("lap_grind", grind(), 0.7)
