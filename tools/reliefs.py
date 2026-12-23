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


# What the scenery's card is pressed into: one sheet of eight reliefs (shaders/card.gdshader, PaperKit's skins), each 256 px with
# its own edges repeated round it so that neighbours do not bleed in.
SKINS = [None, ("WoodPlanks", 1.3), ("Brick", 1.6), ("FishScalesLarge", 1.5), ("StylizedCartoonStone", 1.1), ("TreeBark", 1.4), ("SlateLayers", 1.9), ("CorrugatedMetal", 0.8)]
CELL, PAD = 256, 24


def water(n=512):
    """relief_water.png: red and green the slope of small waves, blue torn foam (how deep a cut reaches it), alpha the waves' height."""
    rng = np.random.default_rng(9)
    fx, fy = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)
    r = np.hypot(fx, fy)
    lean = 0.35 + np.abs(np.cos(np.arctan2(fy, fx) - 1.1)) ** 2      # most crests lie across the wind
    spec = np.where((r > 2.5) & (r < 30), np.maximum(r, 1) ** -2.1, 0) * lean * np.exp(2j * np.pi * rng.random((n, n)))
    h = np.real(np.fft.ifft2(spec)); h /= h.std()
    h = np.sign(h) * 0.0 + 1.0 - np.abs(np.tanh(h * 0.55)) * 1.25      # folded like paper: sharp crests, round troughs
    h = blur(h, 1.1)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 9; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 9
    # Foam: the walls between soap cells, thick and thin, with ragged edges.
    pts = rng.random((70, 2)) * n
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.full((2, n, n), 1e9)
    warp = np.where((r > 3) & (r < 30), np.maximum(r, 1) ** -1.2, 0)
    wx, wy = (np.real(np.fft.ifft2(warp * np.exp(2j * np.pi * rng.random((n, n))))) for _ in range(2))
    xx = xx + wx / wx.std() * 7; yy = yy + wy / wy.std() * 7
    for x, y in pts:
        q = np.hypot((xx - x + n / 2) % n - n / 2, (yy - y + n / 2) % n - n / 2)
        d[1] = np.where(q < d[0], d[0], np.minimum(d[1], q)); d[0] = np.minimum(d[0], q)
    rag = np.where((r > 20) & (r < 120), np.maximum(r, 1) ** -0.8, 0)
    rag = np.real(np.fft.ifft2(rag * np.exp(2j * np.pi * rng.random((n, n))))); rag /= rag.std()
    foam = np.clip(1.0 - (d[1] - d[0]) / 30.0 + rag * 0.05, 0, 1)
    g = np.stack([np.clip(-gx, -1, 1) * 0.5 + 0.5, np.clip(-gy, -1, 1) * 0.5 + 0.5, foam, norm(h)], -1)
    return Image.fromarray((g * 255).round().astype("uint8"), "RGBA")


def card(n):
    """Thick board: the flutes inside showing faintly through, and the creases it was folded along."""
    y, x = np.mgrid[0:n, 0:n] / n
    h = 0.0042 * np.cos(2 * np.pi * 22 * x)
    rng = np.random.default_rng(9)
    for _ in range(7):      # creases run straight across the tile and meet themselves on the other side
        i, j = [(1, 2), (2, -1), (1, -1), (0, 1), (1, 1), (3, 1), (1, -3)][_]
        d = np.abs((x * i + y * j + rng.random()) % 1.0 - 0.5) / np.hypot(i, j)
        h += rng.choice([-1, 1]) * 0.012 * np.exp(-(d / 0.022) ** 1.2) + rng.normal() * 0.02 * np.abs(d)
    r = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None]) * n
    spec = np.where((r > 40) & (r < 128), 1.0 / np.maximum(r, 1), 0) * np.exp(2j * np.pi * rng.random((n, n)))
    fibre = np.real(np.fft.ifft2(spec)); fibre /= fibre.std()
    h += fibre * 0.0004
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * n / 2
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * n / 2
    cav = np.clip(0.5 + (h - blur(h, n / 30)) * 16 + fibre * 0.035, 0, 1)
    return np.stack([np.clip(0.5 - gx * 0.30, 0, 1), np.clip(0.5 - gy * 0.30, 0, 1), cav, norm(h)], -1)


def skins(root):
    n = CELL - 2 * PAD
    sheet = np.zeros((CELL * 2, CELL * 4, 4))
    for k, pick in enumerate(SKINS):
        cell = card(n) if pick is None else np.asarray(relief(root / f"{pick[0]}_Normal.png", n, pick[1]), float) / 255
        r, c = divmod(k, 4)
        sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = np.pad(cell, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="wrap")
    return Image.fromarray((sheet * 255).round().astype("uint8"), "RGBA")


def worn(root, n=512):
    """worn.png, for old machines: red where the paint lets go first, green scratches and pits, blue runs of rust and rain down
    the side, alpha the shade of plates and rivets. Six of SubCraft's reliefs in one picture."""
    def h(name, k=1.0):
        return np.asarray(relief(root / f"{name}_Normal.png", n, k), float) / 255
    rank = lambda a: (np.argsort(np.argsort(a.ravel())) / a.size).reshape(a.shape)
    peel, scratch, pit, run, plate, seam = (h(q) for q in ("PeelingPaint", "ScratchedPaintedMetal", "RustPitting", "WaterStreakStains", "RivetedPanels", "HammeredMetal"))
    rng = np.random.default_rng(3)
    r = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None]) * n
    grit = np.real(np.fft.ifft2(np.where((r > 6) & (r < 90), np.maximum(r, 1) ** -1.0, 0) * np.exp(2j * np.pi * rng.random((n, n))))); grit /= grit.std()
    flake = rank(-scratch[..., 3] * 1.0 - 0.45 * np.roll(peel[..., 3], n // 3, 0) - 0.25 * pit[..., 2] + 0.10 * grit)
    marks = np.clip(0.5 + (scratch[..., 2] - 0.5) * 1.3 + (pit[..., 2] - 0.5) * 0.55 + (seam[..., 2] - 0.5) * 0.35, 0, 1)
    runs = norm(-run[..., 3] + 0.25 * grit * 0.2, 2.0) ** 1.6
    # Plates two to the tile, lit from the upper left.
    p = np.asarray(relief(root / "RivetedPanels_Normal.png", n * 2, 1.6).crop((0, 0, n, n)), float) / 255
    plates = np.clip(0.5 + (p[..., 2] - 0.5) * 1.1 + (0.5 - p[..., 0]) * 0.5 + (0.5 - p[..., 1]) * 0.5, 0, 1)
    return Image.fromarray((np.stack([flake, marks, runs, plates], -1) * 255).round().astype("uint8"), "RGBA")


if __name__ == "__main__":
    root = Path(sys.argv[1]) / "assets/starter-pack/textures"
    for name, (src, size, k) in PICK.items():
        relief(root / f"{src}_Normal.png", size, k).save(OUT / f"relief_{name}.png")
    sheets().save(OUT / "sheets.png")
    skins(root).save(OUT / "skins.png")
    worn(root).save(OUT / "worn.png")
    water().save(OUT / "relief_water.png")
