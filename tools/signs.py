"""Draws the harbour's sign sheet: 4 across, 4 down. The top two rows are neon tubes, the bottom two are stencilled
lettering for ships and containers. Run: python3 tools/signs.py"""
import math
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

W, H, K = 256, 128, 3
sheet = Image.new("RGBA", (W * 4, H * 4), (0, 0, 0, 0))


def font(name, size):
    return ImageFont.truetype(f"assets/fonts/{name}", size * K)


def put(n, img):
    sheet.paste(img.resize((W, H), Image.LANCZOS), (n % 4 * W, n // 4 * H))


def neon(n, col, draw):
    """Tubes drawn as a mask, with a pale core and a coloured halo."""
    m = Image.new("L", (W * K, H * K), 0)
    draw(ImageDraw.Draw(m))
    halo = m.filter(ImageFilter.GaussianBlur(9 * K)).point(lambda v: min(255, int(v * 1.5)))
    core = m.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(2))
    img = Image.new("RGBA", m.size, col + (0,))
    pale = tuple(int(c + (255 - c) * 0.72) for c in col)
    img.paste(Image.new("RGBA", m.size, pale + (0,)), (0, 0), core)
    img.putalpha(ImageChops.lighter(m, halo.point(lambda v: int(v * 0.55))))
    put(n, img)


def words(text, size, name="Caveat.ttf", y=0.5):
    def draw(d):
        f = font(name, size)
        if name == "Caveat.ttf":
            f.set_variation_by_axes([700])
        d.text((W * K / 2, H * K * y), text, fill=255, font=f, anchor="mm", stroke_width=K if name == "Caveat.ttf" else 0)
    return draw


def wire(points, wide=6):
    return lambda d: [d.line([(x * K, y * K) for x, y in p], fill=255, width=wide * K, joint="curve") for p in points]


def ring(cx, cy, rx, ry, a=0, b=360):
    return [(cx + rx * math.cos(math.radians(t)), cy + ry * math.sin(math.radians(t))) for t in range(a, b + 1, 6)]


neon(0, (255, 60, 150), words("Fish & Ships", 48))
neon(1, (40, 210, 255), words("Dock Cafe", 62))
neon(2, (255, 176, 40), words("GARAGE", 46, "Tomorrow-Black.ttf"))
neon(3, (255, 70, 50), wire([ring(128, 24, 9, 9), [(128, 34), (128, 108)], [(102, 46), (154, 46)], ring(128, 66, 44, 44, 12, 168), [(74, 84), (85, 72), (94, 86)], [(182, 84), (171, 72), (162, 86)]]))
neon(4, (70, 255, 150), words("OPEN", 58, "Tomorrow-Black.ttf"))
neon(5, (60, 170, 255), wire([ring(112, 64, 58, 27, 38, 322), [(158, 48), (200, 90), (200, 38), (158, 81)], ring(80, 56, 3, 3)]))
neon(6, (255, 200, 60), wire([[(30 + k * 62, 26), (70 + k * 62, 64), (30 + k * 62, 102)] for k in range(3)], 11))
neon(7, (190, 90, 255), words("Hotel", 74))


def stencil(n, text, size, rule=True):
    img = Image.new("RGBA", (W * K, H * K), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    d.text((W * K / 2, H * K * 0.5), text, fill=(244, 237, 224, 255), font=font("SairaStencilOne.ttf", size), anchor="mm")
    if rule:
        for y in (26, 98):
            d.rectangle([24 * K, y * K, 232 * K, (y + 5) * K], fill=(244, 237, 224, 255))
    put(n, img)


for k, (t, s) in enumerate([("FOLDLINE", 48), ("KRAFT", 62), ("ORIGAMI", 52), ("CARDCO", 56)]):
    stencil(8 + k, t, s)
stencil(12, "PAPER STAR", 40, False)
stencil(13, "PIER 7", 66, False)
stencil(14, "SLOW", 84, False)
stencil(15, "DOCK 4", 62, False)
sheet.save("assets/textures/signs.png", optimize=True)
