"""Cards for the crowd to hold up: 4 by 2, cut card with marker lettering. Writes assets/textures/crowd_cards.png."""
import math, os, random
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, S = 128, 96, 4
sheet = Image.new("RGB", (W * 4, H * 2))
font = lambda n: ImageFont.truetype(os.path.join(HERE, "assets/fonts/Tomorrow-Black.ttf"), n * S)
random.seed(4)

def card(back, draw):
    im = Image.new("RGB", (W * S, H * S), "#c39a63")
    d = ImageDraw.Draw(im)
    e = 5 * S
    d.polygon([(e, e + 3), (W * S // 2, e - 5), (W * S - e, e + 4), (W * S - e - 3, H * S - e), (e + 4, H * S - e - 2)], fill=back)
    draw(d)
    return im.resize((W, H), Image.LANCZOS)

def words(*rows, ink="#22202a", size=44):
    def go(d):
        f = font(size)
        step = H * S / (len(rows) + 0.15)
        for k, r in enumerate(rows):
            d.text((W * S / 2, step * (k + 0.56)), r, font=f, fill=ink, anchor="mm")
    return go

def star(d):
    p = [(W * S / 2 + math.sin(math.pi * k / 5) * (38 if k % 2 == 0 else 16) * S, H * S / 2 - math.cos(math.pi * k / 5) * (38 if k % 2 == 0 else 16) * S + 6) for k in range(10)]
    d.polygon(p, fill="#f2b63c", outline="#22202a", width=3 * S)

def heart(d):
    p = []
    for k in range(60):
        t = math.tau * k / 60
        p.append((W * S / 2 + 2.35 * S * 16 * math.sin(t) ** 3, H * S / 2 - 2.35 * S * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) - 3 * S))
    d.polygon(p, fill="#d8323a")

def flag(d):
    n = 14 * S
    for x in range(8):
        for y in range(6):
            if (x + y) % 2 == 0:
                d.rectangle([8 * S + x * n, 6 * S + y * n, 8 * S + x * n + n, 6 * S + y * n + n], fill="#22202a")

made = [card("#f6eedd", words("GO!", ink="#c4302b", size=54)), card("#f2b63c", words("No.1", size=42)), card("#f6eedd", heart), card("#2f6fa8", star),
        card("#e85a48", words("FLAT", "OUT", ink="#f6eedd", size=36)), card("#f6eedd", flag), card("#5fae72", words("WOW", ink="#f6eedd", size=42)), card("#f6eedd", words("FULL", "SEND", ink="#2f6fa8", size=34))]
for k, im in enumerate(made):
    sheet.paste(im, (k % 4 * W, k // 4 * H))
sheet.save(os.path.join(HERE, "assets/textures/crowd_cards.png"))
