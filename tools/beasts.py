"""Makes the animals for the game out of generated models: every facet one flat piece of coloured card, no picture to load.
Works out which way each faces, sets it on its feet at its true size, and marks legs, neck and tail for the shader to move.
Run: python3 tools/beasts.py FOLDER_OF_GLBS   then: godot --headless --path . --script tools/beasts.gd"""
import io, json, struct, sys, os
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra
import fast_simplification      # pip install fast-simplification

# name: [length or height it is scaled to (metres), "l" or "h", hip height, neck foot (height, forward), throat (how far forward the head begins), quarter turns]
FACETS = {"rabbit": 560, "swan": 760, "dolphin": 640, "flamingo": 700, "stag": 1500, "goat": 1400, "sheep": 1200,
          "zebra": 900, "giraffe": 1900, "elephant": 1300, "lion": 1500, "camel": 1500, "crocodile": 900, "whale": 1000, "penguin": 520, "seal": 560}
# heights and places are shares of the animal's own height and length, measured from its feet and its middle
KIND = {
    "cow": [2.5, "l", 0.42, (0.62, 0.22)], "horse": [2.6, "l", 0.45, (0.55, 0.22)], "sheep": [1.5, "l", 0.30, (0.55, 0.24)], "goat": [1.45, "l", 0.36, (0.52, 0.20)],
    "rabbit": [0.62, "h", 0.0, (0.42, 0.10)], "fox": [1.5, "l", 0.42, (0.50, 0.20)], "bear": [2.3, "l", 0.36, (0.62, 0.22)], "stag": [2.0, "l", 0.36, (0.42, 0.20)],
    "gorilla": [1.75, "h", 0.36, (0.62, 0.10)], "chimp": [1.15, "h", 0.0, (0.62, 0.0)], "flamingo": [1.5, "h", 0.45, (0.55, 0.05)], "pig": [1.6, "l", 0.36, (0.60, 0.20)],
    "swan": [1.5, "l", 0.0, (0.40, 0.16)], "dolphin": [2.9, "l", 0.0, (0.50, -0.12)],
    "elephant": [4.8, "l", 0.40, (0.60, 0.20)], "giraffe": [4.7, "h", 0.40, (0.52, 0.18)], "zebra": [2.4, "l", 0.45, (0.55, 0.22)], "hippo": [3.1, "l", 0.30, (0.45, 0.20)],
    "lion": [2.2, "l", 0.40, (0.52, 0.16)], "camel": [2.8, "l", 0.45, (0.42, 0.20)], "crocodile": [3.8, "l", 0.0, (0.30, 0.20)], "penguin": [1.15, "h", 0.0, (0.78, 0.0)],
    "whale": [9.0, "l", 0.0, (0.50, -0.12)], "seal": [1.7, "l", 0.0, (0.50, 0.12)]}


def glb(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    blob = d[28 + n:]

    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        size = np.dtype(t).itemsize * c
        step = v.get("byteStride", size)
        raw = np.frombuffer(blob, "u1", count=step * (a["count"] - 1) + size, offset=o)
        rows = np.lib.stride_tricks.as_strided(raw, (a["count"], size), (step, 1))
        return np.frombuffer(rows.copy().tobytes(), t).reshape(-1, c)
    P, U, F = [], [], []
    base = 0
    for m in j["meshes"]:
        for p in m["primitives"]:
            v = acc(p["attributes"]["POSITION"]); P.append(v); U.append(acc(p["attributes"]["TEXCOORD_0"])); F.append(acc(p["indices"]).reshape(-1, 3) + base); base += len(v)
    img = j["images"][0]; v = j["bufferViews"][img["bufferView"]]
    pic = Image.open(io.BytesIO(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")
    return np.concatenate(P).astype(float), np.concatenate(U).astype(float), np.concatenate(F), np.asarray(pic.resize((1024, 1024)), float)


def legs(v, g, h):
    """Which leg each corner belongs to (1 hind left, 2 hind right, 3 fore left, 4 fore right), found by walking up from each foot,
    and how far forward each one hangs. An animal caught in mid-stride has its feet anywhere but under its own side."""
    e = np.concatenate([g[:, [0, 1]], g[:, [1, 2]], g[:, [2, 0]]])
    far = np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1) + 1e-6
    feet = []
    for cut in np.arange(0.95, 0.15, -0.04):
        low = v[:, 1] < h * cut
        k = low[e].all(1)
        n, tag = connected_components(coo_matrix((far[k], (e[k, 0], e[k, 1])), shape=(len(v), len(v))), directed=False)
        now = [np.where((tag == q) & low)[0] for q in np.unique(tag[low])]
        now = [q for q in now if len(q) > 5 and v[q, 1].min() < h * 0.22 and v[q, 1].max() > h * cut * 0.6]
        if len(now) > len(feet):
            feet = now
        if len(feet) >= 4:
            break
    feet = sorted(feet, key=len)[-4:]
    tops = [v[q[v[q, 1] > np.quantile(v[q, 1], 0.7)]].mean(0) for q in feet]
    order = np.argsort([t[2] for t in tops])
    pairs = [order[:2], order[2:]]
    if len(feet) == 2:
        pairs = [order, []]
    whose = np.zeros(len(feet), int)
    hips = [0.0] * 4
    for f, pair in enumerate(pairs):
        for side, q in enumerate(sorted(pair, key=lambda q: tops[q][0])):
            whose[q] = 1 + side + 2 * f
            hips[side + 2 * f] = float(tops[q][2])
    under = v[:, 1] < h
    k = under[e].all(1)
    net = coo_matrix((far[k], (e[k, 0], e[k, 1])), shape=(len(v), len(v))).tocsr()
    away = np.array([dijkstra(net, directed=False, indices=q, min_only=True) for q in feet])
    near = np.linalg.norm(v[None] - np.array(tops)[:, None], axis=2)
    away = np.where(np.isfinite(away), away, 50 + near)
    return np.where(under, whose[np.argmin(away, 0)], 0), hips, len(feet)


def stripes(tri, whose, tall, long):
    """Cuts every facet along the edges of a zebra's stripes, so that each stripe is a piece of card of its own.
    Upright round the barrel, slanting on the rump, across the neck, level round the legs. Returns the facets, which leg each
    corner belongs to and which facets are black."""
    def phase(p):      # counts the stripes: a whole number to each black and white pair
        y, z = p[:, 1] / tall, p[:, 2] / long
        legs = np.clip((0.52 - y) / 0.12, 0, 1)
        rump = np.clip((-0.14 - z) / 0.16, 0, 1) * (1 - legs)
        neck = np.clip((z - 0.16) / 0.12, 0, 1) * np.clip((y - 0.50) / 0.1, 0, 1)
        a = (z * 9.0 + 0.5) * (1 - neck) + ((z * 0.60 + y * 0.80) * 11.0 - 3.6) * neck
        a = a * (1 - rump) + (z * 6.0 - y * 6.0 + 4.0) * rump
        return a * (1 - legs) + (y * 13.0 - 4.0) * legs
    out, leg, dark = [], [], []
    lap = phase(tri.reshape(-1, 3)).reshape(-1, 3)
    for t, f, w in zip(tri, lap, whose):
        cuts = [q for k in range(int(np.floor(f.min())) - 1, int(np.ceil(f.max())) + 1) for q in (k, k + 0.5)]
        for lo in cuts:
            piece = [(t[k], f[k], w[k]) for k in range(3)]
            for edge, way in ((lo, 1), (lo + 0.5, -1)):      # keep what lies between two cuts
                kept = []
                for k in range(len(piece)):
                    a, b = piece[k], piece[(k + 1) % len(piece)]
                    ina, inb = (a[1] - edge) * way >= 0, (b[1] - edge) * way >= 0
                    if ina:
                        kept.append(a)
                    if ina != inb:
                        u = (edge - a[1]) / (b[1] - a[1])
                        kept.append((a[0] + (b[0] - a[0]) * u, edge, a[2]))
                piece = kept
                if len(piece) < 3:
                    break
            for k in range(1, len(piece) - 1):
                out.append(np.array([piece[0][0], piece[k][0], piece[k + 1][0]])); leg.append(np.array([piece[0][2], piece[k][2], piece[k + 1][2]])); dark.append(lo % 1.0 == 0)
    return np.array(out), np.array(leg), np.array(dark)


def make(name, path):
    size, by, hip, neck = KIND[name][:4]
    p, uv, f, pic = glb(path)
    lo, hi = p.min(0), p.max(0)
    # Generated standing up along y; the long way of a four-legged animal is its nose-to-tail line.
    p = p - (lo + hi) / 2 * [1, 0, 1] - [0, lo[1], 0]
    if name not in ("rabbit", "chimp", "gorilla", "flamingo", "penguin") and hi[0] - lo[0] > hi[2] - lo[2]:
        p = p[:, [2, 1, 0]] * [1, 1, 1]; f = f[:, ::-1]
    if name == "fox":      # made facing the other way
        p = p * [-1, 1, -1]
    k = size / ((p[:, 2].max() - p[:, 2].min()) if by == "l" else p[:, 1].max())
    p = p * k
    tall, long = p[:, 1].max(), p[:, 2].max() - p[:, 2].min()
    # Fewer, larger facets; then one colour to a facet, from the picture on the surface it came from.
    many = np.random.default_rng(1)
    area = np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1)
    pick = many.choice(len(f), 60000, p=area / area.sum())
    w = many.dirichlet((1, 1, 1), 60000)
    spots = np.einsum("nk,nkc->nc", w, p[f[pick]])
    at = np.einsum("nk,nkc->nc", w, uv[f[pick]]) % 1.0
    ink = pic[np.clip((at[:, 1] * 1024).astype(int), 0, 1023), np.clip((at[:, 0] * 1024).astype(int), 0, 1023)]
    tree = cKDTree(spots)
    whole, back = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    g = back.reshape(-1)[f]
    g = g[(g[:, 0] != g[:, 1]) & (g[:, 1] != g[:, 2]) & (g[:, 0] != g[:, 2])]
    want = FACETS.get(name, 1150)
    if len(g) > want:
        whole, g = fast_simplification.simplify(whole.astype("f4"), g.astype("i4"), target_reduction=1 - want / len(g), agg=3)
        whole = whole.astype(float)
    tri = whole[g]
    w = np.array([[1, 1, 1], [3, 1, 1], [1, 3, 1], [1, 1, 3], [2, 2, 1], [1, 2, 2], [2, 1, 2]], float); w /= w.sum(1, keepdims=True)
    c = np.median(ink[tree.query(np.einsum("sk,fkc->fsc", w, tri), k=3)[1]].reshape(len(tri), -1, 3), axis=1)
    rng = np.random.default_rng(4)
    mid = c[rng.choice(len(c), 14, replace=False)]
    for _ in range(20):
        near = np.argmin(((c[:, None] - mid[None]) ** 2).sum(-1), 1)
        mid = np.array([c[near == q].mean(0) if (near == q).any() else mid[q] for q in range(14)])
    c = c * 0.35 + mid[near] * 0.65
    c = 26 + c * 0.90      # card is never quite black
    if hip:
        whose, hips, found = legs(whole, g, hip * tall)
        print(name, "legs found:", found)
        corner = whose[g]
    if name == "zebra":
        hooves = tri[:, :, 1].max(1) < 0.075 * tall
        nose = tri[:, :, 2].mean(1) > 0.455 * long
        ears = (tri[:, :, 1].mean(1) > 0.90 * tall)
        tuft = (tri[:, :, 2].mean(1) < -0.44 * long)
        plain = hooves | nose | ears | tuft
        cut, whom, black = stripes(tri[~plain], corner[~plain], tall, long)
        tri = np.concatenate([tri[plain], cut]); corner = np.concatenate([corner[plain], whom])
        c = np.concatenate([np.where((hooves | nose | tuft)[plain][:, None], [44.0, 42, 46], c[plain]), np.where(black[:, None], [40.0, 38, 42], [238.0, 232, 222])])
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(n, axis=1); keep = area > 1e-7
    n = n[keep] / area[keep][:, None]; tri = tri[keep]; c = c[keep]
    v = tri.reshape(-1, 3)
    # What moves. x: which leg (0 none, 1 to 4), y: how far down it. z: how much head and neck, w: how much tail.
    leg = np.zeros(len(v)); down = np.zeros(len(v)); head = np.zeros(len(v)); tail = np.zeros(len(v))
    if hip:
        h = hip * tall
        down = np.clip((h - v[:, 1]) / (h * 0.55), 0, 1)
        leg = np.where(down > 0, corner[keep].ravel(), 0)
    ny, nz = neck[0] * tall, neck[1] * long
    ahead = (v[:, 2] - nz) / (0.12 * long) + (v[:, 1] - ny) / (0.18 * tall)
    head = np.clip(ahead * 0.5, 0, 1) * (v[:, 1] > ny - 0.22 * tall)
    if hip:
        head = np.where(v[:, 1] < hip * tall * 1.02, 0, head)
    if name in ("dolphin", "whale"):      # its tail beats up and down, so it is the tail that turns about the "neck"
        head = np.clip((nz - v[:, 2]) / (0.30 * long), 0, 1)
    if name in ("cow", "horse", "fox", "pig", "goat", "stag", "zebra", "giraffe", "lion", "camel", "elephant"):
        edge = {"fox": 0.16, "horse": 0.36}.get(name, 0.42) * long
        behind = np.clip((-v[:, 2] - edge) / (0.10 * long), 0, 1)
        tail = behind * (np.abs(v[:, 0]) < 0.09 * long)
        down = np.where(tail > 0.3, 0, down)
    return dict(pos=np.round(v, 4).ravel().tolist(), nrm=np.round(np.repeat(n, 3, 0), 3).ravel().tolist(), col=np.round(np.repeat(c / 255, 3, 0), 3).ravel().tolist(),
                leg=np.round(leg, 1).tolist(), down=np.round(down, 3).tolist(), head=np.round(head, 3).tolist(), tail=np.round(tail, 3).tolist(),
                hip=round(hip * tall, 3), ny=round(ny, 3), nz=round(nz, 3), hips=[round(q, 3) for q in (hips if hip else [0, 0, 0, 0])], tall=round(tall, 3), long=round(long, 3))


if __name__ == "__main__":
    out = {}
    for name in KIND:
        path = os.path.join(sys.argv[1], name + "_refine.glb")
        if os.path.exists(path):
            out[name] = make(name, path)
            q = out[name]
            print(name, len(q["leg"]) // 3, "facets", q["tall"], "tall", q["long"], "long")
    json.dump(out, open("/tmp/beasts.json", "w"))
