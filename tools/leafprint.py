"""Draws assets/textures/leafprint.png: a sheet of overlapping cut-paper leaves that repeats without a seam.
Red and green are the slope of the paper, blue how much light reaches it, alpha a number for each leaf."""
import math, random
import numpy as np
from PIL import Image
N = 512
random.seed(5)
height = np.zeros((N, N)); shade = np.ones((N, N)) * 0.35; which = np.zeros((N, N)); sx = np.zeros((N, N)); sy = np.zeros((N, N))
yy, xx = np.mgrid[0:N, 0:N]
count = 440
for k in range(count):
    cx, cy = random.random() * N, random.random() * N
    long = random.uniform(44, 74); wide = long * random.uniform(0.40, 0.52)
    a = random.random() * math.tau
    ca, sa = math.cos(a), math.sin(a)
    dx = (xx - cx + N / 2) % N - N / 2; dy = (yy - cy + N / 2) % N - N / 2
    u = (dx * ca + dy * sa) / long * 2           # -1 at the stalk, 1 at the tip
    v = (-dx * sa + dy * ca) / wide * 2
    edge = np.clip(1 - u * u, 0, 1) ** 0.75 * (1 - 0.32 * u)          # pointed at both ends, broad near the stalk
    inside = np.abs(v) < edge
    # its shadow on whatever lies below, down and to the right
    ddx = (xx - cx - 5 + N / 2) % N - N / 2; ddy = (yy - cy - 6 + N / 2) % N - N / 2
    us = (ddx * ca + ddy * sa) / long * 2; vs = (-ddx * sa + ddy * ca) / wide * 2
    es = np.clip(1 - us * us, 0, 1) ** 0.75 * (1 - 0.32 * us)
    soft = np.clip((es - np.abs(vs)) / 0.35 + 0.3, 0, 1) * (np.abs(us) < 1)
    shade *= 1 - 0.5 * soft
    fold = np.sign(v)
    # folded along the rib like a roof
    gx = -sa * fold * 0.55; gy = ca * fold * 0.55
    vein = np.abs(((u * 4.2 - np.abs(v) * 0.9) % 1.0) - 0.5)
    lit = 0.80 + 0.10 * np.clip(-gx * 0.7 - gy * 0.7, -1, 1) - 0.05 * (vein < 0.09)
    lit = np.where(np.abs(v) < 0.055, 0.98, lit)
    lit = np.where(edge - np.abs(v) < 0.09, 0.97, lit)      # the pale cut lip
    shade = np.where(inside, lit, shade); which = np.where(inside, random.random(), which)
    sx = np.where(inside, gx, sx); sy = np.where(inside, gy, sy)
out = np.stack([sx * 0.5 + 0.5, sy * 0.5 + 0.5, shade, 0.15 + 0.85 * which], -1)
Image.fromarray((np.clip(out, 0, 1) * 255).astype('uint8'), 'RGBA').save('assets/textures/leafprint.png')
