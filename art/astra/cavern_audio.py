"""Render original short, non-musical Foley cues, reproducibly."""
from array import array
from math import sin, exp, tau, pi, tanh
from pathlib import Path
import random
import wave
import sys

ROOT = Path(__file__).resolve().parents[2] / "godot/assets/audio/astra"
RATE = 32000


def render(effect, name, seconds, events):
    rng = random.Random(971)
    track = [0.] * round(seconds * RATE)
    for begin, duration, gain, freq, sweep, grit, trem in events:
        start = round(begin * RATE)
        slow = fast = phase = 0.
        for j in range(min(round(duration * RATE), len(track) - start)):
            t = j / RATE
            u = t / duration
            v = rng.uniform(-1, 1)
            slow += .024 * (v - slow)
            fast += .28 * (v - fast)
            phase += tau / RATE * (freq + sweep * u + freq * .018 * sin(t*31))
            air = (fast - slow) * 1.8 if freq > 300 else slow * 5.
            wavelet = sin(phase + .16*sin(phase*2.013)) + .29*sin(phase*2.68)
            env = sin(pi*u)**1.4 if sweep else min(1.,t*570.) * exp(-6*u)
            track[start+j] += gain*env*((1.-grit)*wavelet+grit*air)*(.82+.18*sin(t*trem))
    peak = max(map(abs,track))
    samples = array('h', (int(29200*tanh(x*1.35/peak)) for x in track))
    with wave.open(str(ROOT / (effect+'_'+name+'.wav')), 'wb') as wav:
        wav.setparams((1,2,RATE,0,'NONE',''))
        wav.writeframes(samples.tobytes())


if __name__ == '__main__':
    kind = sys.argv[1]
    if kind == 'den':
        render(kind,'breath',2.45,[(0,2.38,.8,86,-42,.81,68),(.18,1.87,.42,130,-61,.62,81),
               (.02,1.2,.12,451,-165,.95,43)])
        render(kind,'rake',1.67,[(0,1.27,.91,127,-68,.65,95)]+
               [(.12+i*.048,.5,.49,845-65*i,-364,.91,51) for i in range(4)]
               +[(.28+i*.091,1.04,.28,240+31*i,0,.68,25) for i in range(4)])
    if kind == 'fluor':
        render(kind,'lamp',2.74,[(.06,2.61,.53,402,360,.68,21),(.25,2.16,.64,186,59,.63,39),
               (.3,1.79,.15,1130,-117,.39,11),(.02,.18,.43,3680,0,.84,30)])
        render(kind,'flash',1.51,[(0,.33,.54,1558,0,.82,35),(.042,.77,.44,644,572,.71,16),
               (.034,1.35,.27,1122,0,.22,31),(.039,1.42,.19,1129,0,.16,41)])
    if kind == 'heart':
        render(kind,'pulse',1.13,[(0,.51,.73,109,-62,.27,23),(.25,.49,.59,142,-77,.37,31),
               (.05,.86,.27,244,-89,.85,19),(.03,.44,.27,570,-275,.92,12)])
        render(kind,'nova',2.05,[(0,.92,.57,173,-98,.72,43),(.05,1.93,.16,894,0,.17,12),
               (.06,1.34,.32,487,144,.89,41),(.2,1.76,.21,1160,0,.23,41)])
