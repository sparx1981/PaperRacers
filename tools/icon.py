"""The app's icon from the picture tools/icon.jpg: whole, and in the layers Android cuts to each phone's own shape.

    python3 tools/icon.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/icon"
SEEN = 432 * 72 / 108      # of a layer, the part a launcher shows


def main():
    src = Image.open(ROOT / "tools/icon.jpg").convert("RGB")
    rgb = np.asarray(src, float) / 255
    colourful = rgb.max(-1) - rgb.min(-1) > 0.13      # card, where the sheet behind it and its shadow are grey
    parts, _ = ndimage.label(ndimage.binary_opening(colourful, iterations=3))
    frame = parts == np.bincount(parts.ravel())[1:].argmax() + 1
    frame = ndimage.binary_erosion(ndimage.binary_fill_holes(ndimage.binary_closing(frame, iterations=6)), iterations=3)
    mask = Image.fromarray((frame * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.5))
    cut = src.copy()
    cut.putalpha(mask)
    cut = cut.crop(mask.point(lambda v: 255 if v > 127 else 0).getbbox())
    side = max(cut.size)
    whole = Image.new("RGBA", (side, side))
    whole.paste(cut, ((side - cut.width) // 2, (side - cut.height) // 2))
    OUT.mkdir(exist_ok=True)
    whole.resize((512, 512), Image.LANCZOS).save(OUT / "icon.png")
    whole.resize((192, 192), Image.LANCZOS).save(OUT / "icon_192.png")

    # In front: the picture, its card frame just reaching the edge of what is shown.
    size = round(SEEN * 1.03)
    front = Image.new("RGBA", (432, 432))
    front.paste(whole.resize((size, size), Image.LANCZOS), ((432 - size) // 2,) * 2)
    front.save(OUT / "front.png")

    # Behind: plain card like the frame's.
    strip = np.asarray(src.crop((420, 22, 940, 92)), float)
    tone = strip.reshape(-1, 3).mean(0)
    rng = np.random.default_rng(3)
    grain = ndimage.gaussian_filter(rng.normal(size=(432, 432)), (1.2, 5), mode="wrap")
    Image.fromarray(np.clip(tone + grain[..., None] / grain.std() * 3.0, 0, 255).astype("uint8")).save(OUT / "back.png")

    # One colour, for phones that tint every icon alike: the lettering.
    dark = (rgb.max(-1) < 0.36) & (np.arange(rgb.shape[0])[:, None] < 860 * rgb.shape[0] / 2048 + 0)
    dark[:, : int(0.15 * rgb.shape[1])] = False
    parts, _ = ndimage.label(ndimage.binary_opening(dark, iterations=5))
    big = np.flatnonzero(np.bincount(parts.ravel()) > 12000 * (rgb.shape[0] / 2048) ** 2)
    ink = Image.fromarray((np.isin(parts, big[big > 0]) * 255).astype("uint8"))
    ink = ink.crop(ink.getbbox())
    wide = round(SEEN * 0.80)
    ink = ink.resize((wide, round(ink.height * wide / ink.width)), Image.LANCZOS)
    mono = Image.new("RGBA", (432, 432), (255, 255, 255, 0))
    mono.paste(Image.new("RGBA", ink.size, (255, 255, 255, 255)), ((432 - ink.width) // 2, (432 - ink.height) // 2), ink)
    mono.save(OUT / "one_colour.png")


if __name__ == "__main__":
    main()
