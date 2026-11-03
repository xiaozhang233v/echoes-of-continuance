"""Pixelate the sprite-gen attack rows at Elias's 88-art-px scale (ELIAS_BH for another height) and lay them out on Dead Cells timing.

One row scale per state (median of key-A head matches over its frames), area downsample,
one palette over every attack frame, cyan lock, 1-px outline. Frames stay as sprite-gen
extracted them (feet on the cell's bottom line, foot-centroid aligned).
"""
import json, os, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw
from scipy import ndimage
from skimage.feature import match_template

HERE = Path(__file__).parent
KEY_A = Path(__file__).parent.parent / 'design' / 'identity' / 'key_A_cut.png'
# ELIAS_BH: Elias's body height in art px. 88 is the 2026-10-08 set (displayed x2); the lead chose 120 on 2026-10-26
# (1280x720 world canvas, 1 art px = 1 canvas px). Only the pixel density changes: the same drawings are sampled more
# finely, and every length the pipeline draws or measures in art px is scaled by BH / 88. At 88 nothing is touched,
# so the 88 set rebuilds bit for bit.
BH = int(os.environ.get('ELIAS_BH', '88'))
SC = 1 if BH == 88 else BH / 88
SUFFIX = '' if BH == 88 else f'_bh{BH}'                 # build folders of other heights: out_final_bh120/ ...
K = 1306 / 86 if BH == 88 else 1306 / 86 * 88 / BH      # source px per art px of the key-A head scale


def sc(v):
    """An art-px length (or speed, or height) at this body height; v itself at 88."""
    return v if SC == 1 else v * SC


def sci(v):
    """sc() for counts and integer lengths."""
    return v if SC == 1 else int(round(v * SC))


OUTLINE = (24, 22, 21); CYAN = (120, 236, 255)
ROWS = {'draw_slash': 'run_draw', 'slash2': 'run_attacks', 'thrust3': 'run_attacks',
        'air_slash': 'run_attacks', 'plunge': 'run_attacks'}

A = np.asarray(Image.open(KEY_A)).astype(np.float32) / 255


def gray(rgba, bg=0.83):
    a = rgba[..., 3:4]
    return (rgba[..., :3] * a + bg * (1 - a)) @ [0.3, 0.59, 0.11]


TPL0 = gray(A[103:282, 400:640])
TPLS = [np.asarray(Image.fromarray(TPL0.astype(np.float32), 'F').rotate(r, Image.BICUBIC, fillcolor=0.83)) for r in (-24, -12, 0, 12, 24)]


def shrink(g, f):
    im = Image.fromarray(g.astype(np.float32), 'F')
    return np.asarray(im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.BOX))


def head_scale(rgba):
    g = shrink(gray(rgba), .5); a = shrink(rgba[..., 3], .5)
    best = (-1, 0)
    for TPL in TPLS:
        for k in np.arange(0.20, 0.70, 0.01):
            t = shrink(TPL, k * .5); h, w = t.shape
            r = match_template(g, t)
            cov = ndimage.uniform_filter(a, (h, w))[h // 2:h // 2 + r.shape[0], w // 2:w // 2 + r.shape[1]]
            r[cov < 0.6] = -1
            if r.max() > best[0]:
                best = (float(r.max()), float(k))
    return best


def cyan_mask(rgba):
    f = rgba[..., :3].astype(float) / 255; mx, mn = f.max(-1), f.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0); r, g, b = f[..., 0], f[..., 1], f[..., 2]
    return (b > r + .15) & (g > r + .15) & (np.abs(g - b) < .25) & (sat > .35) & (mx > .6) & (rgba[..., 3] > 128)


def down(img, f):
    """Area-downsample a frame by f (art px per frame px), anchored on its bottom-centre foot line."""
    pad = int(np.ceil(2 / f))
    img = np.pad(img, ((pad, 0), (0, pad), (0, 0)))         # room so the sample box keeps the ground edge
    rgba = img.astype(np.float32) / 255; a = rgba[..., 3]
    H, W = a.shape
    w, h = int(W * f), int(H * f)
    box = (0, H - h / f, w / f, H)                       # keep the bottom edge (ground) on a pixel edge

    def area(ch):
        return np.asarray(Image.fromarray(ch.astype(np.float32), 'F').resize((w, h), Image.BOX, box=box))
    cov = area(a)
    rgb = np.stack([area(rgba[..., c] * a) for c in range(3)], -1) / np.maximum(cov, 1e-6)[..., None] * 255
    cyan = area(cyan_mask(img).astype(np.float32))
    return cov, rgb, cyan


def pixel(cov, rgb, cyan, pal):
    mask = (cov > .5) | (cyan > .2)
    q = np.asarray(Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).quantize(palette=pal, dither=Image.Dither.NONE).convert('RGB')).copy()
    q[cyan > .2] = CYAN
    mask = np.pad(mask, 1); q = np.pad(q, ((1, 1), (1, 1), (0, 0)))
    ring = ndimage.binary_dilation(mask, ndimage.generate_binary_structure(2, 1)) & ~mask
    ring[-1:] = False                                     # no outline below the ground row
    q[ring] = OUTLINE; mask |= ring
    return np.dstack([q, mask * 255]).astype(np.uint8)


if __name__ == '__main__':
    frames, scales = {}, {}
    for state, run in ROWS.items():
        fs = sorted((HERE / run / 'frames' / state).glob('frame-*.png'), key=lambda p: int(p.stem.split('-')[1]))
        frames[state] = [np.asarray(Image.open(p).convert('RGBA')) for p in fs]
        cache = HERE / f'scale_{state}.json'
        if cache.exists():
            ms = json.load(open(cache))
        else:
            ms = [head_scale(f.astype(np.float32) / 255) for f in frames[state]]
            json.dump(ms, open(cache, 'w'))
        top = max(v for v, _ in ms)
        scales[state] = float(np.median([k for v, k in ms if v >= top - 0.08]))   # the frames whose head reads best
        print(state, 'head scales', [(round(k, 2), round(v, 2)) for v, k in ms], '-> row', round(scales[state], 3))
    downs = {s: [down(f, 1 / (scales[s] * K)) for f in frames[s]] for s in frames}
    stack = np.concatenate([np.clip(d[1], 0, 255)[d[0] > .5] for v in downs.values() for d in v])[None].astype(np.uint8)
    pal = Image.fromarray(stack).quantize(colors=29, method=Image.Quantize.MEDIANCUT)
    out = HERE / 'px'; out.mkdir(exist_ok=True)
    meta = {}
    for s, v in downs.items():
        meta[s] = []
        for i, d in enumerate(v):
            p = pixel(*d, pal)
            # crop to content, remember where the feet line and the cell centre sit
            ys, xs = np.nonzero(p[..., 3]); x0, x1, y1 = xs.min(), xs.max() + 1, ys.max() + 1   # feet = lowest opaque row
            cx = p.shape[1] / 2 - x0                           # sprite-gen centred the foot centroid on the cell
            Image.fromarray(p[ys.min():y1, x0:x1]).save(out / f'{s}_{i}.png')
            meta[s].append({'w': int(x1 - x0), 'h': int(y1 - ys.min()), 'ax': float(cx)})
    json.dump({'scales': scales, 'frames': meta}, open(out / 'meta.json', 'w'), indent=1)
    # contact sheet x3 on the ground line
    Z = 3; row_h = 130 * Z
    sheet = Image.new('RGB', (1600 * 2, row_h * len(downs)), (30, 40, 45)); d = ImageDraw.Draw(sheet)
    for r, s in enumerate(downs):
        x = 10; d.text((6, r * row_h + 6), s, fill=(220, 220, 220))
        for i in range(len(meta[s])):
            im = Image.open(out / f'{s}_{i}.png'); big = im.resize((im.width * Z, im.height * Z), Image.NEAREST)
            sheet.paste(big, (x, (r + 1) * row_h - 10 - big.height), big); x += big.width + 18
        d.line([(0, (r + 1) * row_h - 10), (sheet.width, (r + 1) * row_h - 10)], fill=(80, 120, 130))
    sheet = sheet.crop((0, 0, max(1, max(sum(meta[s][i]['w'] * Z + 18 for i in range(len(meta[s]))) for s in meta) + 20), sheet.height))
    sheet.save(HERE / 'px_rows_sheet.png')
    print('done')
