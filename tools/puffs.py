"""Makes the soft dust and smoke: assets/textures/puffs.png, one puff churning round a loop of 16 pictures (4 x 4), and the
same clouds for the title picture (tools/title_dust.py). Each is a real lump of thin and thick air with light sent through it
from the upper right, so it is bright on one side and shaded on the other.
    python3 tools/puffs.py
Red is how much light reaches that part, alpha is how thick it is."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parent.parent / "assets" / "textures" / "puffs.png"


def lumps(rng, shape, cells, octaves=4):
    """Cloudy noise from 0 to 1 that fills a block of the given shape; `cells` is how many lumps across its first side."""
    total, weight, amp = np.zeros(shape, np.float32), 0.0, 1.0
    across = np.meshgrid(*[np.linspace(-0.5, 0.5, s, dtype=np.float32) * s / shape[0] for s in shape], indexing="ij")
    for _ in range(octaves):
        size = int(cells * 2.0) + 6
        coarse = rng.random((size, size, size)).astype(np.float32)
        spin = np.linalg.qr(rng.normal(size=(3, 3)))[0]      # each layer turned its own way, so no grid shows
        at = [sum(float(spin[i, j]) * across[j] for j in range(3)) * cells + size * 0.5 for i in range(3)]
        # billows: folded noise is round on top and creased between, like smoke
        total += amp * np.abs(ndimage.map_coordinates(coarse, at, order=2, mode="wrap") * 2.0 - 1.0)
        weight += amp
        amp *= 0.55
        cells *= 2.05
    return total / weight


def look(density, sun=(-0.62, 0.62, -0.48), thick=0.09, dark=0.075, steps=26, stride=2.4):
    """Light a block of density (down, across, away) and look at it from the front: (light, alpha)."""
    shade = np.zeros_like(density)
    for k in range(1, steps + 1):
        off = [-s * stride * k for s in sun]
        shade += ndimage.shift(density, off, order=0, mode="constant") * stride
    light = np.exp(-shade * dark) * 0.82 + 0.18 * np.exp(-shade * dark * 0.25)
    a = 1.0 - np.exp(-density * thick)
    seen = np.ones(density.shape[:2], np.float32)
    out = np.zeros_like(seen)
    for z in range(density.shape[2]):
        out += seen * a[:, :, z] * light[:, :, z]
        seen = seen * (1.0 - a[:, :, z])
    alpha = 1.0 - seen
    return out / np.maximum(alpha, 1e-4), alpha


def puff_loop(frames=16, px=128):
    rng = np.random.default_rng(11)
    n = px
    shape = (n, n, n // 2)
    fields = [lumps(rng, shape, 6.0) for _ in range(4)]
    y, x, z = np.meshgrid(*[np.linspace(-1, 1, s, dtype=np.float32) for s in shape], indexing="ij")
    far = np.sqrt(x * x + y * y + z * z)
    balls = [(rng.uniform(0, 2 * np.pi), rng.uniform(0.26, 0.42), rng.uniform(-0.4, 0.4), rng.uniform(0.30, 0.42), rng.choice([-1, 1])) for _ in range(9)]
    cells = []
    for k in range(frames):
        turn = 2 * np.pi * k / frames
        # each ball of dust swells and shrinks in its own time as the whole churns
        body = 0.46 - far
        for i, (a, out, deep, r, way) in enumerate(balls):
            swell = r * (1.0 + 0.16 * np.sin(turn + i * 2.4))
            b = a + 0.22 * way * np.sin(turn + i * 1.7)
            body = np.maximum(body, swell - np.sqrt((x - np.cos(b) * out) ** 2 + (y - np.sin(b) * out) ** 2 + (z - deep) ** 2))
        w = [0.5 + 0.5 * np.cos(turn - i * np.pi / 2) for i in range(4)]
        noise = sum(f * v for f, v in zip(fields, w)) / np.sqrt(sum(v * v for v in w))
        noise = (noise - noise.mean()) / noise.std()
        d = np.clip((body + noise * 0.062) * 4.2, 0, 1) ** 1.3
        d *= np.clip((0.97 - far) * 6.0, 0, 1)
        cells.append(look(d, thick=0.15, dark=0.17))
    return cells


def main():
    cells = puff_loop()
    px = cells[0][0].shape[0]
    sheet = np.zeros((px * 4, px * 4, 2), np.float32)
    for k, (light, alpha) in enumerate(cells):
        r, c = divmod(k, 4)
        sheet[r * px:(r + 1) * px, c * px:(c + 1) * px, 0] = light
        sheet[r * px:(r + 1) * px, c * px:(c + 1) * px, 1] = alpha
    lit = sheet[..., 0][sheet[..., 1] > 0.3]
    lo, hi = np.percentile(lit, 2), np.percentile(lit, 98)
    sheet[..., 0] = np.clip((sheet[..., 0] - lo) / (hi - lo), 0, 1)
    sheet[..., 0][sheet[..., 1] < 0.01] = 0.7      # no dark rim where nothing is
    Image.fromarray((sheet * 255).astype(np.uint8), "LA").save(OUT, optimize=True)


if __name__ == "__main__":
    main()
