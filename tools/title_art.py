"""Makes the title and loading pictures. Run again after changing the version in project.godot:
    python3 tools/title_art.py
title_clean.jpg is the art with no lettering, and title_base.jpg the same with what title_dust.py changes; title_source.jpg is the same art with the lettering, from
which the "Paper Racers" title and the loading label are cut.
    assets/title/title.jpg   art and title (the game adds "Tap to start" and the version)
    assets/title/boot.png    the loading screen: the same with "Folding the track..." and the version
With a folder it makes only what the marketing video needs, there: bare.png, the title before the small card is stuck on it, and tag.png,
that card by itself.
"""
import random
import re
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from studio import mark  # noqa: E402
OUT = ROOT / "assets" / "title"
LOGO = (60, 40, 940, 610)          # boxes holding each piece of lettering, in picture pixels
FOLD = (40, 1068, 452, 1166)
TAG = [(555, 495), (873, 463), (881, 540), (562, 572)]      # inside the frame of the small card on the logo
WORDS = ["PAPER RALLY'S", "CRAZIER SIBLING"]
CARD = [(536, 477), (881, 441), (892, 448), (901, 546), (893, 556), (556, 589), (544, 580), (537, 508)]      # the outside of that small card
VERSION = (2336, 1076, 2530, 1152)
STUDIO = (1030, 1058)              # where the maker's card hangs, by its top left corner


def cut(lettered, clean, box):
    """The lettered card inside `box`, everything else see-through: it is whatever differs from the clean art."""
    a, b = lettered.crop(box), clean.crop(box)
    r, g, bl = ImageChops.difference(a, b).split()
    mask = ImageChops.lighter(ImageChops.lighter(r, g), bl).point(lambda v: 255 if v > 30 else 0)
    mask = mask.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(5))      # drop speckle
    mask = mask.filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.MinFilter(15))    # close gaps
    # Anything the outside cannot reach is part of the card, even where it matches the art behind.
    framed = Image.new("L", (mask.width + 2, mask.height + 2), 0)
    framed.paste(mask, (1, 1))
    ImageDraw.floodfill(framed, (0, 0), 128)
    mask = framed.crop((1, 1, mask.width + 1, mask.height + 1)).point(lambda v: 0 if v == 128 else 255)
    piece = a.convert("RGBA")
    piece.putalpha(mask.filter(ImageFilter.GaussianBlur(0.8)))
    return piece


def lay(picture, piece, at):
    """Put a cut card on the picture with a soft drop shadow."""
    shadow = Image.new("RGBA", picture.size, (0, 0, 0, 0))
    shade = Image.new("RGBA", piece.size, (60, 34, 14, 255))
    shade.putalpha(piece.getchannel("A").point(lambda v: v * 2 // 5))
    shadow.paste(shade, (at[0] + 5, at[1] + 9))
    picture.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(7)))
    picture.alpha_composite(piece, at)


def reword(piece):
    """New words on the small card under the title: the old ones are filled in with the card round them."""
    k = 4
    inside = Image.new("L", piece.size, 0)
    ImageDraw.Draw(inside).polygon([(x - LOGO[0], y - LOGO[1]) for x, y in TAG], fill=255)
    old = ImageChops.multiply(piece.convert("L").point(lambda v: 255 if v < 176 else 0), inside).filter(ImageFilter.MaxFilter(9))
    old = ImageChops.multiply(old, inside)
    rgb = piece.convert("RGB")
    pixels = np.asarray(rgb, dtype=float)
    keep = np.asarray(ImageChops.subtract(inside, old), dtype=float) / 255.0
    bell = np.exp(-(np.arange(-40, 41) / 15.0) ** 2)
    def soft(v):
        for axis in (0, 1):
            v = np.apply_along_axis(np.convolve, axis, v, bell / bell.sum(), "same")
        return v
    weight = np.maximum(soft(keep), 1e-6)
    filled = np.stack([soft(pixels[..., c] * keep) / weight for c in range(3)], axis=-1)
    paper = Image.fromarray(np.clip(filled, 0, 255).astype("uint8"))
    alpha = piece.getchannel("A")
    rgb.paste(paper, mask=old.filter(ImageFilter.GaussianBlur(0.8)))
    font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "RobotoCondensed.ttf"), 42 * k)
    font.set_variation_by_axes([800])
    lines = Image.new("L", (340 * k, 100 * k), 0)
    draw = ImageDraw.Draw(lines)
    for n, words in enumerate(WORDS):
        draw.text((170 * k, (30 + n * 41) * k), words, font=font, fill=255, anchor="mm")
    lines = lines.rotate(5.5, Image.BICUBIC, expand=True)
    lines = lines.resize((lines.width // k, lines.height // k), Image.LANCZOS)
    middle = (sum(p[0] for p in TAG) / 4 - LOGO[0], sum(p[1] for p in TAG) / 4 - LOGO[1])
    rgb.paste((49, 38, 32), (round(middle[0] - lines.width / 2), round(middle[1] - lines.height / 2)), lines)
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def apart(piece):
    """The big card and the small one that lies over its corner, each by itself. What the small one hid of the big one is put together from
    the rest of its lower edge, which rises six in a hundred, up to a cut corner like its others."""
    small = piece.copy()
    small.putalpha(ImageChops.multiply(piece.getchannel("A"), _shape(piece.size, CARD).filter(ImageFilter.GaussianBlur(0.8))))
    hole = _shape(piece.size, CARD, 9)
    big = piece.copy()
    big.putalpha(ImageChops.multiply(piece.getchannel("A"), ImageChops.invert(hole)))
    strip = piece.copy()      # from under the letters down
    strip.putalpha(ImageChops.multiply(piece.getchannel("A"), _shape(piece.size, [(125, 484), (497, 462), (497, 490), (125, 513)])))
    moved = Image.new("RGBA", piece.size, (0, 0, 0, 0))
    corner = [(906, 416), (866, 466)]
    shade = tuple(int(v) for v in np.percentile(np.asarray(piece.convert("RGB"))[400:425, 480:790].reshape(-1, 3), 70, axis=0))      # its paper
    ImageDraw.Draw(moved).polygon([(x - LOGO[0], y - LOGO[1]) for x, y in [(530, 440), (860, 420), (906, 400)] + corner + [(530, 482)]], fill=shade + (255,))
    laid = Image.new("RGBA", piece.size, (0, 0, 0, 0))
    laid.paste(strip, (375, -23))
    moved.alpha_composite(laid)
    moved.putalpha(ImageChops.multiply(moved.getchannel("A"), _shape(piece.size, [(500, 380), (912, 380)] + corner + [(864, 500), (500, 530)])))
    draw = ImageDraw.Draw(moved)
    spot = lambda t, out: (corner[0][0] + (corner[1][0] - corner[0][0]) * t - LOGO[0] + 4 * out, corner[0][1] + (corner[1][1] - corner[0][1]) * t - LOGO[1] + 4 * out)
    draw.polygon([spot(0, 0), spot(1, 0), spot(1, 1), spot(0, 1)], fill=(126, 88, 56, 255))
    for k in range(12):
        draw.line([spot(k / 12, 0), spot((k + 0.5) / 12, 1)], fill=(84, 56, 36, 255), width=2)
    moved.putalpha(ImageChops.multiply(moved.getchannel("A"), hole))
    big.alpha_composite(moved)
    return big, small


def _shape(size, corners, grow=0):
    shape = Image.new("L", size, 0)
    ImageDraw.Draw(shape).polygon([(x - LOGO[0], y - LOGO[1]) for x, y in corners], fill=255)
    return shape.filter(ImageFilter.MaxFilter(grow * 2 + 1)) if grow else shape


def makers():
    """The studio's name on a torn card, with its badge."""
    k = 3
    font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "RobotoCondensed.ttf"), 41 * k)
    font.set_variation_by_axes([800])
    words = "POLYMORPHIC STUDIO"
    w, h = int(font.getlength(words)) + 118 * k, 76 * k
    card = Image.new("RGBA", (w + 24 * k, h + 24 * k), (0, 0, 0, 0))
    draw = ImageDraw.Draw(card)
    rng = random.Random(5)
    def torn(inset):
        x0, y0, x1, y1 = 12 * k + inset, 12 * k + inset, 12 * k + w - inset, 12 * k + h - inset
        top = [(x, y0 + rng.uniform(-1.6, 1.6) * k) for x in range(x0, x1, 15 * k)]
        low = [(x, y1 + rng.uniform(-1.6, 1.6) * k) for x in range(x1, x0, -15 * k)]
        return top + [(x1, y0), (x1 + rng.uniform(-2, 2) * k, (y0 + y1) / 2)] + low + [(x0, y1), (x0 + rng.uniform(-2, 2) * k, (y0 + y1) / 2)]
    draw.polygon(torn(0), fill=(112, 86, 62, 255))
    draw.polygon(torn(5 * k), fill=(244, 232, 205, 255))
    mark(draw, 60 * k, 12 * k + h / 2, 25 * k)
    draw.text((98 * k, 12 * k + h / 2 + k), words, font=font, fill=(52, 38, 28), anchor="lm")
    card = card.resize((card.width // k, card.height // k), Image.LANCZOS)
    return card.rotate(2.2, Image.BICUBIC, expand=True)


def main():
    version = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text()).group(1)
    source = Image.open(ROOT / "tools" / "title_source.jpg").convert("RGB")
    clean = Image.open(ROOT / "tools" / "title_clean.jpg").convert("RGB")
    title = Image.open(ROOT / "tools" / "title_base.jpg").convert("RGBA")
    lay(title, makers(), STUDIO)
    if len(sys.argv) > 1:
        big, small = apart(reword(cut(source, clean, LOGO)))
        lay(title, big, LOGO[:2])
        title.convert("RGB").save(Path(sys.argv[1]) / "bare.png")
        small.crop(small.getbbox()).save(Path(sys.argv[1]) / "tag.png")
        print("the small card goes at", [a + b for a, b in zip(LOGO[:2], small.getbbox()[:2])])
        return
    lay(title, reword(cut(source, clean, LOGO)), LOGO[:2])
    OUT.mkdir(parents=True, exist_ok=True)
    title.convert("RGB").save(OUT / "title.jpg", quality=92)

    boot = title.copy()
    lay(boot, cut(source, clean, FOLD), FOLD[:2])
    draw = ImageDraw.Draw(boot)
    draw.rounded_rectangle(VERSION, 8, fill=(244, 232, 205), outline=(112, 86, 62), width=6)
    font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "RobotoCondensed.ttf"), 40)
    font.set_variation_by_axes([700])
    draw.text(((VERSION[0] + VERSION[2]) / 2, (VERSION[1] + VERSION[3]) / 2), "V" + version, font=font, fill=(52, 38, 28), anchor="mm")
    boot.convert("RGB").save(OUT / "boot.png", optimize=True)


main()
