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


# What the scenery's card is pressed into: one sheet of reliefs, four across (shaders/skins.gdshaderinc, PaperKit's skins), each 256 px
# with its own edges repeated round it so that neighbours do not bleed in. The first eight lie as SubCraft made them; the rest are put
# together below out of several of its reliefs, all for a tile of 2.4 m.
SKINS = [None, ("WoodPlanks", 1.3), ("Brick", 1.6), ("FishScalesLarge", 1.5), ("StoneBrickMedieval", 1.3), ("DeepPineBark", 1.3), ("SlateLayers", 1.9), ("CorrugatedMetal", 0.8)]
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


def tall(root, name, n, times=1):
    """How high one of SubCraft's reliefs stands, `times` of it to the tile, with a spread of 1."""
    h = np.asarray(relief(root / f"{name}_Normal.png", n if times == 1 else n * 2, 1.0), float)[..., 3] / 255
    if times > 1:
        h = np.asarray(Image.fromarray(np.tile(h, (times, times)).astype("f4")).resize((n, n), Image.BOX), float)
    return (h - h.mean()) / (h.std() + 1e-9)


def press(h, k=1.0, shade=0.0):
    """Slopes, shelter and height of any surface; `shade` is laid over the shelter (soot in a joint, a paler stone)."""
    n = h.shape[0]
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))
    steep = np.percentile(np.hypot(gx, gy), 97) + 1e-9
    cavity = 0.5 + (h - blur(h, n / 36)) / (np.std(h) * 5 + 1e-9) + shade
    return np.stack([np.clip(0.5 - gx / steep * 0.42 * k, 0, 1), np.clip(0.5 - gy / steep * 0.42 * k, 0, 1), np.clip(cavity, 0, 1), norm(h)], -1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blocks(root, n):
    """Big dressed stones, three courses to the tile, with hairline joints, chipped corners and a sandy grain."""
    grain, bed, pits = tall(root, "Concrete", n), tall(root, "SandstoneErosion", n), tall(root, "EggshellPitting", n)
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n
    rng = np.random.default_rng(6)
    h = np.zeros((n, n)); tone = np.zeros((n, n))
    rag = 0.0035 * blur(grain, 2.0) / blur(grain, 2.0).std()
    for r, cuts in enumerate(([0.06, 0.55], [0.30, 0.80], [0.0, 0.42, 0.72])):
        row = (y >= r / 3) & (y < (r + 1) / 3)
        up = np.minimum(y - r / 3, (r + 1) / 3 - y)
        for i, c in enumerate(cuts):
            wide = (cuts[(i + 1) % len(cuts)] - c) % 1.0
            u = (x - c) % 1.0
            on = row & (u < wide)
            edge = np.minimum(np.minimum(u, wide - u), up)
            corner = np.hypot(np.maximum(0.03 - np.minimum(u, wide - u), 0), np.maximum(0.03 - up, 0))
            h[on] = (smooth(0.003, 0.016, edge + rag - corner * 0.5) * 1.0 + rng.uniform(-0.12, 0.12))[on]
            tone[on] = rng.uniform(-0.07, 0.07)
    joint = 1 - smooth(0.0, 0.5, h)
    return press(h * 1.1 + 0.045 * grain + 0.055 * blur(bed, 1.0) + 0.03 * pits, 1.25, tone - 0.22 * joint)


def thatch(root, n):
    """Reed, three layers to the tile, each lying over the one below with a ragged, shaded edge."""
    straw = tall(root, "AnimalFurClumps", n) + 0.7 * np.roll(tall(root, "AnimalFurClumps", n, 2), 31, 1)
    comb = np.real(np.fft.ifft2(np.fft.fft2(np.random.default_rng(2).normal(size=(n, n))) * np.exp(-(np.fft.fftfreq(n)[:, None] * n / 5) ** 2) * (np.abs(np.fft.fftfreq(n)[None] * n) < 70)))
    comb /= comb.std()
    y = (np.mgrid[0:n, 0:n][0] + 0.5) / n
    drop = np.roll(comb, 40, 0)[n // 2][None] * 0.012 + 0.010 * np.sin(np.arange(n) / n * 2 * np.pi * 3)[None]
    t = (y * 3 + drop * 3) % 1.0      # 0 at the top of a layer, 1 at its cut end
    h = 1.1 * t ** 1.5 + 0.10 * straw + 0.14 * comb
    under = np.exp(-t / 0.10)
    return press(h, 1.15, 0.10 * t - 0.42 * under + 0.05 * comb)


def ice(root, n, k=0.9):
    """Clear ice: hair cracks through it and the faces of the crystals underneath."""
    crack = tall(root, "FrozenIceCracks", n); deep = blur(tall(root, "CrystalCluster", n), n / 90)
    line = np.clip(-crack, 0, 4)
    return press(0.55 * deep / deep.std() - 0.35 * line, k, 0.20 * smooth(0.8, 2.5, line))


def glacier(root, n=512):
    """For shaders/glacier.gdshader: the slopes of the faces inside old ice, the cracks through it (blue) and how deep one sees (alpha)."""
    crack = tall(root, "FrozenIceCracks", n); deep = blur(tall(root, "CrystalCluster", n), n / 110)
    q = press(deep, 0.9)
    return Image.fromarray((np.stack([q[..., 0], q[..., 1], smooth(0.9, 2.6, -crack), norm(deep)], -1) * 255).round().astype("uint8"), "RGBA")


def plaster(root, n):
    """Lime plaster: long strokes of the trowel, a little sand, hair cracks, and a skin of paint lifting here and there."""
    rng = np.random.default_rng(12)
    f = np.fft.fftfreq(n)
    wave = np.fft.fft2(rng.normal(size=(n, n)))
    stroke = np.real(np.fft.ifft2(wave * np.exp(-(f[:, None] * n / 9) ** 2 - (f[None] * n / 3.5) ** 2)))
    peel = tall(root, "PeelingPaint", n)
    where = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * np.exp(-(np.hypot(f[:, None], f[None]) * n / 3) ** 2)))
    loose = smooth(1.0, 1.9, where / where.std())
    crack = np.clip(-tall(root, "FrozenIceCracks", n), 0, 4)
    h = 0.9 * stroke / stroke.std() + 0.12 * tall(root, "EggshellPitting", n) + 0.9 * loose * peel - 0.10 * np.roll(crack, n // 3, 1)
    return press(h, 0.42, 0.0) * [1, 1, 0.55, 1] + [0, 0, 0.225, 0]


def skins(root):
    n = CELL - 2 * PAD
    trowel = blur(tall(root, "Concrete", n), 5)
    y, x = np.mgrid[0:n, 0:n] / n
    sag = np.sin(2 * np.pi * (x * 2 + 0.10 * np.sin(2 * np.pi * y))) + 0.5 * np.sin(2 * np.pi * (x * 5 + 0.3 + 0.08 * np.cos(2 * np.pi * y)))
    made = [      # in the order of PaperKit.BLOCKS and what follows it
        blocks(root, n),
        press(blur(tall(root, "SandstoneErosion", n), 1.2) * 0.8 + 0.5 * tall(root, "EggshellPitting", n) + 0.5 * trowel / trowel.std(), 0.55),
        press(tall(root, "GraniteGrain", n) + 0.3 * tall(root, "Concrete", n, 2), 0.5) * [1, 1, 0.7, 1] + [0, 0, 0.15, 0],
        ice(root, n),
        plaster(root, n),
        press(0.5 * tall(root, "FabricWeave", n) + 1.1 * sag, 0.8),
        thatch(root, n),
        press(blur(tall(root, "OrnateFiligree", n), 0.7), 1.2),
        press(tall(root, "BoneSurface", n), 0.8),
    ]
    rows = (len(SKINS) + len(made) + 3) // 4
    sheet = np.zeros((CELL * rows, CELL * 4, 4)); sheet[..., :3] = 0.5
    for k, pick in enumerate(SKINS + made):
        cell = card(n) if pick is None else pick if isinstance(pick, np.ndarray) else np.asarray(relief(root / f"{pick[0]}_Normal.png", n, pick[1]), float) / 255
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
    glacier(root).save(OUT / "relief_ice.png")
    worn(root).save(OUT / "worn.png")
    water().save(OUT / "relief_water.png")
