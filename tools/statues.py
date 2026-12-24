"""Makes statues and other things that stand still out of generated models, as tools/beasts.py does with animals: every facet one flat
piece of coloured card, and a word on what it is pressed into (PaperKit's skins), so that no picture has to be loaded.
Run: python3 tools/statues.py FOLDER_OF_GLBS [NAMES]   then: godot --headless --path . --script tools/statues.gd"""
import json, os, sys, colorsys
import numpy as np
from scipy.spatial import cKDTree
import fast_simplification      # pip install fast-simplification
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from beasts import glb

CARD, GRANITE, BONE = 1.0, 0.75, 0.15


def of(hexes):
    return np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in hexes], float)


# name: (file, height or length in metres, "h" or "l", facets, turn about the upright, [(colour in the picture, colour of the card, skin)])
WHAT = {
    "jackal": ("jackal", 6.2, "l", 2600, 0, [("#1c1b1e", "#37353f", CARD), ("#3a3a3e", "#45434d", CARD), ("#d9b25a", "#e2ae3c", CARD), ("#b08a3a", "#cf972e", CARD), ("#4c9bd6", "#2f78b8", CARD), ("#8d8d86", "#d8c79a", CARD)]),
    "king": ("king", 12.4, "h", 4200, 0, [("#d8d4ce", "#d6bd94", GRANITE), ("#b4aea6", "#c3a87f", GRANITE), ("#8a857e", "#a68c68", GRANITE), ("#4a6f8f", "#5c86a0", GRANITE), ("#c0392f", "#bd6650", GRANITE), ("#d9a441", "#d9ae5c", GRANITE)]),
    "plane": ("plane", 12.4, "l", 2600, 90, [("#d81f2a", "#c8372b", CARD), ("#a5141d", "#ab2c24", CARD), ("#eceaea", "#ece7da", CARD), ("#4d6f82", "#8fbfd6", CARD), ("#5b5f6a", "#4a4f5a", CARD), ("#d8b67c", "#c99d62", CARD)]),
    "bones": ("bones", 3.4, "l", 2300, 0, [("#e6dcc2", "#ebe2ca", BONE), ("#c7b48e", "#d6c6a2", BONE), ("#8f7450", "#a68d68", BONE), ("#4a3a2e", "#5a4738", CARD), ("#2c2320", "#3c302a", CARD), ("#8a6a4a", "#80644a", CARD)]),
    "bones_far": ("bones", 3.4, "l", 760, 0, None),
}
WHAT["bones_far"] = WHAT["bones"][:3] + (760, 0) + WHAT["bones"][5:]


def make(path, size, by, want, turn, inks):
    p, uv, f, pic = glb(path)
    lo, hi = p.min(0), p.max(0)
    p = p - (lo + hi) / 2 * [1, 0, 1] - [0, lo[1], 0]
    c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
    p = np.stack([p[:, 0] * c + p[:, 2] * s, p[:, 1], p[:, 2] * c - p[:, 0] * s], -1)
    p = p * size / ((p[:, 2].max() - p[:, 2].min()) if by == "l" else p[:, 1].max())
    many = np.random.default_rng(1)
    area = np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1)
    pick = many.choice(len(f), 160000, p=area / area.sum())
    w = many.dirichlet((1, 1, 1), len(pick))
    spots = np.einsum("nk,nkc->nc", w, p[f[pick]])
    at = np.einsum("nk,nkc->nc", w, uv[f[pick]]) % 1.0
    ink = pic[np.clip((at[:, 1] * 1024).astype(int), 0, 1023), np.clip((at[:, 0] * 1024).astype(int), 0, 1023)]
    tree = cKDTree(spots)
    whole, back = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    g = back.reshape(-1)[f]
    g = g[(g[:, 0] != g[:, 1]) & (g[:, 1] != g[:, 2]) & (g[:, 0] != g[:, 2])]
    whole, g = whole.astype("f4"), g.astype("i4")
    for push in (3, 3, 4, 5, 6, 7, 8):      # gently, and again, so that the edges stay where they are
        if len(g) > want * 1.02:
            whole, g = fast_simplification.simplify(whole, g, target_reduction=1 - want / len(g), agg=push)
    tri = whole.astype(float)[g]
    w = np.array([[1, 1, 1], [3, 1, 1], [1, 3, 1], [1, 1, 3], [2, 2, 1], [1, 2, 2], [2, 1, 2]], float); w /= w.sum(1, keepdims=True)
    seen = np.median(ink[tree.query(np.einsum("sk,fkc->fsc", w, tri), k=3)[1]].reshape(len(tri), -1, 3), axis=1)
    # The nearest of the few cards it is cut from, told by hue more than by light, and a little of its own shade.
    def key(q):
        q = q / 255.0; grey = q.mean(-1, keepdims=True)
        return np.concatenate([(q - grey) * 2.2, grey], -1)
    was, now = of([q[0] for q in inks]), of([q[1] for q in inks])
    near = np.argmin(((key(seen)[:, None] - key(was)[None]) ** 2).sum(-1), 1)
    shade = np.clip(1 + (seen.mean(1) - was[near].mean(1)) / 255 * 0.7, 0.8, 1.15)
    col = np.clip(now[near] * shade[:, None], 0, 255)
    skin = np.array([q[2] for q in inks])[near]
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(n, axis=1); keep = area > 1e-7
    n = n[keep] / area[keep][:, None]
    box = tri[keep].reshape(-1, 3)
    print(os.path.basename(path), len(n), "facets", np.round(box.max(0) - box.min(0), 2))
    return dict(pos=np.round(box, 4).ravel().tolist(), nrm=np.round(n, 3).ravel().tolist(), col=np.round(col[keep] / 255, 3).ravel().tolist(), skin=skin[keep].tolist())


if __name__ == "__main__":
    out = {}
    for name, (src, *how) in WHAT.items():
        path = os.path.join(sys.argv[1], src + ".glb")
        if os.path.exists(path) and (len(sys.argv) < 3 or name in sys.argv[2:]):
            out[name] = make(path, *how)
    json.dump(out, open("/tmp/statues.json", "w"))
