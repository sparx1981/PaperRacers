"""Packs SubCraft's relief maps for the game's surfaces.

    python3 tools/reliefs.py /path/to/subcraft

The normal maps are from SubCraft's starter pack (CC0). Each becomes assets/textures/relief_<name>.png:
red and green the slope of the surface, blue how sheltered a spot is, alpha its height, worked out from the slopes.
Also draws sheets.png: torn sheets of paper laid over one another, for the ground (red which sheet, green light and shade)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

PICK = {   # name in the game: (SubCraft's, size, strength)
    "litter": ("LeafLitter", 512, 1.6), "moss": ("MossClumps", 512, 0.8), "slate": ("SlateLayers", 512, 1.7), "strata": ("SandstoneErosion", 512, 1.0),
    "ripples": ("SandRipples", 512, 0.8), "crust": ("LavaCrust", 512, 1.1), "cracked": ("DryCrackedMud", 512, 1.3), "pebbles": ("RiverPebbles", 512, 1.0),
    "drift": ("SnowDrift", 512, 0.7), "planks": ("StylizedWoodPlanksCartoon", 512, 1.0), "setts": ("OldRoadSetts", 512, 1.0),
}
OUT = Path("assets/textures")


def blur(a, r):      # wraps round, like the tiles
    f = np.fft.fft2(a); n = a.shape[0]
    k = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None] ** 2
    return np.real(np.fft.ifft2(f * np.exp(-2 * np.pi ** 2 * r * r * k)))


def norm(a, clip=1.0):
    lo, hi = np.percentile(a, clip), np.percentile(a, 100 - clip)
    return np.clip((a - lo) / (hi - lo + 1e-9), 0, 1)


def relief(src, size, k):
    im = Image.open(src).convert("RGB").resize((size, size), Image.LANCZOS)
    n = np.asarray(im, float) / 127.5 - 1.0
    nx, ny, nz = n[..., 0], -n[..., 1], np.maximum(n[..., 2], 0.25)      # down the picture is +y here
    gx, gy = -nx / nz, -ny / nz
    fx, fy = np.fft.fftfreq(size)[None] * 2j * np.pi, np.fft.fftfreq(size)[:, None] * 2j * np.pi
    d = fx * np.conj(fx) + fy * np.conj(fy); d[0, 0] = 1
    h = np.fft.fft2(gx) * np.conj(fx) + np.fft.fft2(gy) * np.conj(fy); h[0, 0] = 0
    h = np.real(np.fft.ifft2(h / d))
    cavity = np.clip(0.5 + (h - blur(h, size / 40)) / (np.std(h) * 5 + 1e-9), 0, 1)
    g = np.stack([np.clip(nx * k, -1, 1) * 0.5 + 0.5, np.clip(ny * k, -1, 1) * 0.5 + 0.5, cavity, norm(h)], -1)
    return Image.fromarray((g * 255).round().astype("uint8"), "RGBA")


def sheets(n=1024):
    rng = np.random.default_rng(4)
    r = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None]) * n
    def field(lo, hi, p):
        spec = np.where((r >= lo) & (r < hi), np.maximum(r, 1.0) ** -p, 0) * np.exp(2j * np.pi * rng.random((n, n)))
        f = np.real(np.fft.ifft2(spec)); return f / f.std()
    h = field(1, 7, 1.0) + 0.13 * field(7, 40, 1.4) + 0.018 * field(40, 220, 1.0)      # broad shapes with a hand-torn edge
    cuts = [-1.05, -0.45, 0.1, 0.62, 1.2]
    which = np.zeros((n, n)); shade = np.full((n, n), 0.62)
    for k, c in enumerate(cuts):
        on = (h > c).astype(float)
        fall = blur(np.roll(on, (10, 7), (0, 1)), 5)      # the shadow it throws, down and to the right
        shade *= 1 - 0.42 * fall * (1 - on)
        torn = np.clip((h - c) / 0.045, 0, 1)
        shade = np.where(on > 0, 0.62 + 0.30 * (1 - torn) + 0.03 * ((k % 2) * 2 - 1), shade)      # a pale torn lip
        which = np.where(on > 0, (k + 1) / len(cuts), which)
    fibre = norm(field(60, 400, 0.4))
    g = np.stack([which, np.clip(shade + (fibre - 0.5) * 0.05, 0, 1), fibre], -1)
    return Image.fromarray((g * 255).round().astype("uint8"), "RGB")


if __name__ == "__main__":
    root = Path(sys.argv[1]) / "assets/starter-pack/textures"
    for name, (src, size, k) in PICK.items():
        relief(root / f"{src}_Normal.png", size, k).save(OUT / f"relief_{name}.png")
    sheets().save(OUT / "sheets.png")
