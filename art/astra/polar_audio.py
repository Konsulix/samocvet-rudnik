"""Bake two original ionospheric wind effects with Python 3, no dependencies."""
from array import array
from math import cos, exp, pi, sin, sqrt, tanh, tau
from pathlib import Path
import random
import wave

RATE = 32000
DIR = Path(__file__).resolve().parents[2] / "godot/assets/audio/astra"


def wind(seconds, touch):
    count = int(seconds * RATE)
    rng = random.Random(211 + int(touch))
    audio = [0.] * count
    for band, level, sweep, loss in [(104, .94, 65, 27), (214, .66, 130, 48),
                                     (386, .29, 312, 7), (1250, .21, 879, 167),
                                     (3294, .067, 1055, 270)]:
        re = im = 0.
        phase = rng.random() * tau
        k = exp(-tau * loss / RATE)
        for i in range(count):
            u = i / count
            e = sin(pi * u**(.48 if touch else .8))**(1.7 if touch else 1.2)
            hz = (1.3 if touch else .82) * (band + sweep * (.51+.4*sin(4.4*u-.74)
                                       + .18*cos(9*u+phase)+.015*sin(54*u)))
            p = tau * hz / RATE
            c, s = k*cos(p), k*sin(p)
            re, im = re*c-im*s+(rng.random()-.5)*sqrt(1-k), re*s+im*c
            audio[i] += level * e * re * (1.1 + .21*sin(15*u+phase))
    # Dispersive, irregular whistler tails trail the front of the wind.
    for _ in range(10 if touch else 9):
        onset = rng.uniform(.04, .5 if touch else 3.42)
        f = rng.uniform(1670, 4790)
        decay = rng.uniform(3.2, 9.0)
        amp = rng.uniform(.004, .028) * (1.68 if touch else .43)
        p = rng.random() * tau
        for i in range(min(count - int(onset * RATE), int(.91 * RATE))):
            t = i / RATE
            p += tau * f * (.87 + .042 * exp(-13*t) + .0007*sin(147*t)) / RATE
            audio[i+int(onset*RATE)] += amp * (1-exp(-42*t)) * exp(-decay*t) * sin(p)
    for lag, gain in [(.071, .17), (.154, .22), (.343, .14)]:
        n = round(lag*RATE)
        for i in range(n, count):
            audio[i] += gain * audio[i-n]
    return [tanh(v*1.35)*min(1., (count-i)/(.22*RATE)) for i, v in enumerate(audio)]


def bake(name, audio):
    with wave.open(str(DIR / ("aurora_" + name + ".wav")), "wb") as w:
        w.setparams((1, 2, RATE, 0, "NONE", ""))
        w.writeframes(array("h", (round(26900*v) for v in audio)).tobytes())


if __name__ == "__main__":
    bake("wind", wind(5.41, False))
    bake("spark", wind(1.78, True))
