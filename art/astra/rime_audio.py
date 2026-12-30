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
        self.air(at, pan, .54*amp, 1620, 1.23, .029, .0011)
        self.air(at+.002, pan, .26*amp, 4950, .85, .039, .0003)
        for f, vol, decay in [(437,.16,.012),(1260,.52,.017),(1981,.27,.012),(2530,.11,.014)]:
            self.ring(at, pan, amp*vol, f*scale, decay, U(.11,.24), .00055)
        self.air(at+.012, pan, amp*.24, 630*scale, 1.8, .064, .002)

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


def shard(t, at, level, pan):
    # Dispersive shear wave in a thin sheet. The high components arrive
    # first. Each fracture sees a different length and surface tension.
    rise = U(.0006, .003)
    tension = U(.78, 1.24)
    for f, vol in [(5990, .05), (3840, .071), (2510, .053), (1340, .055), (309, .042)]:
        k = f*tension*U(.93, 1.07)
        fall = U(.017, .050) * (1.5 if f > 1700 else .69)
        t.ring(at+4./k, pan, vol*level, k, fall, U(-.035, -.008), rise)
        t.ring(at+8./k, pan*.86, vol*level*.54, k*1.022, fall*.90, -.047, rise)
    t.split(at, level*.88, pan, U(.83,1.38))


def freeze():
    t = Take(3.21)
    for pan in [-.60, .60]:
        t.air(.00, pan, .041, 660, 3.9, 2.67, .31)
        t.air(.18, pan, .088, 4200, 1.4, 2.76, .68)
        t.air(.42, pan, .079, 216, 1.4, 2.33, 1.25)
    for at, level, pan in [(.008,.44,-.06),(.312,.21,.13),(.44,.8,.07),(.486,.37,-.21),
                           (.83,.42,-.57),(.969,.32,-.54),(1.14,.28,-.3),
                           (1.429,.68,.44),(1.578,.23,.50),(1.862,1.0,-.17),
                           (1.989,.40,.45),(2.28,.25,.52),(2.41,.2,-.55)]:
        shard(t, at, level, pan)
    for _ in range(49):
        at = U(.04,2.38)
        t.split(at, U(.02,.13), sin(5.2*at)*.66, U(1.05,1.69))
    t.air(1.79, -.05, .16, 215, 1.84, .82, .038)
    t.ring(1.84, .07, .047, 354, .072, -.33, .004)
    t.air(1.60, -.4, .11, 344, 1.67, .84, .08)
    for _ in range(93):
        at = U(.07, 2.72)
        t.air(at, U(-.83,.83), U(.024,.14), U(1800,7800), U(.48,2.4), U(.006,.041), .00016)
    t.bake("rime_freeze")


def accents():
    t = Take(.97)
    shard(t,.006,.93,-.33)
    t.split(.075,.35,.28,1.25)
    for _ in range(15):
        t.split(U(.065,.65), U(.037,.23), U(-.81,.81), U(.70,1.67))
    t.air(0., -.19, .23, 1260, 1.4, .58, .009)
    t.bake("rime_crackle")
    t = Take(1.03)
    t.split(.004, .31, .12, 1.18)
    t.air(.0, -.2, .15, 4610, .74, .83, .067)
    t.air(.006, .31, .20, 724, 1.41, .83, .18)
    for i in range(26):
        at = U(.06,.68)
        t.bead(at, U(-.61,.61), U(.013,.083), U(.88,1.89))
    t.bead(.31, .05, .21, 1.25)
    t.bake("rime_thaw")
    t = Take(.54)
    t.air(0., -.1, .12, 585, 1.48, .091, .0031)
    t.bead(.004,.17,.66,.79)
    for _ in range(12):
        at = U(.028,.173)
        t.bead(at, U(-.32,.37), U(.015,.083), U(.71,1.85))
    t.bake("rime_bead")


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True)
    freeze()
    accents()
