"""Bake the short, non-looping Frost Bloom sound effects. Python stdlib only.

The impulses below excite thin sheets and loose chips at different rates.
Bubble pitch rises as it leaves the water. Room taps are deliberately short.
"""
from array import array
from math import cos, exp, sin, sqrt, tanh, tau
from pathlib import Path
from random import Random
import sys
import wave

ROOT = Path(__file__).resolve().parents[2] / "godot/assets/audio/astra"
RATE = 32000
rng = Random(513931)
U = rng.uniform


class Take:
    def __init__(self, duration):
        self.lr = [[0.] * round(RATE * duration) for _ in range(2)]

    def place(self, at, source, gain, pan):
        for ear, samples in enumerate(self.lr):
            g = gain * sqrt(.5 + (ear - .5) * pan)
            j = int((at + max(0, (.5 - ear) * pan * .0011)) * RATE)
            for k, s in enumerate(source[:len(samples)-j], j):
                samples[k] += s * g

    def ring(self, at, pan, amp, f, decay, sweep=0., rise=.0003):
        data = []
        for i in range(round(6 * decay * RATE)):
            t = i / RATE
            arg = f * (t + sweep * (t + .018 * (exp(-t / .018)-1)))
            data.append((1 - exp(-t / rise)) * sin(tau * arg) * exp(-t / decay))
        self.place(at, data, amp, pan)

    def air(self, at, pan, amp, f, q, duration, rise):
        # Damped, two-pole resonance driven by turbulence.
        w = tau * f / RATE
        beta = sin(w) / (2 * q)
        a = 2 * cos(w) / (1 + beta)
        b = (beta - 1) / (1 + beta)
        x = z = y = 0.
        data = []
        for i in range(round(duration * RATE)):
            t = i / RATE
            n = U(-1., 1.)
            z, y, x = y, a*y + b*z + (n-x) * sqrt(beta), n
            data.append(y * min(t / rise, 1.) * (1.-t/duration)**1.85)
        self.place(at, data, amp, pan)

    def split(self, at, amp, pan, scale):
        # A brittle failure and its aftershocks. No two pieces ring alike.
        self.air(at, pan, 1.07*amp, 3560*scale, .71, .016, .00008)
        self.air(at, pan, .67*amp, 980*scale, 1.0, .026, .00024)
        self.air(at+.002, pan, .46*amp, 6490*scale, 1.42, .038, .001)
        for f, vol, decay in [(420,.4,.014),(1135,.3,.025),(2460,.21,.045),
                              (3910,.15,.027),(6590,.07,.012)]:
            self.ring(at, pan, amp*vol*.31, f*scale*U(.89,1.12), decay*U(.11,.41), U(-.27,.05))
        for _ in range(6):
            self.air(at + U(.003,.084), pan, amp*U(.06,.31), U(1250,6800), U(.8,2.4), U(.006,.028), .00025)

    def bead(self, at, pan, amp, scale):
        self.air(at, pan, .50*amp, 1370, 1.08, .033, .0006)
        self.air(at+.002, pan, .26*amp, 4950, .85, .039, .0003)
        for f, vol, decay in [(543,.21,.012),(987,.58,.020),(1680,.19,.012),(2790,.084,.013)]:
            self.ring(at, pan, amp*vol, f*scale, decay, U(.11,.24), .00055)
        self.ring(at+.016, pan, amp*.13, 2530*scale, .014, .18, .0014)

    def bake(self, name):
        for i, samples in enumerate(self.lr):
            src = samples[:]
            for dt, g in [(.016,.16),(.041,.107),(.066,.065),(.113,.038),(.156,.019)]:
                j = round((dt + .0013 * i) * RATE)
                for k, s in enumerate(src[:-j], j):
                    samples[k] += s*g
        peak = max(max(map(abs, channel)) for channel in self.lr)
        data = array("h", (round(31300*tanh(1.54*s / peak))
                           for frame in zip(*self.lr) for s in frame))
        if sys.byteorder == "big":
            data.byteswap()
        with wave.open(str(ROOT / (name+".wav")), "wb") as w:
            w.setparams((2, 2, RATE, 0, "NONE", "NONE"))
            w.writeframes(data.tobytes())


def freeze():
    t = Take(2.84)
    for pan in [-.6, .6]:
        t.air(.00, pan, .058, 610, 3.9, 2.67, .33)
        t.air(.30, pan, .11, 3910, 1.4, 2.47, .77)
        t.air(.42, pan, .14, 216, 1.4, 2.26, 1.25)
    for at, level, pan in [(.012,.38,-.1),(.41,.44,.55),(.535,.24,.63),(.975,.68,-.54),
                           (1.14,.35,-.3),(1.54,.6,.35),(1.73,1.0,.07),(1.79,.53,-.42),
                           (1.935,.37,.45),(2.28,.19,.52)]:
        t.split(at, level, pan, U(.63,1.35))
    for _ in range(57):
        at = U(.02,2.38)
        t.split(at, U(.028,.16), sin(5.2*at)*.66, U(1.05,1.69))
    t.air(1.73, .05, .34, 160, 1.64, .48, .004)
    t.ring(1.73, .07, .09, 417, .055, -.43, .004)
    t.air(1.64, -.4, .14, 344, 1.67, .77, .08)
    for _ in range(108):
        at = U(.12, 2.43)
        t.air(at, U(-.83,.83), U(.03,.24), U(1700,8000), U(.48,2.4), U(.006,.041), .00016)
    t.bake("rime_freeze")


def accents():
    t = Take(.91)
    t.split(.006, 1., -.34, .82)
    t.split(.054, .51, .28, 1.12)
    for _ in range(18):
        t.split(U(.065,.65), U(.037,.23), U(-.81,.81), U(.70,1.67))
    t.air(0., -.19, .23, 1260, 1.4, .58, .009)
    t.bake("rime_crackle")
    t = Take(.99)
    t.split(.004, .52, .12, 1.18)
    t.air(.0, -.2, .17, 3810, .74, .83, .067)
    t.air(.006, .31, .21, 714, 1.5, .76, .12)
    for _ in range(15):
        at = U(.09, .62)
        t.bead(at, U(-.61,.61), U(.015,.11), U(1.24,2.12))
    t.bead(.294, .05, .36, 1.31)
    t.bake("rime_thaw")
    t = Take(.46)
    t.bead(.0, .13, .77, .89)
    t.bead(.096, -.32, .24, 1.59)
    t.bake("rime_bead")


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True)
    freeze()
    accents()
