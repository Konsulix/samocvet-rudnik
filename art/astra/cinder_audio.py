"""Two original bursts of flame and the wingbeats of a large bird."""
from array import array
from math import exp, sin, cos, tanh, tau
import random
from pathlib import Path
import wave

RATE = 32000
DIR = Path(__file__).resolve().parents[2] / "godot/assets/audio/astra"


def bake(name, duration, beats):
    rng = random.Random(1729)
    out = [0.] * round(duration*RATE)
    for start, weight in beats:
        # A low displacement of air, brief leading edge and trailing vanes.
        for freq, decay, gain in [(116, 5., .58), (274, 5.7, .56), (854, 9.3, .24), (3128, 16., .08)]:
            a = b = 0.
            for j in range(round(1.2*RATE)):
                i = round(start*RATE) + j
                if i>=len(out): break
                t = j / RATE
                hz = freq*(.86+.84*exp(-7.3*t))
                angle = tau*hz/RATE
                r = exp(-tau*hz*.45/RATE)
                c,s = r*cos(angle), r*sin(angle)
                a,b = c*a-s*b+rng.uniform(-1,1)*(1-r)**.5, s*a+c*b
                e = (1-exp(-t*12))*exp(-t*decay)
                out[i] += weight*gain*a*e*(1+.27*sin(79*t+start)+.17*sin(118*t))
    # The faint hiss of the fire bed under the strokes.
    bed = air = 0.
    for i in range(len(out)):
        bed += .032*(rng.uniform(-1,1)-bed)
        air += .34*(rng.uniform(-1,1)-air)
        e = min(1.,i/(.31*RATE)) * (1+.16*sin(8.7*i/RATE))
        out[i] += (bed*.21+air*.027)*e
    # A scatter of little pops after the first rush.
    for _ in range(round(116*duration)):
        onset = rng.random()**1.41 * duration
        level = (.007+.094*rng.random()**6)*min(1,onset*3.4)
        freq = rng.uniform(1700,5300)
        damp = rng.uniform(96,981)
        for j in range(round(.057*RATE)):
            i = round(onset*RATE) + j
            if i>=len(out): break
            t=j/RATE
            p=tau*t*freq*(.76+.06*exp(-413*t))
            out[i] += level*exp(-t*damp)*(.41*sin(p)+rng.uniform(-.91,.91))
    for delay, gain in [(.016,.14),(.081,.21),(.13,.14),(.197,.12)]:
        n = round(delay*RATE)
        for i in range(n,len(out)):out[i]+=out[i-n]*gain
    with wave.open(str(DIR/('phoenix_'+name+'.wav')),'wb') as w:
        w.setparams((1,2,RATE,0,'NONE',''))
        w.writeframes(array('h',(round(26107*tanh(v*2.7)*min(1,(len(out)-i)/(.48*RATE))) for i,v in enumerate(out))).tobytes())


if __name__ == '__main__':
    bake("flight",4.47,[(.03,.51),(.46,.79),(.62,.44),(1.32,1.),(1.45,.32),(3.25,.78)])
    bake("kindle",1.82,[(.0,.38),(.086,1.04),(.24,.54),(.71,.81)])
