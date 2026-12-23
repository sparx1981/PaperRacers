"""Makes the title and loading pictures. Run again after changing the version in project.godot:
    python3 tools/title_art.py
title_clean.jpg is the art with no lettering, and title_base.jpg the same with what title_dust.py changes; title_source.jpg is the same art with the lettering, from
which the "Paper Racers" title and the loading label are cut.
    assets/title/title.jpg   art and title (the game adds "Tap to start" and the version)
    assets/title/boot.png    the loading screen: the same with "Folding the track..." and the version
"""
import re
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "title"
LOGO = (60, 40, 940, 610)          # boxes holding each piece of lettering, in picture pixels
FOLD = (40, 1068, 452, 1166)
VERSION = (2336, 1076, 2530, 1152)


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


def main():
    version = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text()).group(1)
    source = Image.open(ROOT / "tools" / "title_source.jpg").convert("RGB")
    clean = Image.open(ROOT / "tools" / "title_clean.jpg").convert("RGB")
    title = Image.open(ROOT / "tools" / "title_base.jpg").convert("RGBA")
    lay(title, cut(source, clean, LOGO), LOGO[:2])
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
