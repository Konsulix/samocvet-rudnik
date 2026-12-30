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
    if kind == 'levitation':
        render(kind,'rise',3.3,[(0,3.2,.65,95,72,.72,18),(.26,2.4,.28,310,180,.7,29)]
               + [(.4+i*.176,1.3,.14,930+i*46,0,.17,34) for i in range(9)])
        render(kind,'release',1.8,[(0,.89,.53,160,-80,.68,31),(.008,.94,.33,1431,0,.14,47),
               (.065,1.68,.22,719,0,.28,24),(.22,.91,.2,260,165,.85,19)])
