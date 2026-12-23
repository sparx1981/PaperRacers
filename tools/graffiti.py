"""Draws the graffiti sheet: 8 across, 8 down, in colour on clear. The first four rows are words, the rest pictures.
Colour pieces, one-line tags, stencils and spray-can characters. Run: python3 tools/graffiti.py"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

CELL, K, N = 256, 3, 8
S = CELL * K
INK, WHITE = (28, 24, 34), (250, 246, 236)
C = dict(red=(230, 58, 48), orange=(247, 140, 38), yellow=(255, 212, 50), lime=(158, 214, 62), green=(52, 158, 88), teal=(38, 178, 178),
         sky=(86, 186, 240), blue=(44, 96, 206), violet=(126, 78, 206), pink=(246, 98, 168), cream=(250, 236, 206), brown=(138, 88, 54), grey=(150, 156, 166), white=WHITE, ink=INK)
FONT = {"fat": ("Tomorrow-Black", None), "tall": ("RobotoCondensed", [900]), "round": ("Roboto", "Black"), "pen": ("Caveat", [700]), "cut": ("SairaStencilOne", None)}


def col(c):
    return np.array(C[c] if isinstance(c, str) else c, float)


def smooth(pts, closed=False, n=9):
    p = [np.array(q, float) for q in pts]
    m = len(p)
    out = []
    for i in range(m if closed else m - 1):
        a, b, c, d = (p[(i + j) % m] if closed else p[min(max(i + j, 0), m - 1)] for j in (-1, 0, 1, 2))
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out if closed else out + [tuple(p[-1])]


def oval(cx, cy, rx, ry, a=0, b=360, n=30):
    return [(cx + rx * math.cos(math.radians(a + (b - a) * i / n)), cy + ry * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]


class Can:
    """One cell. Points run from 0 to 100, across and down."""
    def __init__(self, seed):
        self.r = np.random.default_rng(seed)
        self.rgb = np.zeros((S, S, 3))
        self.a = np.zeros((S, S))

    def over(self, mask, c):
        c = col(c) if not isinstance(c, np.ndarray) else c
        a = np.clip(mask, 0, 1)
        out = a + self.a * (1 - a)
        keep = np.where(out > 0, a / np.maximum(out, 1e-6), 0)[..., None]
        self.rgb = c * keep + self.rgb * (1 - keep)
        self.a = out

    def mask(self, draw):
        img = Image.new("L", (S, S), 0)
        draw(ImageDraw.Draw(img))
        return np.asarray(img, float) / 255

    zoom = 0.93

    def at(self, pts):
        return [((50 + (x - 50) * self.zoom) * S / 100, (50 + (y - 50) * self.zoom) * S / 100) for x, y in pts]

    def poly(self, pts):
        return self.mask(lambda d: d.polygon(self.at(pts), fill=255))

    def mist(self, mask, c, reach=9, amount=0.5):
        """What misses the edge: soft paint and specks round a shape."""
        far = nd.gaussian_filter(mask, reach * K)
        self.over(np.clip(far * 1.5, 0, 1) * amount * (0.35 + 0.65 * (self.r.random((S, S)) < far * 0.9)), c)

    def fill(self, pts, c, shade=None, line=2.6, edge=INK, curve=True, mist=0.0):
        p = smooth(pts, True) if curve else pts
        m = self.poly(p)
        if mist:
            self.mist(m, c, 9, mist)
        self.over(nd.gaussian_filter(m, 1.0), c)
        if shade:      # a second can, from below right
            low = nd.gaussian_filter(np.roll(m, (-int(S * 0.055), -int(S * 0.035)), (0, 1)), S * 0.018)
            self.over(m * np.clip(1 - low, 0, 1) * 0.9, shade)
        if line:
            self.line(list(p) + [p[0]], line, edge, False)

    def line(self, pts, w=2.6, c=INK, curve=True):
        p = smooth(pts) if curve and len(pts) > 2 else pts
        q = self.at(p)
        r = w * S / 200

        def draw(d):
            d.line(q, fill=255, width=int(w * S / 100), joint="curve")
            for x, y in (q[0], q[-1]):
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        self.over(nd.gaussian_filter(self.mask(draw), 1.2), c)

    def dot(self, x, y, rx, c=INK, ry=None):
        self.over(nd.gaussian_filter(self.poly(oval(x, y, rx, ry or rx)), 1.0), c)

    def eye(self, x, y, r, look=(0.25, 0.2), lid=None):
        self.fill(oval(x, y, r, r * 1.12), WHITE, line=2.0, curve=False)
        self.dot(x + look[0] * r, y + look[1] * r, r * 0.5)
        self.dot(x + look[0] * r - r * 0.16, y + look[1] * r - r * 0.2, r * 0.15, WHITE)
        if lid:
            self.line([(x - r, y - r * lid), (x + r, y + r * lid)], 3.0)

    def shine(self, pts, w=2.4):
        self.line(pts, w, WHITE)

    def drips(self, c, spots):
        for x, y, h in spots:
            self.line([(x, y), (x, y + h)], 1.5, c, False)
            self.dot(x, y + h, 1.2, c, 1.7)

    def cloud(self, c, cx=50, cy=50, rx=44, ry=36, n=11):
        m = np.zeros((S, S))
        for k in range(n):
            a = 2 * math.pi * k / n
            r = 13 + 4 * self.r.random()
            m = np.maximum(m, self.poly(oval(cx + (rx - 12) * math.cos(a), cy + (ry - 10) * math.sin(a), r, r * 0.9)))
        m = np.maximum(m, self.poly(oval(cx, cy, rx - 10, ry - 9)))
        self.mist(m, c, 8, 0.55)
        self.over(m * 0.95, c)

    def letters(self, lines, font, size, lean=0.0, wobble=6, tight=0.86, bend=0.0):
        """Each letter by itself, tilted and pushed into the next. Gives the masks, first letter first."""
        name, axes = FONT[font]
        out = []
        for row, text in enumerate(lines):
            f = ImageFont.truetype("assets/fonts/%s.ttf" % name, int(size * S / 100))
            if axes == "Black":
                f.set_variation_by_axes([900 if b"eight" in a["name"] else 100 for a in f.get_variation_axes()])
            elif axes:
                f.set_variation_by_axes(axes)
            wide = [f.getlength(ch) * (tight if ch != " " else 0.6) for ch in text]
            total = sum(wide)
            squeeze = min(1.0, 0.80 * S / total)
            x = (S - total * squeeze) / 2
            y0 = S * 0.5 + (row - (len(lines) - 1) / 2) * size * S / 100 * 0.84
            for i, ch in enumerate(text):
                img = Image.new("L", (S, S), 0)
                ImageDraw.Draw(img).text((S / 2, S / 2), ch, fill=255, font=f, anchor="mm")
                u = (x + wide[i] * squeeze / 2) / S - 0.5
                ang = math.radians(self.r.uniform(-wobble, wobble) + bend * u * 60)
                big = 1 + self.r.uniform(-0.05, 0.10) * (wobble > 0)
                ca, sa = math.cos(ang) / big, math.sin(ang) / big
                cx, cy = x + wide[i] * squeeze / 2, y0 + self.r.uniform(-1, 1) * wobble * 0.25 * S / 100 + bend * u * u * S * 0.6 - lean * u * S
                # Output to input: turn, slant and squeeze about the middle of the letter.
                a, b, d, e = ca / squeeze, sa + 0.12, -sa, ca
                img = img.transform((S, S), Image.AFFINE, (a, b, S / 2 - a * cx - b * cy, d, e, S / 2 - d * cx - e * cy), Image.BICUBIC)
                if ch != " ":
                    out.append(np.asarray(img, float) / 255)
                x += wide[i] * squeeze
        return out

    def piece(self, lines, font, size, top, low, back=None, edge=INK, side=None, fat=0.9, deep=5, **how):
        """A full colour piece: cloud, block shadow, outline, faded fill, dots and shine."""
        each = [nd.gaussian_filter(m, 2) for m in self.letters(lines, font, size, **how)]
        far = [nd.distance_transform_edt(m < 0.5) for m in each]
        grown = np.min(far, axis=0)
        px = S / 100
        if back:
            puff = nd.gaussian_filter((grown < 7.5 * px).astype(float), 5 * px)
            lump = nd.gaussian_filter(self.r.random((S, S)), 3.4 * px)
            lump = (lump - lump.mean()) / lump.std()
            edge_far = np.minimum(np.arange(S), np.arange(S)[::-1]) / px
            puff -= np.clip(1 - np.minimum.outer(edge_far, edge_far) / 7, 0, 1) * 0.9
            m = np.clip((puff + lump * 0.09 - 0.42) * 14, 0, 1)
            self.mist(m, back, 9, 0.5)
            self.over(m * 0.96, back)
        solid = np.clip((fat + 1.7) * px - grown + 0.5, 0, 1)
        block = solid.copy()
        for k in range(1, int(deep * px), 3):
            block = np.maximum(block, np.roll(solid, (k, int(k * 0.75)), (0, 1)))
        block[:, :int(3 * px)] = 0; block[:int(3 * px)] = 0
        self.over(np.clip(1.4 * px - nd.distance_transform_edt(block < 0.5) + 0.5, 0, 1), edge)
        self.over(block, side or edge)
        ys = np.linspace(0, 1, S)[:, None]
        for m, f in zip(each, far):
            self.over(np.clip((fat + 1.7) * px - f + 0.5, 0, 1), edge)
            body = np.clip(fat * px - f + 0.5, 0, 1)
            rows = np.where(body.max(axis=1) > 0.5)[0]
            if not len(rows):
                continue
            t = np.clip((ys * S - rows[0]) / max(rows[-1] - rows[0], 1), 0, 1)
            wave = np.clip((t + 0.05 * np.sin(np.arange(S) / S * 40)[None, :] - 0.52) * 9 + 0.5, 0, 1)[..., None]
            self.over(body, col(top) * (1 - wave) + col(low) * wave)
            inner = nd.distance_transform_edt(body > 0.5)
            cut = np.roll(inner, (int(1.5 * px), int(1.2 * px)), (0, 1))
            self.over(np.clip((inner > 1.3 * px) & (cut < 1.6 * px) & (inner < 3.4 * px) & (t < 0.6), 0, 1) * 0.9, WHITE)
        for _ in range(5):      # stars of light
            y, x = np.unravel_index(self.r.choice(S * S, p=(solid / solid.sum()).ravel()), (S, S))
            x, y = x / px, y / px
            if self.r.random() < 0.6:
                self.fill([(x, y - 4), (x + 0.7, y - 0.7), (x + 4, y), (x + 0.7, y + 0.7), (x, y + 4), (x - 0.7, y + 0.7), (x - 4, y), (x - 0.7, y - 0.7)], WHITE, line=0, curve=False)

    def tag(self, lines, c, size, under=True, font="pen", glow=None, **how):
        """One can, one breath."""
        how = {"wobble": 0, "tight": 1.0, **how}
        m = np.max(self.letters(lines, font, size, **how), axis=0)
        m = np.clip(1.1 * S / 100 - nd.distance_transform_edt(m < 0.5) + 0.5, 0, 1)
        if glow:
            g = np.clip(3.2 * S / 100 - nd.distance_transform_edt(m < 0.5) + 0.5, 0, 1)
            self.mist(g, glow, 7, 0.5)
            self.over(g, glow)
        self.mist(m, c, 5, 0.45)
        self.over(nd.gaussian_filter(m, 1.5), c)
        low = np.where(m.max(axis=1) > 0.5)[0][-1] / S * 100
        if under:
            self.line([(16, low + 5), (50, low + 2), (88, low + 1), (60, low + 6), (40, low + 9)], 2.4, c)
        for _ in range(4):
            x = int(self.r.uniform(0.2, 0.8) * S)
            hit = np.where(m[:, x] > 0.5)[0]
            if len(hit):
                self.drips(c, [(x / S * 100, hit[-1] / S * 100, self.r.uniform(4, 11))])

    def stencil(self, lines, c, size, frame=True):
        m = np.max(self.letters(lines, "cut", size, wobble=0, tight=1.02), axis=0)
        if frame:
            r = np.where(m.max(axis=1) > 0.5)[0]
            q = np.where(m.max(axis=0) > 0.5)[0]
            t, b, l, e = r[0] - 40, r[-1] + 40, q[0] - 36, q[-1] + 36
            box = np.zeros((S, S)); box[max(t, 0):b, max(l, 0):e] = 1; box[max(t, 0) + 16:b - 16, max(l, 0) + 16:e - 16] = 0
            box[:, S // 2 - 24:S // 2 + 24] *= m[:, S // 2 - 24:S // 2 + 24]
            m = np.maximum(m, box)
        self.mist(m, c, 7, 0.4)
        self.over(m, c)




# --- the characters ---------------------------------------------------------------------------------------

def bomb(g):
    g.cloud("yellow", 46, 56, 42, 38); g.line([(60, 36), (66, 26), (76, 26), (80, 18)], 4, "brown")
    g.fill([(80, 4), (83, 13), (93, 11), (86, 19), (94, 27), (83, 25), (80, 34), (77, 25), (66, 27), (74, 19), (68, 11), (77, 13)], "red", line=1.6, curve=False)
    g.fill(oval(45, 60, 28, 27), (58, 56, 78), (30, 28, 44), curve=False); g.shine([(26, 54), (30, 44), (39, 38)], 3.6)
    g.eye(36, 56, 8); g.eye(56, 56, 8); g.fill([(30, 70), (45, 73), (60, 70), (54, 79), (45, 82), (36, 79)], WHITE); g.line([(45, 73), (45, 81)], 1.4)


def cat(g):
    g.fill([(20, 46), (16, 12), (36, 24), (64, 24), (84, 12), (80, 46), (82, 66), (64, 84), (36, 84), (18, 66)], "violet", (80, 44, 150), mist=0.4)
    for s in (-1, 1):
        g.fill([(50 + s * 30, 20), (50 + s * 18, 27), (50 + s * 29, 36)], "pink", line=0)
        g.eye(50 + s * 15, 48, 9, (0, 0.1), s * 0.5)
        for y in (62, 69):
            g.line([(50 + s * 20, y), (50 + s * 46, y + (y - 64) * 0.9)], 1.7)
    g.fill([(45, 58), (55, 58), (50, 63)], "pink"); g.line([(32, 66), (40, 74), (50, 66), (60, 74), (68, 66)], 2.8); g.fill([(45, 71), (55, 71), (50, 80)], "red", line=2)


def car(g):
    for y in (36, 46, 56):
        g.line([(2, y), (18, y - 1)], 2.4, "sky")
    g.fill([(12, 68), (14, 52), (32, 47), (42, 30), (68, 30), (79, 47), (94, 52), (95, 68)], "red", (170, 30, 40), mist=0.35)
    g.fill([(38, 47), (46, 35), (54, 35), (54, 47)], "sky", line=2, curve=False); g.fill([(59, 47), (59, 35), (66, 35), (72, 47)], "sky", line=2, curve=False)
    g.line([(16, 58), (92, 58)], 3.4, WHITE, False)
    for x in (31, 77):
        g.fill(oval(x, 69, 12, 12), (52, 48, 60), curve=False); g.fill(oval(x, 69, 5, 5), "yellow", line=1.6, curve=False)


def cactus(g):
    g.cloud("orange", 50, 54, 42, 40)
    g.fill([(57, 60), (70, 57), (73, 36), (80, 31), (87, 36), (86, 62), (76, 71), (57, 73)], "green", (24, 104, 64))
    g.fill([(43, 70), (26, 66), (19, 56), (20, 42), (27, 38), (33, 43), (33, 53), (43, 56)], "green", (24, 104, 64))
    g.fill([(40, 95), (39, 26), (44, 14), (56, 14), (61, 26), (60, 95)], "green", (24, 104, 64))
    for y in (24, 62, 76, 88):
        g.line([(46, y), (46, y + 5)], 1.6, WHITE); g.line([(54, y + 3), (54, y + 8)], 1.6, WHITE)
    g.fill([(37, 34), (63, 34), (61, 43), (53, 43), (50, 38), (47, 43), (39, 43)], INK, line=1, curve=False); g.shine([(41, 36), (45, 40)], 1.6); g.shine([(55, 36), (59, 40)], 1.6)
    g.line([(44, 51), (50, 54), (57, 49)], 2.2); g.fill(oval(50, 12, 7, 4), "pink", line=1.8, curve=False)


def crown(g):
    g.fill([(16, 72), (10, 28), (31, 50), (50, 16), (69, 50), (90, 28), (84, 72)], "yellow", "orange", curve=False, line=3.4, mist=0.5)
    g.fill([(16, 74), (84, 74), (83, 86), (17, 86)], "orange", curve=False, line=3.4)
    for x, y, c in ((10, 26, "red"), (50, 14, "sky"), (90, 26, "red")):
        g.fill(oval(x, y, 5, 5), c, line=2.2, curve=False)
    for x in (30, 50, 70):
        g.fill([(x, 75), (x + 4, 80), (x, 85), (x - 4, 80)], "teal", line=1.4, curve=False)
    g.shine([(20, 44), (24, 64)], 2.6)


def arrow(g):
    p = [(40, 95), (40, 44), (18, 44), (50, 5), (82, 44), (60, 44), (60, 95)]
    m = g.poly(p); g.mist(m, "yellow", 8, 0.5)
    g.fill([(x + 4, y + 3) for x, y in p], INK, curve=False, line=4); g.fill(p, "yellow", "orange", curve=False, line=3)
    for y in (58, 72, 86):
        g.line([(44, y + 4), (50, y - 2), (56, y + 4)], 2.6, WHITE, False)


def leaf(g):
    p = [(50, 90), (46, 72), (24, 82), (28, 70), (8, 62), (18, 54), (8, 36), (26, 40), (28, 28), (40, 44), (38, 14), (50, 4), (62, 14), (60, 44), (72, 28), (74, 40), (92, 36), (82, 54), (92, 62), (72, 70), (76, 82), (54, 72)]
    g.fill(p, "orange", "red", curve=False, line=3, mist=0.5)
    g.line([(50, 96), (50, 20)], 2.4, "red"); g.eye(41, 52, 7); g.eye(59, 52, 7); g.line([(40, 64), (50, 69), (60, 64)], 2.6)


def duck(g):
    g.line([(4, 82), (24, 78), (44, 83), (64, 78), (96, 83)], 4, "sky")
    g.fill([(16, 54), (40, 56), (52, 46), (50, 34), (58, 18), (76, 18), (84, 32), (78, 48), (84, 66), (68, 80), (34, 80), (18, 70)], "yellow", "orange", mist=0.4)
    g.fill([(82, 28), (98, 33), (96, 41), (80, 40)], "red", line=2.4); g.line([(82, 35), (95, 37)], 1.4)
    g.fill([(32, 60), (58, 58), (54, 71), (40, 73)], "cream", line=2.2); g.fill([(60, 24), (84, 24), (82, 33), (73, 33), (71, 28), (69, 33), (62, 33)], INK, line=1, curve=False); g.shine([(64, 26), (67, 30)], 1.5)


def yeti(g):
    g.cloud("sky", 50, 52, 46, 44)
    g.fill([(50, 10), (62, 16), (76, 16), (78, 30), (90, 42), (84, 56), (92, 74), (78, 78), (72, 92), (58, 86), (50, 94), (42, 86), (28, 92), (22, 78), (8, 74), (16, 56), (10, 42), (22, 30), (24, 16), (38, 16)], WHITE, (176, 206, 232), curve=False)
    g.fill([(30, 38), (50, 30), (70, 38), (72, 58), (50, 70), (28, 58)], (120, 176, 220)); g.eye(41, 45, 7); g.eye(59, 45, 7)
    g.fill([(36, 57), (64, 57), (60, 66), (40, 66)], INK, line=1); g.fill([(41, 57), (47, 57), (44, 63)], WHITE, line=0, curve=False); g.fill([(53, 57), (59, 57), (56, 63)], WHITE, line=0, curve=False)
    g.fill([(22, 22), (14, 6), (31, 16)], "cream", curve=False); g.fill([(78, 22), (86, 6), (69, 16)], "cream", curve=False)


def skull(g):
    for a, b in (((8, 66), (92, 92)), ((92, 66), (8, 92))):
        g.line([a, b], 8, INK, False); g.line([a, b], 4.6, WHITE, False)
    g.fill([(50, 8), (78, 18), (86, 42), (76, 58), (70, 62), (68, 78), (50, 82), (32, 78), (30, 62), (24, 58), (14, 42), (22, 18)], WHITE, "grey", mist=0.3)
    g.fill([(26, 38), (44, 44), (42, 56), (30, 54)], INK); g.fill([(74, 38), (56, 44), (58, 56), (70, 54)], INK); g.dot(36, 48, 3, "red"); g.dot(64, 48, 3, "red")
    g.fill([(50, 54), (55, 62), (45, 62)], INK, line=1, curve=False)
    for x in (40, 47, 54, 61):
        g.line([(x, 67), (x, 79)], 1.8, INK, False)
    g.fill([(14, 32), (26, 12), (50, 5), (74, 12), (86, 32), (50, 26)], "red", (160, 26, 36))
    for x, y in ((30, 20), (44, 14), (58, 14), (71, 20)):
        g.dot(x, y, 2.4, WHITE)


def snake(g):
    path = smooth([(12, 86), (34, 92), (60, 86), (84, 88), (88, 74), (60, 70), (30, 74), (18, 60), (40, 54), (70, 56), (76, 42), (56, 36)])
    for w, c in ((17, INK), (12.5, "lime")):
        g.line(path, w, c, False)
    for i in range(6, len(path) - 8, 7):
        g.dot(path[i][0], path[i][1], 2.9, "red")
    g.fill([(60, 44), (42, 46), (28, 36), (30, 20), (46, 12), (64, 18), (70, 32)], "lime", "green"); g.eye(42, 27, 6.4, (-0.3, 0)); g.eye(56, 28, 6.4, (-0.3, 0))
    g.line([(30, 36), (22, 42), (12, 40)], 1.9, "red"); g.line([(22, 42), (14, 48)], 1.9, "red"); g.line([(32, 36), (44, 41), (56, 40)], 2)


def owl(g):
    g.fill([(22, 12), (36, 22), (50, 20), (64, 22), (78, 12), (82, 40), (80, 72), (66, 88), (34, 88), (20, 72), (18, 40)], "brown", (92, 54, 34), curve=False, mist=0.35)
    g.fill([(34, 58), (50, 54), (66, 58), (62, 82), (50, 86), (38, 82)], "cream", line=2)
    for y in (64, 71, 78):
        for x in (43, 50, 57):
            g.line([(x - 3, y), (x, y + 3), (x + 3, y)], 1.4, "brown")
    g.eye(35, 40, 13, (0.1, 0)); g.eye(65, 40, 13, (-0.1, 0)); g.fill([(44, 48), (56, 48), (50, 60)], "orange", curve=False, line=2.2)
    g.line([(10, 91), (90, 89)], 4.5, (92, 54, 34))
    for x in (40, 60):
        g.line([(x - 4, 87), (x - 4, 93)], 2.4, "orange"); g.line([(x + 2, 87), (x + 2, 93)], 2.4, "orange")


def mushroom(g):
    g.fill([(36, 52), (64, 52), (70, 88), (50, 92), (30, 88)], "cream", (214, 184, 142))
    g.fill([(8, 54), (14, 28), (36, 10), (64, 10), (86, 28), (92, 54), (70, 60), (50, 57), (30, 60)], "red", (170, 26, 40), mist=0.4)
    for x, y, r in ((28, 36, 7), (52, 22, 6), (74, 38, 7), (50, 45, 5), (16, 50, 4), (85, 50, 3.4)):
        g.dot(x, y, r, WHITE, r * 0.85)
    g.eye(42, 69, 5.6); g.eye(58, 69, 5.6); g.line([(43, 79), (50, 83), (57, 79)], 2.2)


def octopus(g):
    for s in (-1, 1):
        for k, (x, y, u, v) in enumerate(((12, 60, 40, 80), (10, 66, 28, 94), (5, 66, 12, 94))):
            p = [(50 + s * x, 52), (50 + s * (x + 14), y + 8), (50 + s * u, v), (50 + s * (u - 8), v - 6)]
            g.line(p, 11 - k, INK); g.line(p, 7.4 - k, "pink")
    g.fill([(50, 6), (76, 14), (84, 38), (72, 60), (50, 66), (28, 60), (16, 38), (24, 14)], "pink", (196, 50, 128), mist=0.35)
    g.eye(38, 38, 8.5); g.eye(62, 38, 8.5); g.line([(42, 53), (50, 57), (58, 53)], 2.6); g.shine([(27, 28), (34, 17)], 3.2)
    g.fill([(30, 16), (50, 10), (70, 16), (66, 2), (50, 0), (34, 2)], WHITE, line=2.4); g.line([(30, 15), (50, 10), (70, 15)], 4, "blue")


def robot(g):
    g.line([(50, 20), (50, 8)], 3); g.fill(oval(50, 8, 5, 5), "red", line=2, curve=False)
    g.fill([(16, 20), (84, 20), (84, 72), (16, 72)], "teal", (20, 112, 124), curve=False, line=3.4, mist=0.4)
    for x in (10, 90):
        g.fill([(x - 6, 36), (x + 6, 36), (x + 6, 56), (x - 6, 56)], "orange", curve=False)
    g.fill([(24, 28), (76, 28), (76, 48), (24, 48)], INK, line=1, curve=False); g.dot(37, 38, 7, "yellow"); g.dot(63, 38, 7, "yellow"); g.dot(38, 39, 3); g.dot(64, 39, 3)
    g.fill([(28, 55), (72, 55), (72, 66), (28, 66)], WHITE, line=2.2, curve=False)
    for x in (36, 43, 50, 57, 64):
        g.line([(x, 55), (x, 66)], 1.6, INK, False)
    g.fill([(32, 75), (68, 75), (72, 94), (28, 94)], "teal", (20, 112, 124), curve=False); g.fill([(50, 78), (54, 84), (50, 91), (46, 84)], "pink", line=1.6, curve=False)


def flame(g):
    g.fill([(50, 96), (24, 88), (14, 66), (24, 44), (28, 56), (36, 34), (34, 12), (54, 26), (62, 44), (70, 32), (84, 54), (84, 76), (72, 90)], "red", (166, 24, 34), mist=0.55)
    g.fill([(50, 94), (32, 86), (28, 70), (40, 58), (46, 44), (58, 60), (66, 58), (72, 74), (66, 88)], "orange", line=0)
    g.fill([(50, 93), (40, 86), (40, 76), (50, 64), (60, 76), (60, 87)], "yellow", line=0); g.eye(41, 70, 7, (0.2, 0.1), 0.5); g.eye(60, 70, 7, (-0.2, 0.1), -0.5); g.line([(40, 84), (50, 80), (60, 85)], 2.8)


def crab(g):
    for s in (-1, 1):
        for y in (62, 72, 80):
            g.line([(50 + s * 24, y - 6), (50 + s * 40, y - 6), (50 + s * 45, y + 6)], 3.4)
        g.line([(50 + s * 26, 50), (50 + s * 38, 40), (50 + s * 34, 30)], 5)
        g.fill([(50 + s * 34, 32), (50 + s * 22, 22), (50 + s * 26, 6), (50 + s * 33, 16), (50 + s * 42, 6), (50 + s * 47, 22)], "red", (164, 28, 36))
        g.line([(50 + s * 9, 46), (50 + s * 10, 34)], 3.2); g.eye(50 + s * 10, 30, 7, (0, 0.1))
    g.fill([(18, 58), (32, 44), (68, 44), (82, 58), (72, 80), (50, 86), (28, 80)], "red", (164, 28, 36), mist=0.35); g.line([(36, 64), (50, 72), (64, 64)], 3); g.shine([(28, 56), (36, 50)], 2.8)


def wave(g):
    g.fill(oval(74, 24, 15, 15), "yellow", "orange", curve=False, mist=0.4)
    g.fill([(2, 90), (4, 62), (18, 34), (42, 18), (62, 24), (70, 40), (64, 50), (56, 44), (44, 46), (42, 62), (56, 74), (78, 74), (98, 66), (98, 90)], "blue", (24, 58, 142))
    for p in ([(12, 78), (16, 54), (32, 34), (50, 28)], [(24, 82), (26, 60), (36, 44)], [(44, 82), (66, 85), (90, 78)]):
        g.line(p, 3, "sky")
    for x, y, r in ((62, 30, 8), (70, 42, 7), (60, 51, 6), (50, 24, 7), (76, 52, 4), (54, 56, 3.4)):
        g.dot(x, y, r + 1.4); g.dot(x, y, r, WHITE)


def sheep(g):
    for x in (34, 44, 60, 70):
        g.line([(x, 74), (x, 92)], 4.2)
    m = np.zeros((S, S))
    for x, y, r in ((30, 46, 14), (46, 38, 15), (62, 38, 15), (76, 48, 14), (72, 64, 14), (54, 68, 14), (36, 64, 14), (54, 54, 18)):
        m = np.maximum(m, g.poly(oval(x, y, r, r)))
    g.mist(m, WHITE, 8, 0.3); g.over(np.clip(2.6 * S / 100 - nd.distance_transform_edt(m < 0.5), 0, 1), INK); g.over(m, WHITE)
    for x, y in ((46, 52), (62, 50), (56, 66), (72, 60)):
        g.line(oval(x, y, 4, 4, 20, 250), 1.6, "grey", False)
    g.fill([(12, 40), (28, 36), (34, 50), (28, 66), (14, 64), (8, 52)], (58, 52, 66)); g.eye(17, 49, 4.6, (-0.2, 0)); g.eye(27, 48, 4.6, (-0.2, 0)); g.line([(14, 58), (19, 61), (25, 58)], 1.7, WHITE)
    g.fill([(12, 38), (28, 34), (26, 24), (14, 26)], "red", line=2)


def bead(g):
    for r, c in ((40, "blue"), (27, WHITE), (18, "sky"), (9, INK)):
        g.fill(oval(50, 52, r, r), c, (24, 54, 140) if r == 40 else None, line=2.6, curve=False, mist=0.4 if r == 40 else 0)
    g.shine([(20, 40), (28, 28), (40, 21)], 4); g.line([(50, 12), (50, 2)], 3)


def frog(g):
    for s in (-1, 1):
        g.fill([(50 + s * 20, 66), (50 + s * 44, 62), (50 + s * 42, 84), (50 + s * 18, 86)], "lime", "green"); g.fill(oval(50 + s * 20, 26, 14, 14), "lime", "green", curve=False); g.eye(50 + s * 20, 25, 9, (0, 0))
    g.fill([(12, 50), (24, 34), (50, 30), (76, 34), (88, 50), (76, 76), (50, 84), (24, 76)], "lime", "green", mist=0.3)
    g.line([(20, 52), (36, 62), (50, 64), (64, 62), (80, 52)], 3); g.fill([(44, 64), (56, 64), (55, 74), (50, 77), (45, 74)], "red", line=2)
    g.fill([(26, 14), (50, 6), (80, 10), (84, 17), (54, 18), (28, 22)], INK); g.line([(50, 6), (54, 0)], 3)


def pig(g):
    for s in (-1, 1):
        g.fill([(50 + s * 18, 20), (50 + s * 36, 6), (50 + s * 38, 30)], "pink", (206, 70, 130), curve=False)
    g.fill([(50, 12), (78, 22), (88, 50), (76, 78), (50, 88), (24, 78), (12, 50), (22, 22)], "pink", (206, 70, 130), mist=0.35)
    g.eye(34, 40, 7.4); g.eye(66, 40, 7.4); g.fill(oval(50, 58, 16, 12), (255, 160, 200), line=2.8, curve=False); g.dot(44, 58, 3, ry=4.4); g.dot(56, 58, 3, ry=4.4); g.line([(36, 74), (50, 79), (64, 74)], 2.6)
    for x, y, r in ((18, 66, 7), (26, 76, 6), (80, 30, 5), (74, 72, 7), (60, 18, 4)):
        g.dot(x, y, r, "brown", r * 0.8)


def monkey(g):
    for s in (-1, 1):
        g.fill(oval(50 + s * 36, 46, 12, 13), "brown", curve=False); g.dot(50 + s * 36, 46, 6.5, (232, 178, 128))
    g.fill([(50, 8), (76, 18), (84, 44), (74, 74), (50, 88), (26, 74), (16, 44), (24, 18)], "brown", (92, 54, 34), mist=0.35)
    g.fill([(50, 32), (62, 26), (74, 36), (70, 54), (74, 68), (50, 84), (26, 68), (30, 54), (26, 36), (38, 26)], (240, 192, 144), line=2.2)
    g.eye(40, 43, 7); g.eye(60, 43, 7); g.dot(47, 56, 1.7); g.dot(53, 56, 1.7); g.fill([(34, 63), (50, 66), (66, 63), (60, 76), (50, 79), (40, 76)], INK, line=1); g.fill([(38, 65), (62, 65), (60, 70), (40, 70)], WHITE, line=0, curve=False)


def tiger(g):
    for s in (-1, 1):
        g.fill(oval(50 + s * 28, 20, 11, 11), "orange", curve=False); g.dot(50 + s * 28, 20, 5, INK)
    g.fill([(50, 10), (76, 18), (90, 46), (80, 74), (50, 90), (20, 74), (10, 46), (24, 18)], "orange", (204, 84, 20), mist=0.35)
    for s in (-1, 1):
        g.fill([(50 + s * 4, 56), (50 + s * 24, 54), (50 + s * 32, 68), (50 + s * 16, 82), (50, 80)], WHITE, line=0)
        for a, b in (((40, 34), (26, 38)), ((41, 48), (30, 48)), ((38, 62), (27, 59)), ((9, 12), (7, 26))):
            g.line([(50 + s * a[0], a[1]), (50 + s * b[0], b[1])], 4.4)
        g.eye(50 + s * 16, 42, 7.4, (0, 0), s * 0.5)
    g.fill([(42, 52), (58, 52), (50, 60)], "pink", line=2.2); g.fill([(32, 64), (50, 66), (68, 64), (62, 80), (50, 84), (38, 80)], (120, 20, 30)); g.dot(50, 78, 7, "pink", 4)
    for x in (37, 58):
        g.fill([(x, 65), (x + 6, 65), (x + 3, 74)], WHITE, line=1, curve=False)


def dragon(g):
    g.fill([(88, 66), (99, 50), (97, 70), (99, 88), (86, 80)], "yellow", "orange", line=2)
    g.fill([(10, 88), (12, 50), (22, 26), (46, 14), (66, 20), (88, 40), (92, 52), (80, 58), (62, 54), (58, 62), (78, 66), (80, 74), (56, 78), (44, 90)], "green", (24, 100, 62), mist=0.35)
    for x, y in ((12, 48), (18, 30), (32, 18)):
        g.fill([(x + 2, y + 7), (x - 10, y - 5), (x + 9, y - 5)], "orange", line=2.2, curve=False)
    g.eye(52, 32, 8, (0.3, 0.1), 0.45); g.dot(84, 45, 2.2)
    for x in (66, 74, 82):
        g.fill([(x, 56), (x + 5, 56), (x + 2.5, 63)], WHITE, line=1.4, curve=False)
    g.fill([(84, 60), (94, 58), (99, 63), (94, 70), (84, 68)], "red", "orange", line=0)
    for x, y in ((22, 56), (32, 66), (24, 74), (36, 44)):
        g.line(oval(x, y, 4, 3, 0, 180), 1.7, "lime", False)


def koi(g):
    g.line(oval(50, 52, 46, 44, 200, 330), 2.6, "sky", False); g.line(oval(50, 52, 46, 44, 20, 150), 2.6, "sky", False)
    g.fill([(24, 70), (4, 74), (8, 92), (20, 84), (28, 96), (34, 78)], "red", "orange")
    g.fill([(26, 74), (30, 46), (50, 22), (76, 12), (88, 22), (82, 46), (60, 70), (36, 80)], WHITE, (214, 206, 200), mist=0.25)
    for p in ([(44, 32), (60, 20), (68, 32), (56, 46), (44, 44)], [(34, 58), (46, 54), (50, 66), (38, 74)], [(76, 14), (87, 22), (80, 30), (72, 22)]):
        g.fill(p, "red", line=0)
    g.fill([(40, 42), (20, 36), (24, 52), (34, 56)], "orange", line=2.2); g.fill([(62, 66), (74, 78), (78, 62), (72, 56)], "orange", line=2.2); g.dot(76, 28, 3); g.dot(84, 34, 2.4)
    for x, y in ((52, 52), (60, 44), (58, 58), (66, 50)):
        g.line(oval(x, y, 4, 4, 100, 260), 1.3, "grey", False)


def ghost(g):
    g.fill([(16, 90), (16, 40), (28, 14), (50, 6), (72, 14), (84, 40), (84, 90), (73, 80), (62, 91), (50, 80), (38, 91), (27, 80)], WHITE, (180, 176, 226), mist=0.5)
    g.dot(38, 40, 6.4, ry=9); g.dot(62, 40, 6.4, ry=9); g.dot(36, 37, 2, WHITE); g.dot(60, 37, 2, WHITE); g.fill([(38, 56), (62, 56), (58, 70), (50, 74), (42, 70)], INK, line=1); g.dot(50, 69, 5, "pink", 4)
    g.dot(27, 53, 4.6, "pink", 3); g.dot(73, 53, 4.6, "pink", 3)


def shark(g):
    for y in (40, 62):
        g.line([(2, y), (16, y)], 2.4, "sky")
    g.fill([(40, 46), (24, 14), (38, 14), (66, 44)], "teal", (20, 112, 124), curve=False); g.fill([(16, 46), (10, 26), (22, 28), (32, 46)], "teal", (20, 112, 124), curve=False)
    g.fill([(12, 48), (40, 38), (72, 38), (92, 50), (90, 62), (66, 70), (34, 66)], "teal", (20, 112, 124), mist=0.35)
    g.fill([(58, 68), (66, 56), (92, 54), (90, 63), (74, 70)], "red", line=2)
    for x in (66, 73, 80, 86):
        g.fill([(x, 56), (x + 5, 55), (x + 2.5, 61)], WHITE, line=0.8, curve=False); g.fill([(x - 2, 69), (x + 3, 68), (x, 63)], WHITE, line=0.8, curve=False)
    g.fill([(46, 40), (52, 28), (64, 28), (70, 40)], "sky", line=2.4); g.eye(76, 47, 4.6, (0.3, 0), 0.5); g.fill([(36, 56), (56, 56), (44, 86), (30, 86)], "teal", (20, 112, 124), curve=False)
    g.fill(oval(95, 55, 2.4, 20), "grey", line=1.6, curve=False)


def deer(g):
    for s in (-1, 1):
        for p in ([(10, 32), (22, 20), (24, 4)], [(20, 22), (36, 18), (40, 6)], [(24, 14), (12, 6)]):
            g.line([(50 + s * x, y) for x, y in p], 5.4); g.line([(50 + s * x, y) for x, y in p], 2.8, "cream")
        g.fill([(50 + s * 18, 40), (50 + s * 42, 34), (50 + s * 34, 50)], "brown")
    g.fill([(50, 28), (68, 36), (70, 56), (62, 82), (50, 90), (38, 82), (30, 56), (32, 36)], "brown", (92, 54, 34), mist=0.3); g.fill([(50, 60), (62, 66), (60, 82), (50, 88), (40, 82), (38, 66)], "cream", line=0)
    g.eye(40, 50, 6.6); g.eye(60, 50, 6.6); g.fill(oval(50, 69, 8.5, 7), "red", line=2.4, curve=False); g.shine([(46, 66), (49, 64)], 2); g.line([(44, 81), (50, 83), (56, 81)], 2)


def scissors(g):
    for k in range(6):
        g.line([(3 + k * 17, 87), (11 + k * 17, 87)], 3, INK, False)
    for s in (-1, 1):
        g.fill([(50 - s * 4, 56), (50 + s * 22, 6), (50 + s * 28, 4), (50 + s * 6, 60)], "grey", (110, 116, 130), curve=False)
        g.line(oval(50 - s * 19, 70, 12, 13), 9.6, INK, False); g.line(oval(50 - s * 19, 70, 12, 13), 5.6, "red" if s > 0 else "orange", False)
    g.fill(oval(50, 54, 4, 4), "yellow", line=2, curve=False); g.eye(40, 41, 5.4); g.eye(60, 41, 5.4)


def wheel(g):
    for s in (-1, 1):
        for k in range(3):
            g.fill([(50 + s * 20, 38 + k * 9), (50 + s * (49 - k * 5), 20 + k * 13), (50 + s * (46 - k * 5), 34 + k * 13), (50 + s * 20, 50 + k * 8)], WHITE, "sky", line=2.4)
    g.fill(oval(50, 54, 29, 29), (54, 50, 62), INK, curve=False, mist=0.3); g.fill(oval(50, 54, 17, 17), "yellow", "orange", line=2.6, curve=False)
    for k in range(5):
        a = math.radians(k * 72 - 90); g.line([(50, 54), (50 + 15 * math.cos(a), 54 + 15 * math.sin(a))], 3.4)
    g.fill(oval(50, 54, 5, 5), "red", line=2, curve=False)
    for x in (40, 50, 60):
        g.line([(x, 88), (x - 4, 97)], 2.4, "orange")


def bolt(g):
    g.cloud("violet", 50, 50, 44, 42)
    p = [(58, 2), (22, 54), (44, 54), (34, 98), (80, 38), (56, 38), (72, 2)]
    g.fill([(x + 3, y + 3) for x, y in p], INK, curve=False, line=4); g.fill(p, "yellow", "orange", curve=False, line=3.2); g.shine([(56, 12), (38, 40)], 2.6)


W = [lambda g: g.piece(["FULL", "SEND"], "tall", 46, "yellow", "red", "sky"),
     lambda g: g.tag(["Turbo", "Crew"], "teal", 44, glow=INK),
     lambda g: g.stencil(["MIND", "THE GAP"], "yellow", 24),
     lambda g: g.piece(["DUST", "DEVILS"], "tall", 42, "orange", "brown", "cream"),
     lambda g: g.tag(["cut", "corners"], "pink", 40),
     lambda g: g.tag(["fold or", "be folded"], WHITE, 34, under=False),
     lambda g: g.piece(["LEAF", "IT!"], "round", 44, "yellow", "orange", "green", wobble=8),
     lambda g: g.piece(["SNOW", "WAY!"], "round", 40, WHITE, "sky", "blue"),
     lambda g: g.tag(["lost?"], "lime", 56, glow=INK),
     lambda g: g.piece(["SHIP", "IT!"], "round", 40, "sky", "blue", "orange", side=(150, 40, 40)),
     lambda g: g.piece(["NO", "SLEEP"], "tall", 46, "pink", "violet", INK, edge=WHITE, side="teal"),
     lambda g: g.piece(["BOOM"], "round", 48, "yellow", "red", "orange", wobble=12, deep=8),
     lambda g: g.piece(["SURF'S", "UP"], "round", 40, "yellow", "pink", "teal", bend=0.25),
     lambda g: g.piece(["UP!", "UP!"], "round", 42, "lime", "green", "cream", lean=0.25),
     lambda g: g.piece(["OPA!"], "round", 44, WHITE, "sky", "blue", deep=7),
     lambda g: g.tag(["oh la la!"], "red", 42, glow=WHITE),
     lambda g: g.piece(["MUCK", "IT!"], "round", 42, "orange", "brown", "lime", wobble=9),
     lambda g: g.piece(["RAWR"], "tall", 52, "yellow", "orange", "green", wobble=11, deep=8),
     lambda g: g.piece(["HOT", "HOT!"], "tall", 48, "yellow", "red", INK, edge=(90, 10, 16), side="orange"),
     lambda g: g.piece(["BLOOM"], "round", 38, WHITE, "pink", "green", bend=-0.3),
     lambda g: g.piece(["WHEEE!"], "round", 38, "yellow", "teal", "violet", bend=0.5, wobble=10, deep=7),
     lambda g: g.piece(["ROCK", "ON"], "tall", 46, "grey", "violet", "yellow", deep=7),
     lambda g: g.stencil(["NO", "BRAKES"], "red", 27),
     lambda g: g.piece(["BRRR!"], "tall", 50, WHITE, "teal", "violet", wobble=10),
     lambda g: g.stencil(["DO NOT", "BEND"], "red", 28),
     lambda g: g.piece(["SEND", "IT"], "round", 40, "pink", "yellow", "blue", lean=0.2),
     lambda g: g.piece(["DRIFT"], "tall", 52, "lime", "teal", INK, edge=WHITE, side="violet", lean=0.25),
     lambda g: g.piece(["PAPER", "KINGS"], "tall", 42, "cream", "orange", "red"),
     lambda g: g.stencil(["THIS", "WAY UP"], "cream", 27),
     lambda g: g.stencil(["FRAGILE"], "red", 25),
     lambda g: g.tag(["go", "faster!"], "yellow", 46, glow="red"),
     lambda g: g.tag(["hold on"], "sky", 48)]
P = [bomb, cat, car, cactus, crown, arrow, leaf, duck, yeti, skull, snake, owl, mushroom, octopus, robot, flame, crab, wave, sheep, bead, frog, pig, monkey, tiger,
     dragon, koi, ghost, shark, deer, scissors, wheel, bolt]

if __name__ == "__main__":
    rng = np.random.default_rng(3)
    side = CELL * N
    fine = rng.random((side, side))
    patch = nd.zoom(rng.random((96, 96)), side / 96, order=3)[:side, :side]
    sheet = np.zeros((side, side, 4))
    for n, f in enumerate(W + P):
        g = Can(n + 11)
        f(g)
        a = nd.uniform_filter(g.a, K)[1::K, 1::K]
        c = np.stack([nd.uniform_filter(g.rgb[..., k] * g.a, K)[1::K, 1::K] for k in range(3)], -1) / np.maximum(a, 1e-3)[..., None]
        y, x = n // N * CELL, n % N * CELL
        # Clear of the edge, so nothing bleeds in from next door.
        q = np.minimum(np.arange(CELL), np.arange(CELL)[::-1]) / 5.0
        sheet[y:y + CELL, x:x + CELL, :3] = c
        sheet[y:y + CELL, x:x + CELL, 3] = a * np.clip(np.minimum.outer(q, q), 0, 1)
    # Paint sits on the high spots of the card: thin in patches, broken up finely, a little uneven in tone.
    sheet[..., 3] *= np.clip(1.32 - 0.34 * fine - 0.42 * patch, 0, 1)
    sheet[..., :3] *= (0.94 + 0.10 * patch)[..., None]
    hole = sheet[..., 3] < 0.02      # carry the colour out into the clear, for clean edges far off
    near = nd.distance_transform_edt(hole, return_distances=False, return_indices=True)
    sheet[..., :3] = sheet[..., :3][near[0], near[1]]
    out = np.zeros((side, side, 4), "uint8")
    out[..., :3] = np.clip(sheet[..., :3], 0, 255)
    out[..., 3] = np.clip(sheet[..., 3] * 255, 0, 255)
    Image.fromarray(out).save("assets/tracks/graffiti.png")
    for k, name in enumerate(["send", "turbo", "gap", "devils", "corners", "fold", "leafit", "snow", "lost", "ship", "nosleep", "boom", "surf", "up", "opa", "ohla", "muck", "rawr", "hot", "bloom", "whee", "rock", "nobrakes", "brrr", "bend", "sendit", "drift", "kings", "wayup", "fragile", "faster", "holdon"] + [f.__name__ for f in P]):
        print('"%s"' % name, end=", " if k < 63 else "\n")
