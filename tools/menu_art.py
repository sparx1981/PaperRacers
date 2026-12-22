"""Makes the pictures behind the menu pages from the clean title art, and the paper grain laid over every card:
    python3 tools/menu_art.py
    assets/ui/garage.jpg   car choice: the cardboard ramp in focus, the track behind it blurred
    assets/ui/desk.jpg     every other page: the whole scene blurred
    assets/ui/grain.png    soft brown blotches, tileable
"""
from pathlib import Path
import random
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "ui"
OUT.mkdir(parents=True, exist_ok=True)
art = Image.open(ROOT / "tools" / "title_clean.jpg").convert("RGB")

# 1700 x 720 menu units, of which a 1560-wide phone shows the left part.
view = art.crop((745, 369, 745 + 1479, 369 + 626)).resize((1920, 813), Image.LANCZOS)
soft = view.filter(ImageFilter.GaussianBlur(6))
ramp = Image.new("L", (1, 813))
for y in range(813):
    ramp.putpixel((0, y), int(255 * min(max((y / 813 - 0.50) / 0.08, 0), 1)))
Image.composite(view, soft, ramp.resize((1920, 813))).save(OUT / "garage.jpg", quality=90)

desk = art.resize((1280, 591), Image.LANCZOS).filter(ImageFilter.GaussianBlur(4))
desk.save(OUT / "desk.jpg", quality=88)

# Several sizes of smooth noise added up; wrapping each one before enlarging it makes the edges meet.
random.seed(5)
n = 256
total = [0.0] * (n * n)
for cells, weight in ((8, 1.0), (16, 0.7), (32, 0.45), (128, 0.3)):
    small = Image.new("L", (cells, cells))
    small.putdata([random.randrange(256) for _ in range(cells * cells)])
    wide = Image.new("L", (cells * 3, cells * 3))
    for x in range(3):
        for y in range(3):
            wide.paste(small, (x * cells, y * cells))
    big = wide.resize((n * 3, n * 3), Image.BICUBIC).crop((n, n, n * 2, n * 2))
    for i, v in enumerate(big.tobytes()):
        total[i] += (v / 255 - 0.5) * weight
grain = Image.new("RGBA", (n, n))
grain.putdata([(89, 56, 26, int(min(max(t * 0.24 + 0.04, 0), 0.22) * 255)) for t in total])
grain.save(OUT / "grain.png")
