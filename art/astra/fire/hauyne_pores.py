"""A seamless volcanic fracture field. RG stores local slope, B ambient
occlusion of cracks, A occlusion of vesicles. No source artwork.
"""
from hauyne_fields import np, Image, DEST, N, rng, u, v, noise, fbm, mask


def crack_network(scale, x, y):
    sites = rng.uniform(.14, .86, (scale, scale, 2)).astype("f")
    X, Y = x*scale, y*scale
    i, j = np.floor(X).astype(int), np.floor(Y).astype(int)
    a = np.full_like(u, 1e4)
    b = a.copy()
    for across in (-1, 0, 1):
        for along in (-1, 0, 1):
            p, q = i+across, j+along
            shift = sites[q % scale, p % scale]
            r = (p+shift[..., 0]-X)**2 + (q+shift[..., 1]-Y)**2
            b = np.minimum(b, np.maximum(a, r))
            a = np.minimum(a, r)
    return (np.sqrt(b)-np.sqrt(a))/scale


def pores():
    drift = fbm(4, 7, .54)
    tooth = fbm(23, 5, .61)
    age = fbm(6, 7, .55)
    warp_x = u + .008*drift+.0012*tooth
    warp_y = v + .011*age+.001*fbm(38, 4, .55)
    cut = crack_network(5, warp_x, warp_y)
    tiny = crack_network(13, warp_x+.031*age, warp_y)
    fault = mask((.0044-cut)*371)*mask(.53+drift*.61+tooth*.29)
    cracks = mask((.0028-tiny)*463)*mask(.32+age*.64)
    dark = .89*fault+.60*cracks
    creases = np.exp(-cut*132)*mask(.6+.2*drift)
    height = -1.3*fault-.63*cracks-.71*creases+.075*tooth+.12*noise(367)
    pits = np.zeros_like(u)
    lip = np.zeros_like(u)
    for k in range(1250):
        x, y = rng.integers(N, size=2)
        r = 1.32+rng.random()**3.6 * (25 if k<164 else 10)
        if age[y, x] < -.75 and r > 6:
            continue
        for w in range(1 + int(r*.21)):
            size = r if not w else r*rng.uniform(.15, .41)
            x0 = x if not w else x+int(r*rng.normal(0, 1.32))
            y0 = y if not w else y+int(r*rng.normal(0, 1.18))
            i = np.arange(-int(size*1.52)-3, int(size*1.52)+4)
            m = np.ix_((y0+i) % N, (x0+i) % N)
            a, b = np.meshgrid(i/size, i/size)
            angle = rng.uniform(-np.pi, np.pi)
            s = (a*np.cos(angle)-b*np.sin(angle))*rng.uniform(.89, 1.38)
            t = (a*np.sin(angle)+b*np.cos(angle))*rng.uniform(1.0, 1.91)
            d = np.hypot(s, t) + tooth[m]*.13+age[m]*.06
            d += .083*np.sin(5.3*s-4*t) + .064*np.sin(9*t+2.7*s)
            pit = mask((1-d)*4.7) * rng.uniform(.68, 1.0)
            pits[m] = np.maximum(pits[m], pit)
            lip[m] = np.maximum(lip[m], np.exp(-((d-1.11)*6)**2)*.27)
    height += .93*lip - 1.12*pits
    gx, gy = [np.roll(height, -1, ax)-np.roll(height, 1, ax) for ax in (1, 0)]
    channels = (.5-.39*gx, .5-.39*gy, .89-.81*dark-.16*creases, .79-.78*pits+lip)
    data = np.stack(channels, axis=2)
    Image.fromarray(np.rint(255*data.clip(0, 1)).astype("uint8")).save(DEST/"hauyne_pores.png")


if __name__ == "__main__":
    pores()
