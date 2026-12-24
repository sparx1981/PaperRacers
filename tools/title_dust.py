"""Changes the bare title art (title_clean.jpg) into tools/title_base.jpg, which title_art.py puts the lettering on:
the far white car drives the same way round as the rest (title_car.png is one of our own cars seen from behind), and the folded
lumps of dust behind the wheels become soft clouds made as in puffs.py.
    python3 tools/title_dust.py && python3 tools/title_art.py
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
from puffs import look, lumps

HERE = Path(__file__).resolve().parent
LIGHT, SHADE = np.array([252, 236, 205.0]), np.array([176, 134, 92.0])

# The old lumps, to be painted out, and the cars that stand in front of the clouds.
LUMPS = [
    [(1424, 432), (1428, 418), (1444, 398), (1462, 392), (1488, 408), (1502, 424), (1502, 456), (1470, 462), (1442, 470), (1412, 462)],
    [(1600, 596), (1604, 576), (1636, 562), (1650, 524), (1670, 524), (1686, 550), (1688, 592), (1664, 596), (1640, 594), (1606, 600)],
    [(1692, 602), (1700, 580), (1716, 578), (1722, 594), (1708, 604)],
    [(1694, 466), (1706, 440), (1722, 414), (1760, 402), (1776, 398), (1808, 374), (1858, 380), (1876, 400), (1892, 450), (1876, 466), (1830, 462), (1790, 452), (1756, 470), (1720, 480)],
    [(1640, 512), (1668, 490), (1680, 484), (1700, 500), (1710, 520), (1670, 522)],
    [(1884, 574), (1902, 548), (1916, 546), (1922, 516), (1940, 510), (1950, 520), (1972, 498), (1994, 486), (2020, 472), (2040, 474), (2056, 464), (2084, 470), (2112, 512), (2090, 552), (2050, 566), (2012, 562), (2000, 578), (1984, 582), (1940, 584)],
]
CARS = [
    [(1504, 412), (1514, 378), (1590, 366), (1660, 374), (1704, 400), (1704, 440), (1692, 452), (1676, 470), (1652, 460), (1610, 448), (1590, 452), (1512, 426)],
    [(1396, 584), (1402, 556), (1462, 508), (1520, 472), (1560, 456), (1628, 488), (1634, 532), (1616, 562), (1598, 574), (1530, 604), (1508, 628), (1480, 626)],
    [(1708, 502), (1716, 480), (1770, 462), (1800, 446), (1850, 450), (1914, 470), (1914, 528), (1898, 560), (1876, 552), (1826, 546), (1806, 562), (1788, 552), (1720, 532)],
    [(1902, 472), (1910, 454), (1958, 430), (2020, 438), (2052, 458), (2050, 474), (2036, 477), (2022, 472), (1997, 484), (1974, 499), (1912, 484)],
]
# The clouds: what box of the picture, the balls of dust in it (across, down, size), how thick, how many behind the cars.
CLOUDS = [
    {"box": (1380, 350, 1540, 500), "thick": 0.075, "balls": [(1428, 446, 26), (1452, 428, 32), (1474, 416, 28), (1486, 442, 26), (1500, 400, 18), (1440, 412, 16), (1462, 452, 20), (1510, 432, 18)]},
    {"box": (1560, 476, 1760, 630), "thick": 0.085, "balls": [(1622, 584, 22), (1644, 568, 30), (1668, 560, 32), (1668, 586, 22), (1690, 540, 22), (1650, 536, 22), (1704, 588, 19), (1700, 560, 18), (1716, 516, 13), (1640, 592, 14)]},
    {"box": (1610, 330, 1930, 540), "thick": 0.07, "balls": [(1700, 460, 26), (1722, 440, 36), (1752, 424, 40), (1740, 462, 34), (1790, 420, 42), (1826, 408, 46), (1862, 420, 36), (1862, 446, 32), (1810, 448, 34), (1840, 372, 22), (1886, 384, 16), (1880, 446, 20), (1690, 500, 22), (1668, 512, 18), (1706, 512, 16)]},
    {"box": (1860, 420, 2180, 620), "thick": 0.08, "balls": [(1900, 568, 18), (1922, 560, 24), (1938, 536, 26), (1962, 554, 34), (1980, 528, 38), (2008, 540, 42), (2020, 508, 42), (2052, 526, 42), (2068, 500, 36), (2086, 520, 32), (2098, 484, 22), (1986, 566, 24), (2034, 552, 26), (2120, 500, 16), (2076, 546, 20), (1938, 566, 22)]},
]

FRONT = (1150, 230, 2210, 640)
LAST = [(2078, 452), (2081, 420), (2098, 406), (2118, 374), (2140, 369), (2190, 371), (2196, 392), (2196, 432), (2184, 438), (2168, 456), (2156, 462)]
WHITE = [(1156, 482), (1164, 440), (1236, 398), (1326, 376), (1346, 362), (1418, 384), (1414, 440), (1398, 476), (1376, 482), (1290, 506), (1262, 514), (1246, 502)]


def mask_of(size, shapes, grow=0):
    m = Image.new("L", size, 0)
    for s in shapes:
        ImageDraw.Draw(m).polygon(s, fill=255)
    return np.asarray(m.filter(ImageFilter.MaxFilter(grow * 2 + 1)) if grow else m).astype(np.float32) / 255


def paint_out(art, hole, never):
    """Fill `hole` with what lies round it, from the finest neighbourhood that has any, leaving out `never`."""
    good = (1 - np.maximum(hole, never))[..., None]
    out, left = art * good, 1 - good
    fill, have = np.zeros_like(art), np.zeros_like(good)
    for reach in (3, 6, 12, 25, 50):
        w = ndimage.gaussian_filter(good, (reach, reach, 0))
        c = ndimage.gaussian_filter(art * good, (reach, reach, 0)) / np.maximum(w, 1e-5)
        k = np.clip(w * 6 - 0.3, 0, 1) * (1 - have)
        fill += c * k
        have += k
    fill /= np.maximum(have, 1e-5)
    soft = ndimage.gaussian_filter(hole, 1.5)[..., None]
    return np.where(never[..., None] > 0.5, art, art * (1 - soft) + fill * soft)


def cloud(spec, seed):
    x0, y0, x1, y1 = spec["box"]
    shape = (y1 - y0, x1 - x0, 110)
    y, x, z = np.meshgrid(np.arange(shape[0], dtype=np.float32) + y0, np.arange(shape[1], dtype=np.float32) + x0, np.arange(shape[2], dtype=np.float32) - 55, indexing="ij")
    rng = np.random.default_rng(seed)
    body = np.full(shape, -99.0, np.float32)
    for bx, by, r in spec["balls"]:
        d = np.sqrt((x - bx) ** 2 + (y - by) ** 2 + (z - rng.uniform(-14, 14)) ** 2)
        body = np.maximum(body, r - d)
    noise = lumps(rng, shape, shape[0] / 24.0, 4)
    noise = (noise - noise.mean()) / noise.std()
    d = np.clip((body + noise * 4.6) / 11.0, 0, 1) ** 1.2
    # thin haze drifting off it
    d = np.maximum(d, np.clip((body + 12 + noise * 8) / 26.0, 0, 1) * 0.10)
    for axis, n in ((0, shape[0]), (1, shape[1])):
        edge = np.clip(np.minimum(np.arange(n), n - 1 - np.arange(n)) / 14.0, 0, 1).reshape([-1 if a == axis else 1 for a in range(3)])
        d = d * edge
    light, alpha = look(d.astype(np.float32), thick=spec["thick"] * 2, dark=0.052, steps=22, stride=3.0)
    lo, hi = np.percentile(light[alpha > 0.5], [2, 98])
    return np.clip((light - lo) / (hi - lo), 0, 1), alpha


def turn_round(art):
    """Take out the far white car with a piece of the road beside it, then set ours down the other way about."""
    x0, y0, x1, y1 = 1268, 232, 1452, 352
    dx, dy = -176, 49                        # along the road
    patch = art[y0 + dy:y1 + dy, x0 + dx:x1 + dx]
    m = np.zeros((y1 - y0, x1 - x0), np.float32)
    im = Image.fromarray(m)
    ImageDraw.Draw(im).polygon([(12, 74), (52, 40), (92, 10), (150, 6), (172, 24), (172, 70), (150, 92), (92, 108), (24, 104)], fill=1.0)
    soft = ndimage.gaussian_filter(np.asarray(im), 5)[..., None]
    here = art[y0:y1, x0:x1]
    ring = (soft[..., 0] > 0.02) & (soft[..., 0] < 0.25)
    patch = patch * (here[ring].mean(0) / patch[ring].mean(0))
    art[y0:y1, x0:x1] = here * (1 - soft) + patch * soft
    car = Image.open(HERE / "title_car.png").convert("RGBA")
    w = 152
    car = car.resize((w, round(car.height * w / car.width)), Image.LANCZOS)
    at = (1284, 240)
    layer = Image.fromarray(np.clip(art, 0, 255).astype(np.uint8)).convert("RGBA")
    shadow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    foot = [(at[0] - 26, at[1] + 62), (at[0] + 14, at[1] + 34), (at[0] + 120, at[1] + 26), (at[0] + 146, at[1] + 38), (at[0] + 146, at[1] + 46), (at[0] + 56, at[1] + 72), (at[0] + 22, at[1] + 74)]
    ImageDraw.Draw(shadow).polygon(foot, fill=(64, 34, 18, 170))
    layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(2.5)))
    layer.alpha_composite(car, at)
    where = Image.new("L", layer.size, 0)
    where.paste(car.getchannel("A"), at)
    return np.asarray(layer.convert("RGB")).astype(np.float32), np.asarray(where).astype(np.float32) / 255


def main():
    art = np.asarray(Image.open(HERE / "title_clean.jpg").convert("RGB")).astype(np.float32)
    size = (art.shape[1], art.shape[0])
    cars = mask_of(size, CARS + [WHITE, LAST])
    art = paint_out(art, mask_of(size, LUMPS, 3) * (1 - cars), cars)
    art, far = turn_round(art)
    clouds = CLOUDS + [{"box": (1222, 262, 1322, 352), "thick": 0.035, "balls": [(1286, 318, 13), (1272, 316, 16), (1256, 322, 13), (1262, 304, 10), (1244, 312, 9)]}]
    ahead = ndimage.gaussian_filter(cars, 2.0)
    with ProcessPoolExecutor(4) as pool:
        made = list(pool.map(cloud, clouds, range(40, 40 + len(clouds))))
    for spec, (light, alpha) in zip(clouds, made):
        x0, y0, x1, y1 = spec["box"]
        a = (alpha * (1 - ahead[y0:y1, x0:x1] * 0.94))[..., None]
        colour = SHADE + (LIGHT - SHADE) * light[..., None]
        art[y0:y1, x0:x1] = art[y0:y1, x0:x1] * (1 - a) + colour * a
    Image.fromarray(np.clip(art, 0, 255).astype(np.uint8)).save(HERE / "title_base.jpg", quality=95)
    # The cars in front, to lie over the dust that moves on the title screen (scripts/ui/title_dust.gd).
    x0, y0, x1, y1 = FRONT
    front = np.maximum(far, ndimage.gaussian_filter(cars, 1.0))[y0:y1, x0:x1, None] * 255
    piece = np.concatenate([np.clip(art[y0:y1, x0:x1], 0, 255), front], axis=2).astype(np.uint8)
    Image.fromarray(piece, "RGBA").save(HERE.parent / "assets" / "title" / "cars.webp", quality=92)


if __name__ == "__main__":
    main()
