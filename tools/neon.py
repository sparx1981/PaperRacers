"""Draws the city's sign sheet, 1024 x 1024: eight tall signs (128 x 512), then eight wide ones (256 x 128), then two
big screens (512 x 256). Needs two free fonts that are not kept here, only the pictures drawn with them:
Dela Gothic One and RocknRoll One (both SIL OFL). Run: python3 tools/neon.py <folder holding the two .ttf files>"""
import math
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

K = 3
sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
DELA = f"{sys.argv[1]}/dela-gothic-one.ttf"
ROCK = f"{sys.argv[1]}/rocknroll-one.ttf"
TALL_BAR = str.maketrans({"ー": "｜"})       # the long-vowel stroke stands upright in a column


def font(name, size):
    return ImageFont.truetype(name, size * K)


def put(img, x, y, w, h):
    sheet.paste(img.resize((w, h), Image.LANCZOS), (x, y))


def column(d, w, text, name, size, step, fill):
    """Letters one under another, as Japanese signs are read."""
    f = font(name, size)
    top = (512 - step * (len(text) - 1)) / 2
    for i, ch in enumerate(text):
        y = (top + i * step) * K
        if ch == "ー":
            d.rounded_rectangle([w * K / 2 - size * K * 0.09, y - size * K * 0.38, w * K / 2 + size * K * 0.09, y + size * K * 0.38], 6 * K, fill=fill)
        else:
            d.text((w * K / 2, y), ch, font=f, fill=fill, anchor="mm")


def halo(mask, col, core, spread=8, k=0.6):
    """Tubes: a pale core and a coloured glow round it."""
    soft = mask.filter(ImageFilter.GaussianBlur(spread * K)).point(lambda v: min(255, int(v * 1.6)))
    pale = tuple(int(c + (255 - c) * core) for c in col)
    img = Image.new("RGBA", mask.size, col + (0,))
    img.paste(Image.new("RGBA", mask.size, pale + (0,)), (0, 0), mask.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(2)))
    img.putalpha(ImageChops.lighter(mask, soft.point(lambda v: int(v * k))))
    return img


def light_box(w, h, ground, edge, draw):
    """A lit plastic box: coloured face, bright rim, lettering."""
    img = Image.new("RGBA", (w * K, h * K), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([5 * K, 5 * K, (w - 5) * K, (h - 5) * K], 12 * K, fill=ground + (255,), outline=edge + (255,), width=6 * K)
    draw(d)
    return img


def tubes(w, h, col, draw, rim=True):
    m = Image.new("L", (w * K, h * K), 0)
    d = ImageDraw.Draw(m)
    if rim:
        d.rounded_rectangle([9 * K, 9 * K, (w - 9) * K, (h - 9) * K], 14 * K, outline=255, width=5 * K)
    draw(d)
    lit = halo(m, col, 0.72)
    back = Image.new("RGBA", m.size, (0, 0, 0, 0))
    ImageDraw.Draw(back).rounded_rectangle([3 * K, 3 * K, (w - 3) * K, (h - 3) * K], 16 * K, fill=tuple(int(c * 0.13) + 8 for c in col) + (255,))
    back.alpha_composite(lit)
    return back


PINK, BLUE, GOLD, RED, GREEN, VIOLET, WHITE = (255, 60, 150), (40, 210, 255), (255, 186, 50), (255, 58, 44), (60, 255, 150), (180, 96, 255), (255, 250, 240)
tall = [
    light_box(128, 512, (214, 36, 30), WHITE, lambda d: column(d, 128, "ラーメン", DELA, 96, 112, WHITE)),
    tubes(128, 512, PINK, lambda d: column(d, 128, "カラオケ", ROCK, 92, 112, 255)),
    light_box(128, 512, (250, 240, 214), (200, 40, 30), lambda d: column(d, 128, "居酒屋", DELA, 98, 146, (190, 28, 24))),
    tubes(128, 512, BLUE, lambda d: column(d, 128, "ホテル", ROCK, 98, 146, 255)),
    light_box(128, 512, (44, 26, 120), (90, 240, 255), lambda d: column(d, 128, "ゲーム", DELA, 98, 146, (120, 246, 255))),
    tubes(128, 512, GOLD, lambda d: column(d, 128, "寿司", DELA, 92, 190, 255)),
    light_box(128, 512, (16, 128, 84), WHITE, lambda d: column(d, 128, "薬局", DELA, 92, 190, WHITE)),
    tubes(128, 512, VIOLET, lambda d: column(d, 128, "映画館", ROCK, 98, 146, 255)),
]
for i, t in enumerate(tall):
    put(t, i * 128, 0, 128, 512)


def word(w, h, text, name, size, fill, y=0.5):
    return lambda d: d.text((w * K / 2, h * K * y), text, font=font(name, size), fill=fill, anchor="mm")


def noodles(d):
    d.arc([70 * K, 8 * K, 186 * K, 114 * K], 10, 170, fill=255, width=7 * K)
    d.line([(64 * K, 66 * K), (192 * K, 66 * K)], fill=255, width=7 * K)
    for x in (100, 116, 132):
        d.line([(x * K, 60 * K), ((x + 8) * K, 40 * K), (x * K, 24 * K)], fill=255, width=5 * K, joint="curve")
    d.line([(150 * K, 62 * K), (204 * K, 18 * K)], fill=255, width=5 * K)


wide = [
    tubes(256, 128, RED, word(256, 128, "営業中", ROCK, 66, 255)),
    light_box(256, 128, (255, 206, 40), (30, 26, 34), word(256, 128, "紙レーサー", DELA, 42, (30, 26, 34))),
    tubes(256, 128, GREEN, word(256, 128, "24H", DELA, 76, 255)),
    tubes(256, 128, GOLD, noodles, False),
    light_box(256, 128, (24, 60, 170), WHITE, word(256, 128, "おりがみ", DELA, 50, WHITE)),
    tubes(256, 128, PINK, word(256, 128, "ARCADE", DELA, 38, 255)),
    light_box(256, 128, (236, 74, 132), WHITE, word(256, 128, "酒と肉", DELA, 62, WHITE)),
    tubes(256, 128, BLUE, word(256, 128, "RACE TV", DELA, 36, 255)),
]
for i, t in enumerate(wide):
    put(t, i % 4 * 256, 512 + i // 4 * 128, 256, 128)


def screen(ground, draw):
    img = Image.new("RGBA", (512 * K, 256 * K), ground + (255,))
    draw(ImageDraw.Draw(img))
    return img


def poly(d, pts, col):
    d.polygon([(x * K, y * K) for x, y in pts], fill=col)


def crane(d):
    for i in range(9):
        a = i / 9 * math.tau
        poly(d, [(256, 128), (256 + 620 * math.cos(a), 128 + 620 * math.sin(a)), (256 + 620 * math.cos(a + 0.35), 128 + 620 * math.sin(a + 0.35))], (255, 116, 82))
    poly(d, [(250, 150), (120, 20), (300, 110)], WHITE)
    poly(d, [(250, 150), (300, 110), (400, 24), (320, 170)], (232, 222, 214))
    poly(d, [(250, 150), (320, 170), (264, 226)], (208, 192, 188))
    poly(d, [(250, 150), (180, 172), (86, 96), (128, 108), (196, 140)], (250, 244, 236))
    poly(d, [(320, 170), (300, 130), (372, 136), (452, 92), (384, 166)], (240, 232, 224))


def racer(d):
    for i in range(12):
        poly(d, [(-60 + i * 60, 256), (0 + i * 60, 256), (120 + i * 60, 0), (60 + i * 60, 0)], (30, 40, 120) if i % 2 else (44, 60, 168))
    poly(d, [(0, 196), (512, 196), (512, 206), (0, 206)], (255, 210, 60))
    poly(d, [(70, 176), (84, 128), (168, 116), (214, 70), (340, 70), (388, 116), (448, 128), (456, 176)], (230, 48, 38))
    poly(d, [(190, 114), (224, 82), (272, 82), (272, 114)], (150, 236, 255))
    poly(d, [(284, 114), (284, 82), (330, 82), (362, 114)], (150, 236, 255))
    poly(d, [(84, 146), (452, 146), (454, 158), (80, 158)], WHITE)
    for x in (146, 376):
        d.ellipse([(x - 34) * K, 146 * K, (x + 34) * K, 214 * K], fill=(26, 24, 34))
        d.ellipse([(x - 16) * K, 164 * K, (x + 16) * K, 196 * K], fill=(226, 226, 232))
    d.text((256 * K, 36 * K), "PAPER RACERS", font=font(DELA, 38), fill=WHITE, anchor="mm")


put(screen((236, 72, 56), crane), 0, 768, 512, 256)
put(screen((36, 50, 144), racer), 512, 768, 512, 256)
sheet.save("assets/textures/neon.png", optimize=True)
