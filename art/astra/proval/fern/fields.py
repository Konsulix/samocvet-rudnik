"""Two periodic *data* maps. Rebuild with Python, numpy and Pillow, before --import.
RG = slope, B = deposit / oxidation, A = granular relief. No fern silhouette is baked.
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[4] / "godot/assets/astra"
N = 1024
rand = np.random.default_rng(515113)
y, x = np.indices((N, N), dtype=np.float32)


def noise(scale, cross=1., angle=0.):
    """Periodic, with optional preferred growth direction."""
    v = np.fft.fftfreq(N)[:, None] * scale
    u = np.fft.rfftfreq(N)[None, :] * scale
    a = u*np.cos(angle) - v*np.sin(angle)
    b = v*np.cos(angle) + u*np.sin(angle)
    raw = np.fft.rfft2(rand.normal(size=x.shape))
    d = np.fft.irfft2(raw * np.exp(-2*(a*a + b*b*cross*cross)))
    return ((d - d.mean()) / d.std()).astype(np.float32)


def grain():
    return (noise(185) + noise(82)*.62 + noise(38)*.43 + noise(16)*.30
            + noise(8)*.21 + noise(4)*.16 + noise(1.7)*.14)


def cells(n, stretch, wander):
    # Broken facets. Keep two distances for slender grain boundaries and
    # a constant tilt per grain for the specular response on a turn.
    xx = ((x+wander)*n/N) % n
    k = round(n/stretch)
    yy = ((y+np.rot90(wander))*k/N) % k
    ix, iy = xx.astype(int), yy.astype(int)
    seeds = rand.uniform(.04, .96, (k, n, 2)).astype(np.float32)
    values = rand.normal(size=(k, n, 3)).astype(np.float32)
    first, second = np.ones_like(x)*50, np.ones_like(x)*50
    field = np.zeros((*x.shape, 3), dtype=np.float32)
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            xx0, yy0 = (ix+i) % n, (iy+j) % k
            u, v = seeds[yy0, xx0].transpose(2, 0, 1)
            u = abs(xx - ix - i - u)
            v = abs(yy - iy - j - v)
            d = .68*(u*u+v*v) + .32*np.maximum(u,v)**2
            mask = d < first
            second = np.minimum(second, np.maximum(first, d))
            first = np.minimum(first, d)
            field[mask] = values[yy0[mask],xx0[mask]]
    return (np.sqrt(second)-np.sqrt(first)).astype(np.float32), *field.transpose(2,0,1)


def slope(h):
    return [(np.roll(h, -1, a) - np.roll(h, 1, a))*.5 for a in (1, 0)]


def save(name, dx, dy, oxide, value):
    data = np.stack((.5+.482*np.tanh(dx), .5+.482*np.tanh(dy),
                     .5+.486*np.tanh(oxide), .5+.486*np.tanh(value)), -1)
    Image.fromarray(np.rint(data*255).astype('uint8')).save(OUT / ('fern_'+name+'.png'))


def split():
    # A slate lamina fails a step at a time. Fine sputter and large oxide
    # blooms follow the faults, with quieter regions of intact fine silt.
    dust = noise(2)
    flakes = noise(12, 2.8, .38)
    folds = noise(245, .5, -.45)+.46*noise(91, .53, -.43)+.19*flakes+.04*dust
    oxide = grain()
    rough = .42+.36*np.tanh(oxide*.94)
    d, slab, _, _ = cells(7, 1.4, noise(47)*3.1 + noise(14)*1.25 + .41*dust)
    seam = np.exp(-d*44)*np.clip(.65+noise(60)*.55,0,1)
    steps = np.tanh(np.sin(folds*5.2)*4.2)
    bedding = noise(5, 6, .39)
    h = (noise(98)*1.65 + slab*.94 + folds + steps*.38
         + rough*(noise(32)*1.5+flakes*.84+bedding*.6)
         + .17*bedding + dust*.17 - 2.7*seam)
    dx, dy = slope(h)
    tone = (.18*slab + .21*steps + .17*dust + .09*bedding
            + rough*(.36*flakes+.33*bedding+.19*dust) - 2.1*seam)
    save('silt', dx*1.65, dy*1.65, oxide*.71+.31*folds+.53*seam, tone)


def film():
    # Co-oriented metal plates, punctured and then partially replaced again.
    dust = noise(2)
    roll = grain()
    stain = grain()
    d, a, b, grade = cells(87, 1.22, noise(32)*3 + .28*dust)
    big, u, v, coat = cells(24, .61, noise(73)*8 + .95*noise(8))
    pits = np.clip(-1.28 - noise(6) + .34*stain + .28*dust, 0, 1)
    fracture = np.exp(-big*37)*np.clip(.66+roll*.48, 0, 1)
    dust_line = np.exp(-d*19)
    fibre = noise(3, 5, 1.11)
    dx, dy = slope(roll*1.74 + fibre*.26 - pits*.73 - 1.47*fracture)
    scatter = .34 + .22*np.tanh(stain)
    tone = (.36*grade + .29*coat + .25*dust + .13*fibre
            - 1.45*pits - 1.36*fracture - .4*dust_line)
    save('film', dx+.36*u+a*scatter, dy+.36*v+b*scatter,
         .59*stain+.19*grade+.15*coat+.25*roll+.43*fracture, tone)


if __name__ == "__main__":
    split()
    film()
