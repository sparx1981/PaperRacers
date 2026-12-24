#!/usr/bin/env python3
"""Puts the marketing video together: splash, scenes cut to the beat of the title music, the words in the title's own style, end card.

    python3 tools/promo/edit.py <folder with a folder of pictures per scene> <folder of words> <splash pictures> <end pictures> \
        <Google Play badge> <title music> <out.mp4> [every]

Pictures come from film.gd and splash.gd, words from labels.gd. `every` 10 makes a quick look with only each tenth picture.
The badge is Google's own and is used as it comes; it is not kept in this project.
"""
import multiprocessing
import os
import subprocess
import sys
import numpy as np
from PIL import Image

FPS = 60
W, H = 1920, 1080
BEAT = 60 / 118.0
FIRST = 0.4934          # when the music's first beat falls
SPARE = 18              # pictures filmed before and after what a scene needs
SPLASH = 7              # beats
LOOP = 12.2847          # where the music goes on from when it has ended, as in jukebox.gd

# scene, beats, words, where they go, tilt, how the scene comes in ("tear" for a new subject, "" for a straight cut)
CUT = [
    ("world", 8, "world", "tr", 2.0, "tear"),
    ("m_greek", 2, "tracks", "tl", 2.2, "tear"),
    ("m_lakes", 2, "tracks", "tl", 2.2, ""),
    ("m_jungle", 2, "tracks", "tl", 2.2, ""),
    ("m_aurora", 2, "tracks", "tl", 2.2, ""),
    ("m_airfield", 2, "tracks", "tl", 2.2, ""),
    ("m_beach", 2, "tracks", "tl", 2.2, ""),
    ("leap_canyon", 6, "jumps", "tr", -2.0, "tear"),
    ("leap_stadium", 6, "jumps", "tr", -2.0, ""),
    ("mud", 3, "mud", "tr", -3.0, "tear"),
    ("sand", 2, "sand", "tr", 2.5, ""),
    ("snow", 3, "snow", "tr", -2.5, ""),
    ("smash", 4, "smash", "tr", 2.0, "tear"),
    ("leaves", 4, "mess", "br", -2.0, ""),
    ("play_a", 4, "rivals", "bl", 2.0, "tear"),
    ("play_b", 4, "rivals", "bl", 2.0, ""),
    ("above_venice", 3, "above", "bl", 2.0, "tear"),
    ("above_stadium", 3, "above", "bl", 2.0, ""),
    ("above_pyramid", 3, "above", "bl", 2.0, ""),
    ("above_volcano", 3, "above", "bl", 2.0, ""),
    ("wave", 5, "weather", "tl", -2.0, "tear"),
    ("fog", 3, "weather", "tl", -2.0, ""),
    ("city", 5, "night", "br", 2.0, "tear"),
    ("fair", 3, "night", "br", 2.0, ""),
    ("volcano", 7, "lava", "tl", -2.4, "tear"),
    ("t_venice", 4, "venice", "bl", -2.0, "tear"),
    ("t_west", 4, "west", "tr", 2.2, ""),
    ("t_safari", 4, "safari", "tl", -2.2, ""),
    ("t_polar", 4, "polar", "tl", 2.4, ""),
    ("t_pyramid", 4, "pyramid", "tl", -2.0, ""),
    ("t_turbine", 3, "turbine", "tl", 2.2, "tear"),
    ("t_chimney", 4, "turbine", "tl", 2.2, ""),
    ("row_a", 3, "cars", "tl", 2.0, "tear"),
    ("row_b", 3, "cars", "tl", 2.0, ""),
    ("cup", 6, "cups", "bl", -2.0, "tear"),
    ("desk", 7, "desk", "bl", 2.0, "tear"),
]
TEAR = 26               # pictures a tear takes, half before the beat and half after
END = 7.2               # seconds of the end card


def at_beat(n):
    return int(round((FIRST + n * BEAT) * FPS))


def pop(t):
    """How far a piece of paper that flips up has got: a little too far, then back."""
    if t <= 0:
        return 0.0
    if t >= 1:
        return 1.0
    return 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2


def needed(scene):
    """The first and last picture of a scene that get used, so that no more need be filmed."""
    beat = SPLASH
    for i, (name, n, _w, _p, _t, how) in enumerate(CUT):
        if name == scene:
            after = CUT[i + 1][5] if i + 1 < len(CUT) else "tear"
            return SPARE - (TEAR // 2 if how else 0), SPARE + at_beat(beat + n) - at_beat(beat) + (TEAR // 2 if after else 0) + 1
        beat += n


class Words:
    def __init__(self, path, tilt):
        self.flat = Image.open(path).convert("RGBA")
        self.tilt = tilt
        self.cache = {}

    def picture(self, tall):
        """The card, standing up as far as `tall` (0 to about 1.1), turned a little."""
        key = round(tall, 3)
        if key not in self.cache:
            w, h = self.flat.size
            im = self.flat.resize((w, max(2, int(h * tall))), Image.LANCZOS)
            im = im.convert("RGBa").rotate(self.tilt, Image.BICUBIC, expand=True)
            self.cache[key] = im
        return self.cache[key]


def paste(frame, im, x, y):
    """`im` has its colours already multiplied by how solid it is."""
    a = np.asarray(im)
    x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x + a.shape[1], W), min(y + a.shape[0], H)
    if x1 <= x0 or y1 <= y0:
        return
    a = a[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.uint16)
    under = frame[y0:y1, x0:x1].astype(np.uint16)
    frame[y0:y1, x0:x1] = np.minimum(a[..., :3] + under * (255 - a[..., 3:4]) // 255, 255).astype(np.uint8)


def place(where, im, full_h):
    """Corner: top or bottom, left or right. A card stands on its lower edge."""
    w, h = im.size
    m = 46
    x = m if where[1] == "l" else W - m - w
    foot = m + full_h if where[0] == "t" else H - m
    return x, foot - h


class Tear:
    """A sheet of torn paper pulled across the picture; behind it is the next scene."""
    def __init__(self, seed):
        r = np.random.default_rng(seed)
        self.lines = []
        for k in range(2):
            rough = np.zeros(H)
            for step, amp in ((160, 34), (42, 12), (9, 4), (2, 1.4)):
                pts = r.normal(0, amp, H // step + 3)
                rough += np.interp(np.arange(H) / step, np.arange(len(pts)), pts)
            self.lines.append(rough)
        self.slant = np.linspace(150, -150, H) * (1 if seed % 2 else -1)
        grain = r.normal(0, 1, (H // 6 + 1, W // 6 + 1)).astype(np.float32)
        g = np.asarray(Image.fromarray(grain).resize((W, H), Image.BICUBIC)) * 3.0 + r.normal(0, 1.6, (H, W))
        self.paper = np.clip(np.array([243, 234, 214], np.float32) + g[..., None], 0, 255)
        self.x = np.arange(W)[None, :]

    def mix(self, old, new, k):
        """k from 0 to 1: the sheet comes in from the right and goes out to the left."""
        wide = 560
        head = W + 260 - (W + 520 + wide) * k                       # its leading edge
        lead = (head + self.slant + self.lines[0])[:, None]
        tail = (head + wide + self.slant + self.lines[1])[:, None]
        x = self.x
        out = np.where((x > (lead + tail) / 2)[..., None], new, old).astype(np.float32)
        out *= (1 - 0.45 * np.clip(1 - (lead - x) / 46, 0, 1) * (x <= lead))[..., None]      # its shadow on what it covers
        out *= (1 - 0.45 * np.clip(1 - (x - tail) / 46, 0, 1) * (x >= tail))[..., None]
        on = np.clip(x - lead + 0.5, 0, 1) * np.clip(tail - x + 0.5, 0, 1)
        rim = np.clip(1 - np.minimum(x - lead, tail - x) / 16, 0, 1) * 12      # the white torn fibre along the edges
        return np.clip(out * (1 - on[..., None]) + (self.paper + rim[..., None]) * on[..., None], 0, 255).astype(np.uint8)


def main():
    cuts, words_dir, splash, end, badge, music, out = sys.argv[1:8]
    every = int(sys.argv[8]) if len(sys.argv) > 8 else 1

    ends = {}

    def shown(folder, k):
        if folder not in ends:
            have = sorted(int(f[:5]) for f in os.listdir(folder))
            ends[folder] = (have[0], have[-1], set(have))
        lo, hi, have = ends[folder]
        k = min(max(k, lo), hi)
        while k not in have:
            k -= 1
        with Image.open("%s/%05d.jpg" % (folder, k)) as im:
            return np.array(im.convert("RGB"))

    # When everything begins, in pictures.
    parts = [{"dir": splash, "from": 0, "skip": 0, "in": "", "words": None}]
    beat = SPLASH
    for name, n, words, where, tilt, how in CUT:
        parts.append({"dir": os.path.join(cuts, name), "from": at_beat(beat), "skip": SPARE, "in": how, "words": words, "where": where, "tilt": tilt})
        beat += n
    parts.append({"dir": end, "from": at_beat(beat), "skip": SPARE, "in": "tear", "words": None})
    total = at_beat(beat) + int(END * FPS)
    for i, p in enumerate(parts):
        p["to"] = parts[i + 1]["from"] if i + 1 < len(parts) else total

    # Words stay while the same ones are asked for scene after scene.
    cards = []
    for p in parts:
        if p["words"]:
            if cards and cards[-1]["words"] == p["words"]:
                cards[-1]["to"] = p["to"]
            else:
                cards.append({"words": p["words"], "from": p["from"], "to": p["to"], "where": p["where"], "im": Words("%s/%s.png" % (words_dir, p["words"]), p["tilt"])})
    tears = {i: Tear(i) for i, p in enumerate(parts) if p["in"] == "tear"}
    stamp = Image.open(badge).convert("RGBA").convert("RGBa")
    length = total / FPS
    print("length %.2f s, %d pictures, last beat %d" % (length, total, beat))

    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H), "-r", str(FPS / every), "-i", "-", "-i", music,
           "-t", "%.3f" % length, "-map", "0:v", "-map", "[a]", "-filter_complex",
           "[1:a]asplit[a0][a1];[a1]atrim=start=%.4f,asetpts=PTS-STARTPTS[a2];[a0][a2]concat=n=2:v=0:a=1,afade=t=in:d=0.05,afade=t=out:st=%.2f:d=2.8[a]"
           % (LOOP, length - 2.9), "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
           "-c:v", "libx264", "-preset", "medium" if every == 1 else "veryfast", "-crf", "17", "-profile:v", "high", "-maxrate", "30M", "-bufsize", "60M",
           "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", out]

    def picture(f):
        i = max(k for k, p in enumerate(parts) if p["from"] <= f)
        p = parts[i]
        pic = shown(p["dir"], f - p["from"] + p["skip"])
        for j in (i, i + 1):                      # a tear about the start of this scene, or about the start of the next
            if j in tears and -TEAR / 2 <= f - parts[j]["from"] < TEAR / 2:
                a, b = parts[j - 1], parts[j]
                old = pic if i == j - 1 else shown(a["dir"], f - a["from"] + a["skip"])
                new = pic if i == j else shown(b["dir"], f - b["from"] + b["skip"])
                pic = tears[j].mix(old, new, (f - b["from"] + TEAR / 2) / TEAR)
        for c in cards:
            t = f - c["from"] - (9 if c["im"] and any(p2["from"] == c["from"] and p2["in"] for p2 in parts) else 2)
            left = c["to"] - f - (6 if any(p2["from"] == c["to"] and p2["in"] for p2 in parts) else 2)
            tall = min(pop(t / 17.0), max(min(left / 9.0, 1.0), 0.0)) if left < 9 else pop(t / 17.0)
            if t <= 0 or tall <= 0.03 or f >= c["to"]:
                continue
            im = c["im"].picture(tall)
            paste(pic, im, *place(c["where"], im, c["im"].picture(1.0).size[1]))
        if i == len(parts) - 1:                   # Google's badge
            t = (f - p["from"] - 40) / 20.0
            if t > 0:
                k = pop(t)
                im = stamp if k == 1.0 else stamp.resize((stamp.size[0], max(2, int(stamp.size[1] * k))), Image.LANCZOS)
                paste(pic, im, 64, H - 64 - im.size[1])
            dark = (total - f) / 24.0             # out with the last of the music
            if dark < 1:
                pic = (pic * max(dark, 0)).astype(np.uint8)
        return pic.tobytes()

    global _picture
    _picture = picture
    enc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    with multiprocessing.get_context("fork").Pool(os.cpu_count()) as pool:
        for pic in pool.imap(_one, range(0, total, every), 2):
            enc.stdin.write(pic)
    enc.stdin.close()
    sys.exit(enc.wait())


_picture = None


def _one(f):
    return _picture(f)


if __name__ == "__main__":
    main()
