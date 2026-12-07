"""Scale a drawn in-between (final_run/mids/<kind>_<i>.png) to the size of its two v6 neighbours, measured on the head
(the key-A head template the rows were scaled with): coarse pix_rows.head_scale, then a fine search in 0.0025 steps.
Feet stay on the ground line, the torso goes back on the centre line; the unscaled frame is kept as <kind>_<i>_unscaled.png
(rerunning starts again from it). Usage: python fixscale_final.py mid:1 mid:9 third:1 third:9"""
import sys, shutil, numpy as np
from pathlib import Path
from PIL import Image
from scipy import ndimage
from skimage.feature import match_template
HERE = Path(__file__).parent; sys.path.insert(0, str(HERE))
import pix_rows as PR
MIDS = HERE / 'final_run' / 'mids'; K = HERE / 'v6_run' / 'derived' / 'run16'


def fine_scale(rgba):
    s0, k0 = PR.head_scale(rgba); g = PR.shrink(PR.gray(rgba), .5); a = PR.shrink(rgba[..., 3], .5); best = (-1, k0)
    for TPL in PR.TPLS:
        for k in np.arange(k0 - 0.02, k0 + 0.0201, 0.0025):
            t = PR.shrink(TPL, k * .5); h, w = t.shape; r = match_template(g, t)
            cov = ndimage.uniform_filter(a, (h, w))[h // 2:h // 2 + r.shape[0], w // 2:w // 2 + r.shape[1]]; r[cov < 0.6] = -1
            if r.max() > best[0]: best = (float(r.max()), float(k))
    return best[1]


def torso_x(a):
    al = a[..., 3] > 127; ys, xs = np.nonzero(al); top, h = ys.min(), ys.max() - ys.min()
    return float(np.nonzero(al[top + int(.15 * h):top + int(.5 * h)])[1].mean())


def height(a):
    ys = np.nonzero(a[..., 3] > (0.5 if a.dtype.kind == 'f' else 127))[0]; return int(ys.max() - ys.min())


if __name__ == '__main__':
    load = lambda p: np.asarray(Image.open(p).convert('RGBA')).astype(np.float32) / 255
    for arg in sys.argv[1:]:
        kind, i = arg.split(':')[0], int(arg.split(':')[1])
        src = MIDS / f'{kind}_{i}_unscaled.png'
        if not src.exists(): shutil.copy(MIDS / f'{kind}_{i}.png', src)
        m = np.asarray(Image.open(src).convert('RGBA'))
        ka, kb, km = fine_scale(load(K / f'frame-{i}.png')), fine_scale(load(K / f'frame-{(i + 1) % 16}.png')), fine_scale(m.astype(np.float32) / 255)
        f = (ka + kb) / 2 / km
        ys, xs = np.nonzero(m[..., 3] > 0); bot = ys.max(); content = Image.fromarray(m[ys.min():bot + 1, xs.min():xs.max() + 1])
        sc = content.resize((round(content.width * f), round(content.height * f)), Image.LANCZOS)
        out = Image.new('RGBA', (m.shape[1], m.shape[0])); cx = (xs.min() + xs.max()) / 2
        out.alpha_composite(sc, (int(round(cx - sc.width / 2)), bot + 1 - sc.height))
        o = np.asarray(out); dx = int(round(o.shape[1] / 2 - torso_x(o))); o2 = np.zeros_like(o)
        if dx > 0: o2[:, dx:] = o[:, :o.shape[1] - dx]
        elif dx < 0: o2[:, :dx] = o[:, -dx:]
        else: o2 = o
        Image.fromarray(o2).save(MIDS / f'{kind}_{i}.png')
        print(f'{kind} {i}: head scale keys {ka:.4f}/{kb:.4f}, drawn {km:.4f} -> x{f:.3f}; height {height(m)} -> {height(o2)} '
              f'(keys {height(load(K / f"frame-{i}.png"))}, {height(load(K / f"frame-{(i + 1) % 16}.png"))})')
