"""Size audit: one scale per sprite-gen row from several rigid body parts of key A (head, boots, shoulder pad,
knee pad), each searched over rotation and scale, aggregated by a robust median. Writes scale_audit.json."""
import json, sys, numpy as np
from pathlib import Path
from PIL import Image
from scipy import ndimage
from skimage.feature import match_template
HERE = Path(__file__).parent
KEY_A = Path(__file__).parent.parent / 'design' / 'identity' / 'key_A_cut.png'
sys.path.insert(0, str(HERE)); import build_all as B

A = np.asarray(Image.open(KEY_A).convert('RGBA')).astype(np.float32) / 255
BG = 0.83
def gray(rgba):
    a = rgba[..., 3:4]; return (rgba[..., :3] * a + BG * (1 - a)) @ [0.3, 0.59, 0.11]

def part(box):
    x0, y0, x1, y1 = box; return gray(A[y0:y1, x0:x1])

# rigid parts of key A (source px); rotations searched for each
f = A[..., :3] * 255; a = A[..., 3] > .5
lum = f.mean(-1); sat = f.max(-1) - f.min(-1); pads = a & (lum > 175) & (sat < 45)
lab, n = ndimage.label(ndimage.binary_opening(pads, iterations=2))
blobs = sorted([ndimage.find_objects(lab == i + 1)[0] for i in range(n)], key=lambda s: -(s[0].stop - s[0].start) * (s[1].stop - s[1].start))[:3]
blobs = sorted(blobs, key=lambda s: s[0].start)
sh = blobs[0]; kn = blobs[1]
pad_box = lambda s, m=10: (s[1].start - m, s[0].start - m, s[1].stop + m, s[0].stop + m)
PARTS = {
    'head': (part((400, 103, 640, 282)), range(-30, 31, 10)),
    'boot_near': (part((318, 1318, 545, 1412)), range(-45, 46, 15)),
    'boot_far': (part((520, 1310, 770, 1410)), range(-45, 46, 15)),
    'shoulder_pad': (part(pad_box(sh)), range(-40, 41, 20)),
    'knee_pad': (part(pad_box(kn)), range(-40, 41, 20)),
}

def shrink(g, k):
    im = Image.fromarray(g.astype(np.float32), 'F'); return np.asarray(im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.BOX))

def rotate(g, r):
    return np.asarray(Image.fromarray(g.astype(np.float32), 'F').rotate(r, Image.BICUBIC, expand=True, fillcolor=BG))

D = 1 / 3
def best_scale(frame, tpl, rots):
    g = shrink(gray(frame), D); al = shrink(frame[..., 3], D)
    best = (-1, 0)
    for r in rots:
        t0 = rotate(tpl, r)
        for k in np.arange(0.20, 0.82, 0.03):
            t = shrink(t0, k * D); h, w = t.shape
            if h < 6 or w < 6 or h >= g.shape[0] or w >= g.shape[1]: continue
            res = match_template(g, t)
            cov = ndimage.uniform_filter(al, (h, w))[h // 2:h // 2 + res.shape[0], w // 2:w // 2 + res.shape[1]]
            res[cov < 0.55] = -1
            if res.max() > best[0]: best = (float(res.max()), float(k), r)
    # refine the scale around the best (same rotation)
    v, k0, r = best
    if v < 0: return best[:2]
    t0 = rotate(tpl, r)
    for k in np.arange(k0 - 0.03, k0 + 0.031, 0.006):
        t = shrink(t0, k * D); h, w = t.shape
        if h < 6 or w < 6 or h >= g.shape[0] or w >= g.shape[1]: continue
        res = match_template(g, t)
        cov = ndimage.uniform_filter(al, (h, w))[h // 2:h // 2 + res.shape[0], w // 2:w // 2 + res.shape[1]]
        res[cov < 0.55] = -1
        if res.max() > v: v, k0 = float(res.max()), float(k)
    return v, k0

if __name__ == '__main__':
    out = json.load(open(HERE / 'scale_audit.json')) if (HERE / 'scale_audit.json').exists() else {}
    states = sys.argv[1:] or list(B.ROWS)
    for state in states:
        if state in out and state not in sys.argv[1:]: continue
        run = B.ROWS[state]
        fs = sorted((HERE / run / 'frames' / state).glob('frame-*.png'), key=lambda p: int(p.stem.split('-')[1]))
        rows = []
        for p in fs:
            fr = np.asarray(Image.open(p).convert('RGBA')).astype(np.float32) / 255
            rows.append({name: best_scale(fr, tpl, rots) for name, (tpl, rots) in PARTS.items()})
        vals = [(v, k, nm) for r in rows for nm, (v, k) in r.items() if v >= 0.55]
        ks = np.array([k for _, k, _ in vals]); ws = np.array([v for v, _, _ in vals])
        med = float(np.median(ks)) if len(ks) else None
        keep = ks[np.abs(ks / med - 1) < 0.15] if med else ks
        scale = float(np.median(keep)) if len(keep) else None
        out[state] = {'scale': scale, 'n': int(len(keep)), 'of': int(len(vals)), 'spread': float(np.std(keep) / scale) if scale else None,
                      'frames': [{nm: [round(v, 2), round(k, 3)] for nm, (v, k) in r.items()} for r in rows]}
        print(f"{state:12s} scale {scale:.3f}  parts used {len(keep)}/{len(vals)}  spread {out[state]['spread']:.3f}", flush=True)
        json.dump(out, open(HERE / 'scale_audit.json', 'w'), indent=1)
