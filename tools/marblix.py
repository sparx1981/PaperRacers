"""Takes some of the models Marblix (the owner's marble maze game) draws in code, as its own ExportModelsTest writes them (OBJ, z up, a
colour on every corner), and turns them into flat facets of card like tools/statues.py: fewer of them, each one colour and one skin.
Run: python3 tools/marblix.py FOLDER_OF_THE_EXPORT [NAMES]   then: godot --headless --path . --script tools/statues.gd"""
import json, os, sys
import numpy as np
from scipy.spatial import cKDTree
import fast_simplification      # pip install fast-simplification

CARD, PLANKS, BRICK, STONE, BARK, ROCK, GRANITE, CANVAS, RELIEF, BONE = 1.0, 0.9, 0.8, 0.6, 0.5, 0.4, 0.75, 0.45, 0.25, 0.15
# name: (files, height or longest side in metres, "h" or "l", facets, turn about the upright, [(near this colour, skin, or None to leave those out)])
WHAT = {
    "guardian": (["10-jungle/dead-end-a"], 6.6, "h", 4200, 90, [("#8a8a7c", GRANITE), ("#4a8a3c", CARD), ("#e8c040", CARD)]),
    "stump": (["10-jungle/dead-end-b"], 5.0, "h", 3000, 0, [("#6b4a33", BARK), ("#4a8a3c", CARD), ("#d88a4a", CARD), ("#c8a878", PLANKS), ("#c03030", CARD)]),
    "duck": (["13-toy-world/dead-end-a"], 9.0, "l", 2200, 0, None),
    "toycar": (["13-toy-world/dead-end-b"], 11.0, "l", 3400, 0, None),
    "jack": (["13-toy-world/extra-0"], 14.0, "h", 2600, 0, None),
    "top": (["13-toy-world/extra-1"], 7.0, "h", 400, 0, None),
    "yarn": (["14-craft/junction-2"], 7.0, "h", 2600, 0, None),
    "coffin": (["08-egypt/extra-0"], 3.1, "h", 2200, 0, None),
    "canopic": (["08-egypt/dead-end-a"], 1.9, "h", 2200, 0, None),
    "chest": (["21-underwater/dead-end-a"], 3.2, "l", 3000, 0, [("#6b4428", PLANKS), ("#f0c830", CARD), ("#50545c", CARD), ("#ffffff", CARD)]),
    "shark": (["21-underwater/flyer-2-body"], 6.4, "l", 1500, 0, None),
    "turtle": (["21-underwater/flyer-1-body"], 2.4, "l", 1700, 0, None),
    "wreck": (["21-underwater/landmark"], 17.0, "l", 4200, 0, [("#5a3c24", PLANKS), ("#7a5030", PLANKS), ("#2a2a30", CARD), ("#d8cfb8", CANVAS), ("#dcc890", None), ("#3c8a4a", None)]),
    "raptor": (["15-prehistoric/extra-1"], 9.0, "l", 3600, 0, [("#e8dcc0", BONE), ("#6a6a66", GRANITE), ("#404040", CARD)]),
}


def load(path):
    v, c, f, n = [], [], [], []
    for line in open(path):
        q = line.split()
        if q and q[0] == "v":
            v.append([float(x) for x in q[1:4]]); c.append([float(x) for x in q[4:7]])
        elif q and q[0] == "vn":
            n.append([float(x) for x in q[1:4]])
        elif q and q[0] == "f":
            f.append([int(x.split("/")[0]) - 1 for x in q[1:4]])
    v, c, f, n = np.array(v), np.array(c), np.array(f), np.array(n)
    out = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    wrong = (out * n[f].sum(1)).sum(1) < 0      # wound the other way from what its light says
    f[wrong] = f[wrong][:, ::-1]
    print(os.path.basename(path), "turned round:", int(wrong.sum()))
    return np.stack([v[:, 1], v[:, 2], v[:, 0]], -1), c, f      # x ahead and z up become z ahead and y up


def parts(p, f):
    whole, back = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    g = back.reshape(-1)[f]
    own = np.arange(len(whole))
    def root(i):
        while own[i] != i:
            own[i] = own[own[i]]; i = own[i]
        return i
    for a, b, c in g:
        a, b, c = root(a), root(b), root(c); own[b] = a; own[c] = a
    who = np.array([root(i) for i in g[:, 0]])
    return whole, g, who


def make(paths, size, by, want, turn, skins):
    ps, cs, fs, n = [], [], [], 0
    for path in paths:
        p, c, f = load(path); ps.append(p); cs.append(c); fs.append(f + n); n += len(p)
    p, c, f = np.concatenate(ps), np.concatenate(cs), np.concatenate(fs)
    a = np.radians(turn); s, k = np.sin(a), np.cos(a)
    p = np.stack([p[:, 0] * k + p[:, 2] * s, p[:, 1], p[:, 2] * k - p[:, 0] * s], -1)
    lo, hi = p.min(0), p.max(0)
    p = (p - (lo + hi) / 2 * [1, 0, 1] - [0, lo[1], 0]) * size / ((hi - lo)[1] if by == "h" else max((hi - lo)[[0, 2]]))
    ink = np.clip(c[f].mean(1), 0, 1)
    whole, g, who = parts(p, f)
    tris, inks = [], []
    for w in np.unique(who):
        mine = who == w
        h = g[mine]; h = h[(h[:, 0] != h[:, 1]) & (h[:, 1] != h[:, 2]) & (h[:, 0] != h[:, 2])]
        if not len(h):
            continue
        used, idx = np.unique(h, return_inverse=True)
        v, t = whole[used].astype("f4"), idx.reshape(-1, 3).astype("i4")
        seen = cKDTree(p[f[mine]].mean(1)); col = ink[mine]
        aim = max(12, int(len(t) * want / len(f)))
        for push in (2, 3, 4, 5, 6):
            if len(t) > aim * 1.05 and len(t) > 40:
                v, t = fast_simplification.simplify(v, t, target_reduction=1 - aim / len(t), agg=push)
        tri = v.astype(float)[t]
        tris.append(tri); inks.append(np.median(col[seen.query(tri.mean(1), k=min(3, len(col)))[1]].reshape(len(tri), -1, 3), axis=1))
    tri, ink = np.concatenate(tris), np.concatenate(inks)
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(n, axis=1); keep = area > 1e-7
    tri, ink, n = tri[keep], ink[keep], n[keep] / area[keep][:, None]
    skin = np.full(len(tri), CARD)
    if skins:
        of = np.array([[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] for h, _ in skins])
        skin = np.array([-1.0 if q is None else q for _, q in skins])[np.argmin(((ink[:, None] - of[None]) ** 2).sum(-1), 1)]
        tri, ink, n, skin = (q[skin >= 0] for q in (tri, ink, n, skin))
    ink = ink.mean(1, keepdims=True) * 0.2 + ink * 0.8      # its paint is as bright as plastic; ours is dyed paper
    ink = np.clip(ink * [0.93, 0.89, 0.83] + [0.055, 0.05, 0.05], 0, 1)
    box = tri.reshape(-1, 3)
    print(os.path.basename(paths[0]), len(tri), "facets of", len(f), np.round(box.max(0) - box.min(0), 2))
    return dict(pos=np.round(box, 4).ravel().tolist(), nrm=np.round(n, 3).ravel().tolist(), col=np.round(ink, 3).ravel().tolist(), skin=skin.tolist())


if __name__ == "__main__":
    out = {}
    for name, (files, *how) in WHAT.items():
        if len(sys.argv) < 3 or name in sys.argv[2:]:
            out[name] = make([os.path.join(sys.argv[1], "props", q + ".obj") for q in files], *how)
    json.dump(out, open("/tmp/statues.json", "w"))
