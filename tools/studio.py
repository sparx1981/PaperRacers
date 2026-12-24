"""Draws the studio's own adverts (tools/sponsors/polymorphic_*.png), in the style of the other sponsors' boards.
Run: python3 tools/studio.py, then tools/boards.py"""
from PIL import Image, ImageDraw, ImageFilter, ImageFont

K = 3
CREAM, INK, RED, GOLD, LINE, PALE = "#f6eedd", "#26201c", "#c8553d", "#e8b04a", (120, 190, 225), "#bfe0f2"


def font(name, size, weight=None):
    f = ImageFont.truetype(f"assets/fonts/{name}", int(size * K))
    if weight:
        f.set_variation_by_axes([weight])
    return f


def mark(d, x, y, r):
    """The studio's six-sided badge with a folded cube in it."""
    hexa = lambda q: [(x + q * a, y + q * b) for a, b in [(0, -1), (.87, -.5), (.87, .5), (0, 1), (-.87, .5), (-.87, -.5)]]
    d.polygon(hexa(r * 1.08), fill=INK)
    d.polygon(hexa(r), fill=RED)
    c = r * .62
    d.polygon([(x, y - c * .75), (x + c, y - c * .28), (x, y + c * .2), (x - c, y - c * .28)], fill=CREAM)
    d.polygon([(x + c, y - c * .28), (x + c, y + c * .5), (x, y + c), (x, y + c * .2)], fill=GOLD)


def board(w, h, name, small, badge, at, spot, wide):
    img = Image.new("RGB", (w * K, h * K), "#1f3f5c")
    glow = Image.new("L", img.size, 0)
    ImageDraw.Draw(glow).ellipse([w * K * .35, -h * K * .4, w * K * 1.1, h * K * 1.4], fill=90)
    img.paste("#2f6288", mask=glow.filter(ImageFilter.GaussianBlur(120 * K / 2)))
    d = ImageDraw.Draw(img, "RGBA")
    for k in range(0, w, 32):
        d.line([(k * K, 0), (k * K, h * K)], fill=LINE + (70 if k % 160 == 0 else 28,), width=K if k % 160 else K + 1)
    for k in range(0, h, 32):
        d.line([(0, k * K), (w * K, k * K)], fill=LINE + (70 if k % 160 == 0 else 28,), width=K if k % 160 else K + 1)
    # the car, half still a drawing
    pic = Image.open("tools/title_car.png").convert("RGBA")
    pic = pic.crop(pic.getbbox())
    pic = pic.resize((wide * K, wide * K * pic.height // pic.width), Image.LANCZOS)
    a = pic.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    edge = Image.eval(pic.convert("L").filter(ImageFilter.GaussianBlur(K * .8)).filter(ImageFilter.FIND_EDGES), lambda v: min(255, v * 7))
    rim = Image.eval(a.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(5)), lambda v: v)
    ink = Image.new("RGBA", pic.size, (170, 226, 248, 255))
    ink.putalpha(Image.composite(edge, Image.new("L", pic.size, 0), a).filter(ImageFilter.MaxFilter(3)))
    line = Image.new("RGBA", pic.size, (170, 226, 248, 255)); line.putalpha(rim)
    ink.alpha_composite(line)
    fade = Image.linear_gradient("L").rotate(90).resize(pic.size).point(lambda v: max(0, min(255, int((v - 96) * 5))))
    solid = pic.copy(); solid.putalpha(Image.composite(pic.getchannel("A"), Image.new("L", pic.size, 0), fade))
    inv = fade.point(lambda v: 255 - v)
    ink.putalpha(Image.composite(ink.getchannel("A"), Image.new("L", pic.size, 0), inv))
    base = img.convert("RGBA")
    shade = Image.new("RGBA", base.size, (0, 0, 0, 0))
    ImageDraw.Draw(shade).ellipse([(spot[0] + wide * .06) * K, spot[1] * K + pic.height * .72, (spot[0] + wide * .98) * K, spot[1] * K + pic.height * 1.05], fill=(8, 18, 28, 120))
    base.alpha_composite(shade.filter(ImageFilter.GaussianBlur(9 * K)))
    base.alpha_composite(ink, (spot[0] * K, spot[1] * K)); base.alpha_composite(solid, (spot[0] * K, spot[1] * K))
    d = ImageDraw.Draw(base)
    x, y = at
    mark(d, badge[0] * K, badge[1] * K, badge[2] * K)
    f = font("Roboto.ttf", name)
    try:
        f.set_variation_by_axes([900, 100])
    except Exception:
        pass
    d.text(((x + 3) * K, (y + 4) * K), "Polymorphic", font=f, fill="#132637", anchor="ls")
    d.text((x * K, y * K), "Polymorphic", font=f, fill=CREAM, anchor="ls")
    g = font("RobotoCondensed.ttf", small, 700)
    px = x * K + K
    for ch in "STUDIO":
        d.text((px, (y + small * 1.28) * K), ch, font=g, fill=GOLD, anchor="ls")
        px += g.getlength(ch) + small * .28 * K
    t = font("RobotoCondensed.ttf", small * .92, 700)
    if h < 400:
        d.text((x * K, (y + small * 2.75) * K), "The makers of Paper Racers", font=t, fill=PALE, anchor="ls")
    else:
        for n, words in enumerate(["The makers of", "Paper Racers"]):
            d.text((x * K, (y + small * (2.9 + n * 1.15)) * K), words, font=t, fill=PALE, anchor="ls")
    mask = Image.new("L", base.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w * K - 1, h * K - 1], 22 * K, fill=255)
    out = Image.new("RGBA", base.size, (0, 0, 0, 0)); out.paste(base, mask=mask)
    ImageDraw.Draw(out).rounded_rectangle([K, K, w * K - K, h * K - K], 22 * K, outline="#3a302a", width=5 * K)
    return out.resize((w, h), Image.LANCZOS)


if __name__ == "__main__":
    board(1024, 256, 84, 34, (84, 100, 44), (146, 118), (700, 38), 290).save("tools/sponsors/polymorphic_banner.png")
    board(1024, 512, 108, 46, (104, 128, 60), (186, 152), (500, 238), 480).save("tools/sponsors/polymorphic_billboard.png")
