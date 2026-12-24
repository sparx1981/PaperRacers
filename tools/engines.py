"""Makes the engine loops in audio/engines out of recordings of cars accelerating and lifting off.

    python3 -I tools/engines.py <folder with the recordings> [pack]

One recording of a car pulling from low revs to the red line holds every note the engine has. The note is followed
through the recording, the recording is stretched so that the note stands still, and a loop is cut from each stretch of
the climb. All loops of an engine are the same length, on the same note (NOTE firings a second) and in step with one
another, so the game can melt one into the next and turn them all up and down in pitch together.
"""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.signal import butter, hilbert, resample_poly, sosfiltfilt, stft

SR = 44100
OUT_SR = 32000
NOTE = 120.0
FIRINGS = 240                      # in a loop: 2 seconds
OVER = 64                          # samples of the beginning written again behind the end: the game looks that little bit ahead
RNG = np.random.default_rng(7)

# recording, from second, to second, note at the start, note at the end (as seen in a picture of the recording)
PACKS = {
    "boxer": {"pull": ("q_boxer_3", 0.05, 2.3, 74, 255), "lift": ("q_boxer_1", 2.05, 3.5, 250, 98), "fires": 4},
    "groupb": {"pull": ("q_grpb_1", 0.05, 1.9, 55, 250), "lift": ("q_grpb_1", 2.1, 4.8, 232, 98), "fires": 5},
    "twincam": {"pull": ("q_twin_2", 0.05, 2.4, 74, 250), "lift": ("q_twin_2", 2.55, 4.0, 240, 78), "fires": 4},
    "modern": {"pull": ("q_wrc_4", 0.7, 2.95, 95, 272), "lift": ("q_wrc_2", 3.3, 4.8, 275, 112), "fires": 4},
}
PULL = 5
LIFT = 3


def load(f):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(f), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def follow(x, f0, f1):
    """The note at every 5 ms: the path of strongest harmonics from about f0 to about f1."""
    n, hop = 4096, SR // 200
    f, t, Z = stft(x, SR, nperseg=n, noverlap=n - hop, nfft=n * 4)
    M = np.log(np.abs(Z) + 1e-6)
    M -= np.median(M, axis=0)
    grid = np.exp(np.arange(np.log(min(f0, f1) / 1.25), np.log(max(f0, f1) * 1.2), 0.004))
    S = np.zeros((len(grid), M.shape[1]))
    for h, w in ((1, 1.6), (2, 1.0), (3, 0.8), (4, 0.6), (5, 0.4), (6, 0.3), (0.5, 0.35), (1.5, 0.35)):
        k = grid * h / (f[1] - f[0])
        for j in range(M.shape[1]):
            S[:, j] += w * np.interp(k, np.arange(M.shape[0]), M[:, j])
    want = np.exp(np.linspace(np.log(f0), np.log(f1), S.shape[1]))
    S -= 5.0 * np.abs(np.log(grid[:, None] / want[None]))          # stay near the line from start to end
    reach = 5
    best, back = S[:, 0].copy(), []
    for j in range(1, S.shape[1]):
        c = np.full((2 * reach + 1, len(grid)), -1e9)
        for d in range(-reach, reach + 1):
            s = np.roll(best, d) - 0.12 * abs(d)
            if d > 0: s[:d] = -1e9
            if d < 0: s[d:] = -1e9
            c[d + reach] = s
        k = np.argmax(c, axis=0)
        back.append(k - reach)
        best = c[k, np.arange(len(grid))] + S[:, j]
    i = int(np.argmax(best)); path = [i]
    for b in reversed(back):
        i -= b[i]; path.append(i)
    p = np.log(grid[path[::-1]])
    p = np.convolve(np.pad(p, 6, mode="edge"), np.hanning(13) / np.hanning(13).sum(), "valid")
    return np.interp(np.arange(len(x)) / SR, t, np.exp(p))


def flatten(x, note):
    """Stretched so that the note is NOTE throughout. Also gives the note each moment had before."""
    turn = np.concatenate([[0], np.cumsum(note[:-1])]) / SR
    at = np.interp(np.arange(0, turn[-1] * SR / NOTE) * NOTE / SR, turn, np.arange(len(x)))
    fine = resample_poly(x, 2, 1)
    return map_coordinates(fine, [at * 2], order=3), np.interp(at, np.arange(len(x)), note)


def even(x, secs=0.09):
    k = int(SR * secs); w = np.hanning(k * 2 + 1); w /= w.sum()
    level = np.sqrt(np.convolve(np.pad(x * x, k, mode="edge"), w, "valid"))
    return x / np.maximum(level, level.max() * 0.02)


def lock(x):
    """The last bit of drift taken out: the firing itself, heard alone, is made to run like a clock."""
    band = sosfiltfilt(butter(3, [NOTE * 0.8, NOTE * 1.2], "band", fs=SR, output="sos"), x)
    turn = np.unwrap(np.angle(hilbert(band))) / (2 * np.pi)
    k = int(SR * 0.03); w = np.hanning(2 * k + 1); w /= w.sum()
    line = np.arange(len(x)) * NOTE / SR
    off = np.convolve(np.pad(turn - line, k, mode="edge"), w, "valid")
    turn = np.maximum.accumulate(line + off)
    first = np.ceil(turn[0])
    at = np.interp(np.arange(first, turn[-1], NOTE / SR), turn, np.arange(len(x)))
    return map_coordinates(resample_poly(x, 2, 1), [at * 2], order=3), at


def loop(src):
    """A seamless ring of FIRINGS firings, from pieces of src that each start on the same beat as the ring does there,
    picked so that each carries on from the one before. No two pieces are the same length, or the joins would drum."""
    period = SR / NOTE
    n = round(FIRINGS * period)
    fade = round(period * 3)
    most = min(20, int((len(src) - fade) / period) - 11)
    long = []
    while sum(long) < FIRINGS:
        long.append(int(RNG.integers(max(most // 2, 6), most + 1)))
    long[-1] -= sum(long) - FIRINGS
    if long[-1] < 5:
        spare = long.pop()
        long[-1] += spare
    begin = np.concatenate([[0], np.cumsum(long)])
    up = 0.5 - 0.5 * np.cos(np.pi * (np.arange(fade) + 0.5) / fade)
    hiss = np.abs(sosfiltfilt(butter(2, 1500, "high", fs=SR, output="sos"), src))
    beats = int(len(src) / period)
    rough = np.log(np.array([hiss[int(k * period):int((k + 1) * period)].mean() for k in range(beats)]) + 1e-9)
    rough = np.abs(rough - np.median(rough))
    like = lambda a, b: float(np.dot(a, b) / np.sqrt(np.dot(a, a) * np.dot(b, b) + 1e-12))
    cut = lambda k, m: src[round(k * period):round(k * period) + m]
    out = np.zeros(n + fade)
    used = np.zeros(beats)
    first = prev = 0
    for i, firings in enumerate(long):
        hop = round(begin[i + 1] * period) - round(begin[i] * period)
        last = int((len(src) - hop - fade) / period)
        scores = []
        for k in range(max(last, 1)):
            v = -0.5 * rough[k:k + firings + 3].mean() - 0.25 * used[k:k + firings].mean()
            if i:
                v += like(cut(prev + long[i - 1], fade), cut(k, fade))
            if i == len(long) - 1:
                v += like(cut(k + firings, fade), cut(first, fade))
            scores.append(v)
        k = int(np.argmax(scores))
        if i == 0: first = k
        g = cut(k, hop + fade).copy()
        g[:fade] *= up; g[hop:hop + fade] *= 1 - up
        at = round(begin[i] * period)
        out[at:at + len(g)] += g
        used *= 0.8; used[k:k + firings] += 1; prev = k
    ring = out[:n].copy(); ring[:fade] += out[n:]
    return ring


def step(a, b, fires):
    """b turned by whole firings, so that the strong ones of an engine's round fall on the strong ones of a."""
    period = SR / NOTE
    turns = [np.roll(b, round(k * period)) for k in range(fires)]
    match = [np.dot(a, t) / np.sqrt(np.dot(a, a) * np.dot(t, t)) for t in turns]
    k = int(np.argmax(match))
    return turns[k], match[k]


def tick(x, fires):
    """Ticking over: at that speed each firing is a thump of its own, and no two in a round are alike."""
    period = SR / NOTE
    at = np.arange(len(x)) / period
    k = at.astype(int) % fires
    strong = np.array([1.0, 0.62, 0.86, 0.5, 0.74])[:fires]
    t = at % 1.0
    lump = 0.16 + strong[k] * np.minimum(t / 0.05, 1.0) * np.exp(-t * 3.2) * 1.5
    return x * lump


def tone(x, low, top, body=0.0):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / np.sqrt(1 + (low / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / top) ** 6)
    g *= 1 + body * np.exp(-((np.log(np.maximum(f, 1) / 900)) / 0.9) ** 2)
    return np.fft.irfft(X * g, len(x))


def save(path, x):
    n = round(FIRINGS / NOTE * OUT_SR)
    X = np.fft.rfft(x)[:n // 2 + 1]
    X = np.pad(X, (0, max(0, n // 2 + 1 - len(X))))
    y = np.fft.irfft(X, n) * n / len(x)
    y = y / np.sqrt(np.mean(y * y)) * 0.16
    y = np.tanh(y * 1.1) / 1.1
    y = np.append(y, y[:OVER])
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(OUT_SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


# recording, from second, to second: gear changes and the bangs of petrol burning in a hot exhaust
HITS = {"shift": ("q_shift_1", 0.115, 0.40), "shift2": ("q_shift_2", 0.0, 0.28), "bang": ("q_lag_1", 0.0, 0.16),
        "bang2": ("q_lag_3", 0.03, 0.26), "bang3": ("q_lag_4", 0.185, 0.36)}


def hits(src, out):
    for name, (rec, a, b) in HITS.items():
        x = load(src / (rec + ".mp3"))
        x = sosfiltfilt(butter(2, 80, "high", fs=SR, output="sos"), x)[int(a * SR):int(b * SR)].copy()
        t = np.linspace(0, 1, len(x))
        x *= np.minimum(np.arange(len(x)) / (SR * 0.001), 1) * (1 - t) ** 0.8
        x = np.tanh(x / np.abs(x).max() * 1.3) * 0.95
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(out / (name + ".ogg"))],
                       input=x.astype(np.float32).tobytes(), check=True)


def whine(src, out):
    """The gearbox: only its whistle, without the hum of the car around it."""
    x = load(src / "w_gear_2.mp3")
    x = sosfiltfilt(butter(4, [560, 6500], "band", fs=SR, output="sos"), x)
    a, fade = int(0.3 * SR), int(0.12 * SR)
    best = max(range(int(2.0 * SR), int(2.4 * SR), 3), key=lambda n: float(np.dot(x[a:a + fade], x[a + n:a + n + fade])))
    r = x[a:a + best].copy(); up = np.linspace(0, 1, fade)
    r[:fade] = x[a:a + fade] * np.sqrt(up) + x[a + best:a + best + fade] * np.sqrt(1 - up)
    y = np.interp(np.arange(0, len(r), SR / OUT_SR), np.arange(len(r)), r)
    y = y / np.sqrt(np.mean(y * y)) * 0.16
    y = np.append(y, y[:OVER])
    with wave.open(str(out / "gearbox.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(OUT_SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


def main():
    src = Path(sys.argv[1]); out = Path(__file__).resolve().parent.parent / "audio" / "engines"
    out.mkdir(parents=True, exist_ok=True)
    if len(sys.argv) == 2:
        hits(src, out.parent / "hits"); whine(src, out)
    for name, p in PACKS.items():
        if len(sys.argv) > 2 and name not in sys.argv[2:]: continue
        prev = None; report = []
        for kind, count in (("pull", PULL), ("lift", LIFT)):
            rec, a, b, f0, f1 = p[kind]
            x = load(src / (rec + ".mp3"))[int(a * SR):int(b * SR)]
            note = follow(x, f0, f1)
            flat, was = flatten(x, note)
            fix = follow(flat, NOTE, NOTE)                          # a second look puts right what the first got wrong
            flat, at = flatten(flat, fix)
            was = np.interp(np.linspace(0, 1, len(flat)), np.linspace(0, 1, len(was)), was)
            flat, at = lock(flat)
            was = np.interp(at, np.arange(len(was)), was)
            flat = even(flat)
            lo, hi = np.percentile(was, 4), np.percentile(was, 97)
            marks = np.exp(np.linspace(np.log(lo), np.log(hi), count))
            for k, m in enumerate(marks):
                near = np.abs(np.log(was / m))
                order = np.where(near <= max(np.sort(near)[min(int(SR * 0.5), len(near) - 1)], 0.09))[0]
                beat = SR / NOTE
                piece = flat[round(np.ceil(order[0] / beat) * beat):order[-1] + 1]     # from the start of a firing
                r = loop(piece)
                r = tone(r, 45.0 * NOTE / m, 15000 * NOTE / m, 0.5 if kind == "pull" else 0.9)
                if prev is not None:
                    r, c = step(prev, r, p["fires"])
                    report.append("%s%d %.0f Hz %.2fs match %.2f" % (kind, k, m, len(piece) / SR, c))
                else:
                    report.append("%s%d %.0f Hz %.2fs" % (kind, k, m, len(piece) / SR))
                if kind == "pull" and k == 0:
                    base = r
                    save(out / (name + "_idle.wav"), tick(r, p["fires"]))
                prev = r if kind == "pull" or k else r
                save(out / ("%s_%s%d.wav" % (name, kind, k)), r)
            prev = base
        print(name, "; ".join(report), flush=True)


if __name__ == "__main__":
    main()
