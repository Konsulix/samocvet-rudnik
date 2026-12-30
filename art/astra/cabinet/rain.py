"""Periodic sheet of water in glass coordinates. RG slopes of droplets,
B width of the wet track, A transverse profile. The water runs down these
tracks in cabinet_night.gdshader, independently on each pane.
"""
import numpy as np
from scipy import ndimage as nd
from surfaces import save


def rain():
    rng = np.random.default_rng(81571)
    size = 1024
    lens = np.zeros((size,size),np.float32)
    # Little beads cling to the glass. Large ones sag under their weight.
    for i in range(5150):
        x,y = rng.integers(0,size,2)
        r = 1.+rng.random()**3*3.01
        h = r*(1.+rng.uniform(0.,.16)*r)
        v,u = np.mgrid[-9:10,-6:7]
        t = v/h
        s = (u+v*rng.normal(0,.067))/r
        d = np.maximum(0.,1.-s*s*(1.-t*.426)-t*t)
        z = np.sqrt(d)*r*rng.uniform(.25,.87)
        ij = ((y+v)%size,(x+u)%size)
        lens[ij] = np.maximum(lens[ij],z)

    y,x = np.indices(lens.shape,dtype=np.float32)
    width = np.zeros_like(y)
    profile = np.zeros_like(y)
    def undulation(n):
        return nd.zoom(rng.normal(size=n),size/n,mode="grid-wrap",grid_mode=True)[:,None]

    for lane in range(26):
        # Keep a little clear water to either side of the main channel.
        pitch = size/26
        centre = (lane+rng.uniform(.35,.65))*pitch
        wander = 3.19*undulation(8)+1.33*undulation(27)+.44*undulation(97)
        r = np.clip(4.09+.59*undulation(16)+.48*undulation(103),2.,5.4)
        s = (x-centre-wander)/r
        inside = np.abs(s)<1.
        wet = np.clip(.71+.31*undulation(6)+.174*undulation(49),.17,1.)
        width = np.where(inside,(1.-s*s)*wet,width)
        profile = np.where(inside,s*np.sqrt(np.maximum(0.,1.-s*s)),profile)
    lens *= np.clip(1.-2.*width,.0,1.)
    lens = nd.gaussian_filter(lens,.45,mode="wrap")
    slopes = [.5+.36*(np.roll(lens,1,i)-np.roll(lens,-1,i)) for i in (1,0)]
    save("runnels",np.dstack((*slopes,width,.5+profile*.95)))


if __name__ == "__main__":
    rain()
