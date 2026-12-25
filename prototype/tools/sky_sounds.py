"""The Mines sky whirled round (SkyWhirl): its own sounds, put together from recordings already in the game (no synthesis
but the pitch and the order of things).  py sky_sounds.py <godot/assets/audio> <ffmpeg>
  sky_wind   the whirl, a loop: the wind and its gusts without their bottom (a phone does not play it), bright and close
  sky_slam   a breath drawn in (0.30 s, over the hush), the blow, thunder, glass
  sky_shower stars coming down: glass bells, thick at first, then fewer
  sky_star   the great one: a rush growing for 1.55 s and dropping in pitch
  sky_land   it hits the hill: a blow, rock, thunder's roll, a bowl ringing on"""
import subprocess, sys, os
import numpy as np
A, F = sys.argv[1], sys.argv[2]
SR = 44100
rng = np.random.default_rng(7)

def rd(f, pitch=1.0, af=""):
    fl = f"asetrate={int(SR*pitch)},aresample={SR}" + ("," + af if af else "")
    b = subprocess.run([F, "-v", "error", "-i", f"{A}/{f}.ogg", "-af", f"aresample={SR}," + fl, "-ac", "1", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(b, np.float32).copy()
    return x / max(1e-6, np.abs(x).max())

def buf(sec): return np.zeros((int(sec * SR), 2), np.float32)

def put(o, x, at, g=1.0, pan=0.0):
    i = int(at * SR)
    n = min(len(x), len(o) - i)
    if n <= 0: return
    o[i:i+n, 0] += x[:n] * g * np.sqrt((1 - pan) / 2 + 0.0) * 1.414
    o[i:i+n, 1] += x[:n] * g * np.sqrt((1 + pan) / 2 + 0.0) * 1.414

def env(x, a, b):
    n = len(x); x = x.copy()
    i, j = int(a * SR), int(b * SR)
    if i: x[:i] *= np.linspace(0, 1, i) ** 2
    if j: x[-j:] *= np.linspace(1, 0, j) ** 1.5
    return x

def echo(o, d=0.19, k=0.34, n=4):
    r = o.copy()
    for m in range(1, n + 1):
        s = int(d * m * SR)
        r[s:] += (o[:-s] if m % 2 == 0 else o[:-s, ::-1]) * k ** m
    return r

def save(o, name, lufs, q=5):
    o = np.tanh(o / np.abs(o).max() * 1.6)      # (denser: loud enough on a phone's speaker)
    p = subprocess.Popen([F, "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af",
        f"loudnorm=I={lufs}:TP=-1.5:LRA=20,aresample={SR}", "-c:a", "libvorbis", "-q:a", str(q), f"{A}/sfx/{name}.ogg"], stdin=subprocess.PIPE)
    p.communicate(o.astype(np.float32).tobytes())
    m = subprocess.run([F, "-hide_banner", "-i", f"{A}/sfx/{name}.ogg", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True, errors="ignore").stderr
    print(name, round(len(o) / SR, 2), "s", [l.strip() for l in m.splitlines() if l.strip().startswith("I:")][-1:])

HP = "highpass=f=220,equalizer=f=900:t=q:w=0.8:g=7,equalizer=f=2600:t=q:w=0.9:g=6"
# the loop: 8 s, its end laid over its beginning
w = rd("amb/ice/wind", 1.35, HP); g = [rd(f"amb/ice/gust_{i}", 1.25, HP) for i in range(3)]
o = buf(9.0)
put(o, w[:9 * SR], 0, 0.7)
for i, t in enumerate([0.2, 2.6, 5.2]): put(o, env(g[i], 0.6, 1.2), t, 0.9, [-0.5, 0.5, 0.0][i])
n = SR; k = np.linspace(0, 1, n)[:, None]
o[:n] = o[:n] * np.sqrt(k) + o[-n:] * np.sqrt(1 - k)
save(o[:-n], "sky_wind", -15)

# the blow, 0.30 s in
o = buf(4.6)
suck = rd("sfx/bfh1_glass_breaking_05", 0.55)[::-1]; put(o, env(suck[-int(.30*SR):], 0.12, 0.004), 0.0, 0.40)
gust = g[0][:int(.30*SR)][::1]; put(o, env(gust, 0.28, 0.004), 0.0, 0.5)
for f, p, a in [("sfx/impactPunch_heavy_001", 0.8, 1.3), ("sfx/impactPunch_heavy_000", 0.55, 1.1), ("sfx/impactBell_heavy_000", 0.6, 0.55)]: put(o, rd(f, p), 0.30, a)
put(o, env(rd("amb/sea/thunder_near_0", 1.15, "equalizer=f=350:t=q:w=0.8:g=6"), 0, 1.5)[:int(4.2*SR)], 0.30, 0.9)
for i in range(7): put(o, rd("sfx/bfh1_glass_breaking_0%d" % (5 if i % 2 else 2), rng.uniform(.7, 1.5)), 0.31 + 0.055 * i, 0.55 / (1 + .35 * i), rng.uniform(-.8, .8))
o[-SR:] *= np.linspace(1, 0, SR)[:, None]
save(echo(o, 0.13, 0.25, 3), "sky_slam", -11)

# the shower
o = buf(6.0)
bells = [rd("sfx/bowl_ping"), rd("sfx/impactGlass_light_001"), rd("sfx/magical_1"), rd("sfx/bfh1_glass_hit_01"), rd("sfx/impactGlass_light_000")]
raw = {}
for i in range(62):
    t = 0.02 + 4.4 * rng.random() ** 2.3
    note = [0, 3, 5, 7, 10, 12, 15, 17, 19, 22][rng.integers(10)]
    b = rng.choice(5, p=[.38, .22, .08, .10, .22]); p = 2 ** (note / 12) * [2.0, 1.0, 1.0, 1.4, 1.1][b]
    x = bells[b]; idx = np.arange(0, len(x) - 1, p); x = np.interp(idx, np.arange(len(x)), x).astype(np.float32)
    put(o, env(x, 0, min(.3, len(x) / SR * .5)), t, rng.uniform(.25, .8) * [1, .8, .6, .7, .8][b], rng.uniform(-.9, .9))
save(echo(o, 0.23, 0.42, 5), "sky_shower", -17)

# the great star's rush
o = buf(1.75)
src = np.concatenate([g[1], g[2]]); T = 1.55; m = int(T * SR)
rate = np.linspace(2.3, 0.9, m); pos = np.cumsum(rate) % (len(src) - 2)
x = np.interp(pos, np.arange(len(src)), src).astype(np.float32); u = np.linspace(0, 1, m)
put(o, x * u ** 1.8, 0, 1.0)
s = rd("amb/fire/sparks", 1.2); put(o, s[:m] * (u[:len(s[:m])] ** 1.2), 0, 0.6)
put(o, env(rd("sfx/reveal_4", 0.8), 0, .4)[:m] * u[:len(env(rd('sfx/reveal_4', 0.8), 0, .4)[:m])], 0, 0.35)
o[m:] *= 0
save(o, "sky_star", -14)

o = buf(5.0)
for f, p, a in [("sfx/impactPunch_heavy_000", 0.6, 1.4), ("sfx/impactPunch_heavy_001", 0.85, 1.0), ("sfx/bfh1_rock_breaking_02", 0.7, 1.0), ("sfx/impactBell_heavy_000", 0.45, 0.5)]: put(o, rd(f, p), 0, a)
put(o, env(rd("amb/sea/thunder_near_1", 1.0, "equalizer=f=300:t=q:w=0.8:g=6"), 0, 1.5)[:int(4*SR)], 0.02, 0.7)
for i in range(9): put(o, rd("sfx/bfh1_rock_falling_0%d" % [4, 6, 7, 8][i % 4], rng.uniform(.6, 1.0)), 0.12 + 0.16 * i + rng.uniform(0, .06), 0.6 / (1 + .3 * i), rng.uniform(-.7, .7))
for p, a in [(0.5, .5), (0.75, .35), (1.0, .3)]: put(o, rd("sfx/bowl_ping", p), 0.10, a)
o[-SR:] *= np.linspace(1, 0, SR)[:, None]
save(echo(o, 0.17, 0.28, 3), "sky_land", -12)
