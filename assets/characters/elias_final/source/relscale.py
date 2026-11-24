"""Relative size of every drawing in a row, against the row's own key 0: its head and its shoulder pad are cut from
key 0 and searched in each drawing over fine scale steps and small rotations (same drawing style, so the match is
much tighter than against key A). Prints observations; `--apply` rescales the in-betweens and any listed keys of
derived/<state>16 so their median (head, pad) size equals the keys' median."""
import json, sys, numpy as np
from pathlib import Path
from PIL import Image
from scipy import ndimage
from skimage.feature import match_template
BG = 0.83

def gray(rgba):
    a = rgba[..., 3:4] / 255.0; return ((rgba[..., :3] / 255.0) * a + BG * (1 - a)) @ [0.3, 0.59, 0.11]

def shrink(g, k):
    im = Image.fromarray(g.astype(np.float32), 'F'); return np.asarray(im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.BOX))

def templates(f0):
    al = f0[..., 3] > 0; ys, xs = np.nonzero(al); top, h = ys.min(), ys.max() - ys.min()
    band = al[top:top + int(0.16 * h)]; bx = np.nonzero(band)[1].max()
    head = gray(f0)[top:top + int(0.17 * h), bx - int(0.17 * h):bx + 2]
    rgb = f0[..., :3].astype(int); lum = rgb.mean(-1); sat = rgb.max(-1) - rgb.min(-1)
    pads = al & (lum > 175) & (sat < 50); pads[top + int(0.45 * h):] = False
    lab, n = ndimage.label(ndimage.binary_opening(pads, iterations=2)); s = max(ndimage.find_objects(lab), key=lambda s: (s[0].stop - s[0].start) * (s[1].stop - s[1].start))
    m = 8; pad = gray(f0)[s[0].start - m:s[0].stop + m, s[1].start - m:s[1].stop + m]
    return {'head': head, 'pad': pad}

def rel(frame, tpl, D=0.5):
    g = shrink(gray(frame), D); al = shrink(frame[..., 3] / 255.0, D); best = (-1, 1.0)
    for r in (-12, -6, 0, 6, 12):
        t0 = np.asarray(Image.fromarray(tpl.astype(np.float32), 'F').rotate(r, Image.BICUBIC, fillcolor=BG))
        for k in np.arange(0.84, 1.17, 0.01):
            t = shrink(t0, k * D); h, w = t.shape
            res = match_template(g, t); cov = ndimage.uniform_filter(al, (h, w))[h // 2:h // 2 + res.shape[0], w // 2:w // 2 + res.shape[1]]
            res[cov < 0.5] = -1
            if res.max() > best[0]: best = (float(res.max()), float(k), r)
    v, k0, r = best
    t0 = np.asarray(Image.fromarray(tpl.astype(np.float32), 'F').rotate(r, Image.BICUBIC, fillcolor=BG))
    for k in np.arange(k0 - 0.012, k0 + 0.0121, 0.003):
        t = shrink(t0, k * D); h, w = t.shape
        res = match_template(g, t); cov = ndimage.uniform_filter(al, (h, w))[h // 2:h // 2 + res.shape[0], w // 2:w // 2 + res.shape[1]]
        res[cov < 0.5] = -1
        if res.max() > v: v, k0 = float(res.max()), float(k)
    return v, k0

if __name__ == '__main__':
    d = Path(sys.argv[1]); apply = '--apply' in sys.argv; extra_keys = [int(x) for x in sys.argv[2:] if x.isdigit()]
    stride = int(sys.argv[sys.argv.index('--stride') + 1]) if '--stride' in sys.argv else 2   # keys every <stride> drawings
    if '--stride' in sys.argv: extra_keys = [k for k in extra_keys if k != stride]
    paths = sorted(d.glob('frame-*.png'), key=lambda p: int(p.stem.split('-')[1]))
    fr = [np.asarray(Image.open(p).convert('RGBA')) for p in paths]
    T = templates(fr[0]); rows = []
    for i, f in enumerate(fr):
        (vh, kh), (vp, kp) = rel(f, T['head']), rel(f, T['pad'])
        sz = np.sqrt(kh * kp) if vp >= 0.85 else kh          # the pad turns with the arm swing: use it only when it matches well
        rows.append(sz); print(f'{i:2d} {"key" if i % stride == 0 else "tw "} head x{kh:.3f} ({vh:.2f})  pad x{kp:.3f} ({vp:.2f})  -> {sz:.3f}', flush=True)
    sizes = np.array(rows)
    ref = float(np.median([sizes[i] for i in range(0, len(fr), stride) if i not in extra_keys]))
    print('keys median', round(ref, 3))
    if apply:
        log = {}
        for i, p in enumerate(paths):
            if i % stride != 0 or i in extra_keys:
                k = ref / sizes[i]
                if abs(k - 1) < 0.01: continue
                im = Image.open(p).convert('RGBA'); b = im.getbbox(); c = im.crop(b)
                c = c.resize((round(c.width * k), round(c.height * k)), Image.LANCZOS)
                cell = Image.new('RGBA', im.size); cell.paste(c, ((b[0] + b[2]) // 2 - c.width // 2, b[3] - c.height), c); cell.save(p)
                log[i] = round(float(k), 3)
        json.dump({'relscale': log, 'keys_median': ref}, open(d / 'relscale.json', 'w'), indent=1); print('rescaled', log)
