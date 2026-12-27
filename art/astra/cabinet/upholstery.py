"""Two finishes in one small, periodic data texture.
RGB = hide (wear and slopes), A = cloth (warp, weft and the nap of wool).
"""
import numpy as np
from scipy.spatial import cKDTree
from surfaces import blur, noise, slopes, std, save


def upholstery():
    side = 512
    shape = (side, side)
    rng = np.random.default_rng(411)
    y, x = np.indices(shape, dtype=np.float32)
    def field(n):
        return std(noise(n, n, shape))

    def crease(n, strength, blur_px):
        points = rng.uniform(0, side, (n, 2))
        tree = cKDTree(points, boxsize=side)
        u = x + strength * (field(11) + .23 * field(47))
        v = y + strength * (field(11) + .23 * field(47))
        d, _ = tree.query(np.dstack((u, v)) % side, k=2)
        return np.exp(-np.square((d[:,:,1]-d[:,:,0])/blur_px))

    fine = std(crease(6533, 1.71, 1.32))
    wrinkles = std(crease(412, 4.27, 1.59))
    nap = field(167)
    polish = std(.77*field(17) + .46*field(53) + .26*field(103))
    crumple = std(.97*field(8) + .63*noise(35, 7, shape))
    leather = slopes(.046*polish + .048*nap - .047*fine - .036*wrinkles + .053*crumple,
                      .049*nap - .131*fine - .086*wrinkles + .286*crumple + .184*polish)
    # Threads bend around flecks of thicker yarn. Broader streaks survive
    # downsampling all the way to the face of a three-inch ring cushion.
    u = x + .784*field(17) + .35*field(41)
    v = y + .95*field(11) + .227*field(61)
    warp = np.sin(u*(2*np.pi*87/side))
    weft = np.sin(v*(2*np.pi*83/side))
    twill = np.sin((u-v)*(2*np.pi*32/side))
    thread = .076*warp + .068*weft + .067*twill + .058*warp*weft
    wool = .5 + thread + .063*field(193) + .044*blur(field(49),.8)
    wool += .025*noise(37, 17, shape) + .032*noise(7, 91, shape)
    save("nap", np.dstack((leather, wool)))


if __name__ == "__main__":
    upholstery()
