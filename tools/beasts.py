"""Makes the animals for the game out of generated models: every facet one flat piece of coloured card, no picture to load.
Works out which way each faces, sets it on its feet at its true size, and marks legs, neck and tail for the shader to move.
Run: python3 tools/beasts.py FOLDER_OF_GLBS   then: godot --headless --path . --script tools/beasts.gd"""
import io, json, struct, sys, os
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
import fast_simplification      # pip install fast-simplification

# name: [length or height it is scaled to (metres), "l" or "h", hip height, neck foot (height, forward), throat (how far forward the head begins), quarter turns]
FACETS = {"rabbit": 560, "swan": 760, "dolphin": 640, "flamingo": 700, "stag": 1500, "goat": 1400, "sheep": 1200}
# heights and places are shares of the animal's own height and length, measured from its feet and its middle
KIND = {
    "cow": [2.5, "l", 0.42, (0.62, 0.22)], "horse": [2.6, "l", 0.45, (0.55, 0.22)], "sheep": [1.5, "l", 0.30, (0.55, 0.24)], "goat": [1.45, "l", 0.36, (0.52, 0.20)],
    "rabbit": [0.62, "h", 0.0, (0.42, 0.10)], "fox": [1.5, "l", 0.42, (0.50, 0.20)], "bear": [2.3, "l", 0.36, (0.62, 0.22)], "stag": [2.0, "l", 0.36, (0.42, 0.20)],
    "gorilla": [1.75, "h", 0.36, (0.62, 0.10)], "chimp": [1.15, "h", 0.0, (0.62, 0.0)], "flamingo": [1.5, "h", 0.45, (0.55, 0.05)], "pig": [1.6, "l", 0.36, (0.60, 0.20)],
    "swan": [1.5, "l", 0.0, (0.40, 0.16)], "dolphin": [2.9, "l", 0.0, (0.50, -0.12)]}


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


def make(name, path):
    size, by, hip, neck = KIND[name][:4]
    p, uv, f, pic = glb(path)
    lo, hi = p.min(0), p.max(0)
    # Generated standing up along y; the long way of a four-legged animal is its nose-to-tail line.
    p = p - (lo + hi) / 2 * [1, 0, 1] - [0, lo[1], 0]
    if name not in ("rabbit", "chimp", "gorilla", "flamingo") and hi[0] - lo[0] > hi[2] - lo[2]:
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
    n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); area = np.linalg.norm(n, axis=1); keep = area > 1e-7
    n = n[keep] / area[keep][:, None]; tri = tri[keep]; c = c[keep]
    v = tri.reshape(-1, 3)
    # What moves. x: which leg (0 none, 1 to 4), y: how far down it. z: how much head and neck, w: how much tail.
    leg = np.zeros(len(v)); down = np.zeros(len(v)); head = np.zeros(len(v)); tail = np.zeros(len(v))
    if hip:
        h = hip * tall
        down = np.clip((h - v[:, 1]) / (h * 0.55), 0, 1)
        front = v[:, 2] > 0
        leg = np.where(down > 0, 1 + (v[:, 0] > 0) + 2 * front, 0)
    ny, nz = neck[0] * tall, neck[1] * long
    ahead = (v[:, 2] - nz) / (0.12 * long) + (v[:, 1] - ny) / (0.18 * tall)
    head = np.clip(ahead * 0.5, 0, 1) * (v[:, 1] > ny - 0.22 * tall)
    if hip:
        head = np.where(v[:, 1] < hip * tall * 1.02, 0, head)
    if name == "dolphin":      # its tail beats up and down, so it is the tail that turns about the "neck"
        head = np.clip((nz - v[:, 2]) / (0.30 * long), 0, 1)
    if name in ("cow", "horse", "fox", "pig", "goat", "stag"):
        edge = {"fox": 0.16, "horse": 0.36}.get(name, 0.42) * long
        behind = np.clip((-v[:, 2] - edge) / (0.10 * long), 0, 1)
        tail = behind * (np.abs(v[:, 0]) < 0.09 * long)
        down = np.where(tail > 0.3, 0, down)
    return dict(pos=np.round(v, 4).ravel().tolist(), nrm=np.round(np.repeat(n, 3, 0), 3).ravel().tolist(), col=np.round(np.repeat(c / 255, 3, 0), 3).ravel().tolist(),
                leg=np.round(leg, 1).tolist(), down=np.round(down, 3).tolist(), head=np.round(head, 3).tolist(), tail=np.round(tail, 3).tolist(),
                hip=round(hip * tall, 3), ny=round(ny, 3), nz=round(nz, 3), tall=round(tall, 3), long=round(long, 3))


if __name__ == "__main__":
    out = {}
    for name in KIND:
        path = os.path.join(sys.argv[1], name + "_refine.glb")
        if os.path.exists(path):
            out[name] = make(name, path)
            q = out[name]
            print(name, len(q["leg"]) // 3, "facets", q["tall"], "tall", q["long"], "long")
    json.dump(out, open("/tmp/beasts.json", "w"))
