"""Original ceramic taps, the dry drag of a brush, and grit on lacquer."""
import random
from array import array
from pathlib import Path
from math import exp, sin, tau, tanh, pi
import wave

RATE = 32000
DIR = Path(__file__).resolve().parents[2] / "godot/assets/audio/astra"


def bake(name,duration,events,swipes):
    rng = random.Random(4407)
    out = [0.] * round(duration*RATE)
    for begin,gain,w in swipes:
        low = high = 0.
        for j in range(round(w*RATE)):
            t=j/RATE
            i=j+round(begin*RATE)
            if i>=len(out): break
            v = rng.uniform(-1,1)
            low += .061*(v-low)
            high += .471*(v-high)
            e = sin(pi*t/w)**.79
            out[i]+=gain*e*(high-low)*(.8+.24*sin(t*26.3)+.21*sin(t*183.6))
    for onset,weight,speed in events:
        # Inharmonic bending modes of fired stoneware.
        for freq,loss,gain in [(798,8,.27),(1171,3.8,.29),(1709,6.8,.29),(2973,11,.16),(4369,9.7,.1),(6521,15,.08)]:
            p = rng.random()*tau
            off=round(onset*RATE)
            for i in range(off,min(off+round(1.49*RATE),len(out))):
                t = (i-off)/RATE
                impulse = sin(t*tau*speed*freq+p+.062*exp(-16*t)*sin(t*369))
                out[i]+=weight*gain*impulse*(1-exp(-1680*t))*exp(-loss*t)
    for _ in range(round(duration*36)):
        off=rng.randrange(0,len(out)-100)
        amp=.029*rng.random()
        for i in range(100):
            out[off+i]+=amp*rng.uniform(-1,1)*exp(-i*.042)
    for lag,gain in [(.038,.1),(.141,.08),(.175,.07),(.247,.062)]:
        n = round(lag*RATE)
        for i in range(n,len(out)):out[i]+=out[i-n]*gain
    with wave.open(str(DIR/('kintsugi_'+name+'.wav')),'wb') as w:
        w.setparams((1,2,RATE,0,'NONE',''))
        w.writeframes(array('h',(round(26380*tanh(v*2.12)*min(1,(len(out)-i)/(.15*RATE))) for i,v in enumerate(out))).tobytes())


if __name__ == '__main__':
    bake("brush",3.41,[(.013,.48,.83),(.061,.32,.82),(2.83,.24,1.08)],[(.21,.22,.59),(.87,.16,.76),(1.72,.24,.89)])
    bake("ring",1.58,[(.009,.61,.97),(.048,.22,.95)],[(.11,.15,.65)])
