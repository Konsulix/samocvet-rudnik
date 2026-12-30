"""Bake periodic material data for volcanic glass. Requires numpy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[4] / "godot/assets/astra"
N = 1024
rng = np.random.default_rng(1167084)
freq = np.fft.fftfreq(N) * N
f2 = np.square(freq)[:, None] + np.square(freq[:N//2+1])[None, :]


def field(base, decay, high):
    octaves = np.fft.rfft2(rng.standard_normal((N, N)))
    octaves *= (base**2 + f2)**(-0.5 * decay) * np.exp(-f2/high**2)
    a = np.fft.irfft2(octaves)
    return (a - a.mean()) / a.std()


def sample(a, x, y):
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    tx, ty = x - ix, y - iy
    return ((1 - ty) * ((1 - tx)*a[iy % N, ix % N] + tx*a[iy % N, (ix+1) % N])
            + ty * ((1 - tx)*a[(iy+1) % N, ix % N] + tx*a[(iy+1) % N, (ix+1) % N]))


def save(name, *channels):
    data = np.clip(np.round(255 * np.stack(channels, axis=2)), 0, 255)
    Image.fromarray(data.astype('uint8')).save(OUT / (name + ".png"))


def glass():
    y, x = np.indices((N, N))
    slow = field(3, 2.15, 58)
    waves = field(4.5, 1.65, 53)
    flow = sample(field(5, 1.5, 182), x + 47*slow, y + 29*waves)
    grain = field(48, 1.12, 405)
    dust = rng.standard_normal((N,N))
    satin = field(16, 1.43, 268)
    pits = np.zeros_like(grain)
    # A broken rim around a pit catches the light on only one side.
    for _ in range(7400):
        px, py = rng.integers(0,N,size=2)
        r = 0.43 + 3.8*rng.random()**9
        if r > 1.45 and slow[py,px] < 0.3:
            continue
        a = rng.uniform(-np.pi,np.pi)
        extent = int(3*r+1)
        v, u = np.mgrid[-extent:extent+1,-extent:extent+1]/r
        p = u*np.cos(a)+v*np.sin(a)
        q = (v*np.cos(a)-u*np.sin(a))*rng.uniform(1,2.4)
        d = np.sqrt(p*p+q*q)
        ridge = np.exp(-5*(d-1)**2)
        pits[(py+np.round(v*r)).astype(int)%N,(px+np.round(u*r)).astype(int)%N] += (
            ridge * (0.32 + q*0.52) - np.exp(-2*d*d))
    save("obsidian_melt", 0.5+0.192*slow+0.053*waves,
         0.5+0.14*flow+0.055*satin, 0.5+0.154*satin+0.08*grain,
         0.5+0.044*grain+0.041*dust+0.58*pits)


def spherulites():
    # Distance into bundles of radial cristobalite needles, and their
    # diffuse response. Keep connected fans instead of regular stars.
    n = field(23, 1.33, 310)
    m = field(14, 1.72, 179)
    grain = field(108, 1.03, 481)
    depth, response = np.zeros_like(n), np.zeros_like(m)
    for i in range(231):
        x, y = rng.integers(0,N,size=2)
        if m[y,x] < -0.47:
            continue
        scale = 3.5+43*rng.random()**3.6
        for j in range(1+int(scale//12)):
            r = scale if j==0 else scale*rng.uniform(0.17,0.77)
            a = rng.uniform(0,np.pi*2)
            px = x if j==0 else x+int(np.cos(a)*scale)
            py = y if j==0 else y+int(np.sin(a)*scale)
            lim = int(np.ceil(r*1.72))
            v, u = np.mgrid[-lim:lim+1, -lim:lim+1]
            loc = (py+v)%N,(px+u)%N
            u = u/r+0.041*n[loc]
            v = v/r+0.09*m[loc]+0.02*grain[loc]
            d = np.sqrt(u*u+v*v)
            theta = np.arctan2(v,u)
            arm = np.zeros_like(d)
            for k, s in [(6,0.129),(17,0.117),(54,0.081),(128,0.053)]:
                # Periodic angular noise, linearly interpolated.
                t = (theta/np.pi*0.5 % 1)*k
                ix = np.floor(t).astype(int)
                ring = rng.standard_normal(k)
                arm += s*(ring[ix%k]*(1-t+ix)+ring[(ix+1)%k]*(t-ix))
            shell = 0.91+arm+0.057*grain[loc]
            h = np.sqrt(np.clip(shell*shell-d*d,0,1))
            value = (0.62+0.59*arm+0.11*n[loc]+0.097*grain[loc]
                     -0.36*np.exp(-46*d*d)+0.077*np.sin(d*12+a))
            response[loc] = np.where(h>depth[loc],value,response[loc])
            depth[loc] = np.maximum(depth[loc],h)
    return depth, response


def deposits():
    global rng
    rng = np.random.default_rng(8149)
    y, x = np.indices((N,N))
    low, slow = field(2.4,2.01,27), field(3.2,2.4,45)
    vx = x + 51*slow
    vy = y + 34*low + 12*field(12,1.98,53)
    # Integrate a few short advection steps to fold the iron-rich melt.
    for _ in range(5):
        dvx = sample(low,vx,vy)
        dvy = sample(slow,vx,vy)
        vx += 13*dvx
        vy += 14*dvy
    stain = sample(field(5.1,1.81,122),vx,vy)
    fiber = sample(field(14,1.64,163),x,9*y+6*slow)
    bronze = field(25,1.22,249)
    grit = rng.standard_normal((N,N))
    depth, light = spherulites()
    save("obsidian_deposits",depth,light,0.49+0.18*stain+0.063*low+0.034*bronze,
         0.5+0.107*fiber+0.07*bronze+0.146*grit)


if __name__ == "__main__":
    glass()
    deposits()
