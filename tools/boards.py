"""Draws the printed adverts used on hoardings, stands, lorries and road signs: 2 across, 8 down, each 512 x 128.
Run: python3 tools/boards.py"""
import math
from PIL import Image, ImageDraw, ImageFont

W, H, K = 512, 128, 2
sheet = Image.new("RGB", (W * 2, H * 8))
BIG, FAT, THIN, HAND = "SairaStencilOne.ttf", "Tomorrow-Black.ttf", "RobotoCondensed.ttf", "Caveat.ttf"
CREAM, INK, RED, BLUE, GOLD, GREEN, PINK, TEAL = "#f6eedd", "#26262e", "#c8362c", "#24539a", "#f0b32e", "#2f7d4f", "#e0658c", "#2a8c93"


def font(name, size, wdth=None):
    f = ImageFont.truetype(f"assets/fonts/{name}", size * K)
    if name == HAND:
        f.set_variation_by_axes([700])
    return f


class Board:
    def __init__(self, n, ground):
        self.n, self.img = n, Image.new("RGB", (W * K, H * K), ground)
        self.d = ImageDraw.Draw(self.img)

    def poly(self, col, *pts):
        self.d.polygon([(x * K, y * K) for x, y in pts], fill=col)

    def oval(self, col, x, y, r, ry=None):
        ry = ry or r
        self.d.ellipse([(x - r) * K, (y - ry) * K, (x + r) * K, (y + ry) * K], fill=col)

    def text(self, s, x, y, size, col, name=BIG, room=470):
        f = font(name, size)
        while f.getlength(s) > room * K:
            size -= 2
            f = font(name, size)
        self.d.text((x * K, y * K), s, font=f, fill=col, anchor="mm", stroke_width=K if name in (HAND, THIN) else 0, stroke_fill=col)

    def done(self):
        sheet.paste(self.img.resize((W, H), Image.LANCZOS), (self.n % 2 * W, self.n // 2 * H))


b = Board(0, RED)                                   # tyres
b.oval(INK, 70, 64, 52); b.oval(CREAM, 70, 64, 27); b.oval(RED, 70, 64, 12)
for k in range(12):
    a = k / 12 * math.tau
    b.poly(CREAM, *[(70 + r * math.cos(a + t), 64 + r * math.sin(a + t)) for r, t in ((44, -.05), (51, -.05), (51, .05), (44, .05))])
b.text("FOLDLINE", 312, 48, 74, CREAM, room=350); b.text("TYRES THAT CREASE CORNERS", 312, 101, 26, GOLD, THIN); b.done()

b = Board(1, GOLD)                                  # cola
for k in range(9):
    b.poly("#e39a22", (k * 70 - 90, 128), (k * 70 - 55, 128), (k * 70 + 25, 0), (k * 70 - 10, 0))
b.text("Crease Cola", 235, 60, 104, RED, HAND, 400)
b.poly(RED, (440, 26), (486, 26), (480, 116), (446, 116)); b.poly(CREAM, (441, 58), (485, 58), (483, 84), (443, 84)); b.poly(INK, (460, 26), (466, 26), (476, 4), (470, 4)); b.done()

b = Board(2, BLUE)                                  # paper star
def star(x, y, r, col):
    b.poly(col, *[(x + (r if k % 2 == 0 else r * .42) * math.sin(k * math.pi / 5), y - (r if k % 2 == 0 else r * .42) * math.cos(k * math.pi / 5)) for k in range(10)])
star(58, 68, 50, GOLD); star(454, 68, 50, GOLD)
b.text("PAPER STAR", 256, 68, 66, CREAM, room=262); b.done()

b = Board(3, CREAM)                                 # origami racing
b.poly(TEAL, (30, 100), (76, 22), (104, 76)); b.poly("#1f6a70", (76, 22), (142, 60), (104, 76)); b.poly("#3fb0b4", (104, 76), (142, 60), (120, 110))
b.text("ORIGAMI", 322, 50, 76, INK, room=330); b.text("RACING  TEAM", 322, 103, 30, RED, FAT); b.done()

b = Board(4, GREEN)                                 # glue
b.poly(CREAM, (40, 118), (40, 52), (56, 38), (56, 22), (74, 6), (92, 22), (92, 38), (108, 52), (108, 118)); b.poly(RED, (56, 38), (56, 22), (74, 6), (92, 22), (92, 38)); b.poly(GOLD, (40, 66), (108, 66), (108, 98), (40, 98))
b.text("STICK-IT", 316, 48, 78, CREAM, room=350); b.text("HOLDS AT 200 KM/H", 316, 102, 28, GOLD, THIN); b.done()

b = Board(5, INK)                                   # fuels
b.poly(PINK, (70, 8), (104, 68), (98, 104), (70, 118), (42, 104), (36, 68)); b.poly("#f4a0b8", (70, 28), (62, 90), (48, 88), (50, 68))
b.text("INKWELL", 318, 48, 78, CREAM, room=350); b.text("RACING FUELS", 318, 102, 32, PINK, FAT); b.done()

b = Board(6, "#ea7a2c")                             # scissors
b.oval(CREAM, 46, 96, 24); b.oval("#ea7a2c", 46, 96, 12); b.oval(CREAM, 46, 34, 24); b.oval("#ea7a2c", 46, 34, 12)
b.poly(CREAM, (60, 82), (142, 26), (150, 36), (68, 100)); b.poly(CREAM, (60, 46), (142, 102), (150, 92), (68, 28))
b.text("SNIPS", 248, 50, 86, INK, room=160); b.text("BRAKES", 418, 50, 48, CREAM, FAT, 150); b.text("STOP SHARP", 330, 104, 30, CREAM, FAT); b.done()

b = Board(7, CREAM)                                 # the game's own
for k in range(26):
    for r in range(2):
        if (k + r) % 2:
            b.poly(INK, (k * 20, r * 10), (k * 20 + 20, r * 10), (k * 20 + 20, r * 10 + 10), (k * 20, r * 10 + 10))
            b.poly(INK, (k * 20, 108 + r * 10), (k * 20 + 20, 108 + r * 10), (k * 20 + 20, 118 + r * 10), (k * 20, 118 + r * 10))
b.text("PAPER RACERS", 256, 63, 76, RED); b.done()

b = Board(8, "#5b2f86")                             # stadium
for k in range(14):
    b.oval(GOLD, 20 + k * 36.3, 10, 6); b.oval(GOLD, 20 + k * 36.3, 118, 6)
b.poly(GOLD, (52, 20), (26, 70), (48, 70), (34, 108), (80, 54), (56, 54), (74, 20)); b.poly(GOLD, (460, 20), (434, 70), (456, 70), (442, 108), (488, 54), (464, 54), (482, 20))
b.text("THUNDER STADIUM", 256, 64, 60, CREAM, room=340); b.done()

b = Board(9, "#1f7a4c")                             # motorway signs
b.d.rounded_rectangle([5 * K, 5 * K, 507 * K, 123 * K], 12 * K, outline=CREAM, width=4 * K)
b.text("PAPER CITY", 210, 42, 50, CREAM, THIN); b.text("Centre  2", 210, 92, 38, CREAM, THIN)
b.poly(CREAM, (440, 18), (478, 60), (452, 60), (452, 110), (428, 110), (428, 60), (402, 60)); b.done()
b = Board(10, "#1f7a4c")
b.d.rounded_rectangle([5 * K, 5 * K, 507 * K, 123 * K], 12 * K, outline=CREAM, width=4 * K)
b.text("DOCKS", 210, 42, 50, CREAM, THIN); b.text("STADIUM", 210, 92, 42, CREAM, THIN)
b.poly(CREAM, (484, 24), (484, 74), (467, 57), (424, 104), (406, 88), (450, 41), (433, 24)); b.done()

b = Board(11, "#f4f1ea")                            # police
b.poly("#1d3f86", (0, 0), (512, 0), (512, 26), (0, 26)); b.poly("#1d3f86", (0, 102), (512, 102), (512, 128), (0, 128))
b.text("POLICE", 256, 65, 84, "#1d3f86", FAT); b.done()

b = Board(12, PINK)                                 # seaside
b.poly("#d79a55", (52, 58), (96, 58), (74, 124)); b.oval(CREAM, 74, 42, 27); b.oval("#f7c6d6", 74, 26, 20); b.oval(RED, 74, 7, 7)
b.text("Ices", 192, 62, 104, CREAM, HAND); b.text("& SHAKES", 396, 66, 50, INK, FAT, 200); b.done()
b = Board(13, TEAL)
b.oval(CREAM, 78, 64, 46, 28); b.poly(CREAM, (112, 64), (150, 34), (142, 64), (150, 94)); b.oval(INK, 54, 56, 5)
b.text("FISH & CHIPS", 326, 64, 60, CREAM, room=330); b.done()
b = Board(14, "#f6d77a")
b.oval("#ef7f3a", 70, 112, 54)
for k in range(9):
    a = math.pi + k / 8 * math.pi
    b.poly("#ef7f3a", *[(70 + r * math.cos(a + t), 112 + r * math.sin(a + t)) for r, t in ((62, -.09), (98, 0), (62, .09))])
b.text("PIER FUNFAIR", 326, 50, 60, BLUE, room=340); b.text("ALL DAY - ALL NIGHT", 326, 102, 28, RED, FAT); b.done()
b = Board(15, "#3a2a24")                            # burgers
b.poly("#d98e3e", (30, 52), (46, 22), (106, 22), (122, 52)); b.poly("#5fae52", (24, 54), (128, 54), (120, 66), (32, 66)); b.poly("#8a4a2c", (30, 68), (122, 68), (122, 84), (30, 84)); b.poly("#d98e3e", (30, 86), (122, 86), (110, 108), (42, 108))
b.text("HOT & FOLDED", 322, 50, 58, GOLD, room=340); b.text("BURGERS", 322, 102, 32, CREAM, FAT); b.done()
sheet.save("assets/textures/boards.png", optimize=True)
