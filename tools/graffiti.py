"""Draws the chalk graffiti sheet: 4 across, 3 down, white on clear. Run: python3 tools/graffiti.py"""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

CELL = 256
K = 3                      # drawn large, then shrunk
rnd = random.Random(5)
sheet = Image.new("L", (CELL * 4 * K, CELL * 3 * K), 0)


def cell(n):
    img = Image.new("L", (CELL * K, CELL * K), 0)
    return img, ImageDraw.Draw(img), (n % 4 * CELL * K, n // 4 * CELL * K)


def stroke(d, pts, wide=6):
    """A line gone over twice by an unsteady hand. Points run from 0 to 100."""
    for again in range(2):
        out, drift = [], [rnd.uniform(-1, 1) for _ in range(4)]
        for i, (x, y) in enumerate(pts):
            out.append(((x + drift[0] + math.sin(i * 0.9 + drift[1] * 3) * 0.7) * CELL * K / 100,
                        (y + drift[2] + math.cos(i * 0.7 + drift[3] * 3) * 0.7) * CELL * K / 100))
        d.line(out, fill=255, width=int(wide * K * (0.75 if again else 1)), joint="curve")


def arc(cx, cy, rx, ry, a=0, b=360, n=26):
    return [(cx + rx * math.cos(math.radians(a + (b - a) * i / n)), cy + ry * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]


def words(n, lines, size, lean=-7):
    img, d, at = cell(n)
    font = ImageFont.truetype("assets/fonts/Caveat.ttf", size * K)
    font.set_variation_by_axes([700])
    y = CELL * K * 0.5 - len(lines) * size * K * 0.40
    for line in lines:
        d.text((CELL * K * 0.5, y + size * K * 0.40), line, fill=255, font=font, anchor="mm", stroke_width=K)
        y += size * K * 0.80
    sheet.paste(img.rotate(-lean, resample=Image.BICUBIC), at)


def doodle(n, draw):
    img, d, at = cell(n)
    draw(d)
    sheet.paste(img, at)


def bomb(d):
    stroke(d, arc(48, 60, 28, 27)); stroke(d, [(62, 36), (68, 28), (76, 26), (80, 18)])
    for a in range(0, 360, 60):
        stroke(d, [(80 + 5 * math.cos(a), 15 + 5 * math.sin(a)), (80 + 11 * math.cos(a), 15 + 11 * math.sin(a))], 4)
    stroke(d, arc(39, 53, 3, 5), 5); stroke(d, arc(57, 53, 3, 5), 5); stroke(d, arc(48, 62, 15, 12, 15, 165))


def cat(d):
    stroke(d, [(22, 45), (20, 14), (38, 28), (50, 26), (62, 28), (80, 14), (78, 45)]); stroke(d, arc(50, 56, 30, 28, -25, 205))
    stroke(d, [(32, 48), (42, 54)]); stroke(d, [(68, 48), (58, 54)])
    stroke(d, arc(50, 62, 14, 12, 10, 170)); stroke(d, [(38, 66), (42, 72), (46, 72), (50, 76), (54, 73), (58, 72), (62, 66)], 4)
    for s in (-1, 1):
        for y in (58, 66):
            stroke(d, [(50 + s * 24, y), (50 + s * 46, y + (y - 62) * 0.8)], 4)


def car(d):
    stroke(d, [(8, 66), (10, 50), (28, 46), (40, 30), (66, 30), (76, 46), (92, 50), (92, 66), (8, 66)])
    stroke(d, [(33, 46), (43, 35), (52, 35), (52, 46), (33, 46)], 5); stroke(d, [(57, 46), (57, 35), (64, 35), (70, 46), (57, 46)], 5)
    for x in (28, 73):
        stroke(d, arc(x, 67, 10, 10)); stroke(d, arc(x, 67, 3, 3), 5)
    for y in (30, 38):
        stroke(d, [(4, y), (26, y)], 4)


def cactus(d):
    stroke(d, [(42, 92), (42, 24), (46, 14), (54, 14), (58, 24), (58, 92)])
    stroke(d, [(42, 66), (24, 64), (20, 58), (20, 40), (26, 36), (31, 40), (31, 52), (42, 54)])
    stroke(d, [(58, 58), (72, 56), (74, 32), (80, 28), (85, 33), (84, 62), (78, 68), (58, 70)])
    stroke(d, [(40, 32), (60, 32), (58, 40), (52, 40), (50, 34), (48, 40), (42, 40), (40, 32)], 7); stroke(d, arc(50, 46, 6, 5, 10, 170), 4)


def crown(d):
    stroke(d, [(16, 74), (12, 30), (32, 52), (50, 20), (68, 52), (88, 30), (84, 74), (16, 74)]); stroke(d, [(18, 82), (83, 82)])


def arrow(d):
    stroke(d, [(50, 94), (47, 70), (52, 48), (50, 12)], 9); stroke(d, [(24, 38), (50, 9), (77, 37)], 9)


words(0, ["FULL", "SEND!"], 92)
words(1, ["Turbo", "Crew"], 98, 6)
words(2, ["Mind", "the gap"], 84)
words(3, ["Dust", "Devils"], 96, 5)
words(4, ["CUT", "CORNERS"], 64)
words(5, ["fold or", "be folded"], 66, 6)
for n, f in enumerate([bomb, cat, car, cactus, crown, arrow]):
    doodle(6 + n, f)

ink = np.asarray(sheet.resize((CELL * 4, CELL * 3), Image.LANCZOS)).astype(float) / 255
# Chalk catches on the high spots of the card: broken up finely, and in patches.
g = np.random.default_rng(3)
fine = g.random(ink.shape)
patch = np.asarray(Image.fromarray((g.random((48, 64)) * 255).astype("uint8")).resize((CELL * 4, CELL * 3), Image.BICUBIC)) / 255
ink *= np.clip(1.25 - 0.55 * fine - 0.45 * patch, 0, 1)
out = np.zeros(ink.shape + (4,), "uint8")
out[..., :3] = 255
out[..., 3] = np.clip(ink * 255, 0, 255)
Image.fromarray(out).save("assets/tracks/graffiti.png")
