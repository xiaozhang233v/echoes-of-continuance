"""Snap one generated environment piece to Elias's 120 px pixel density.

usage: python snap_module.py RAW.png OUT_PREFIX [--background] [--split] [--colours N]
RAW holds an Elias copy on the left (the ruler) and the piece on the right, split at the widest empty
column gap. pitch = Elias copy height / 119 (the 120 px idle's art height).
--background : background plane - no outline, colours pulled 12% toward a dark warm haze
--split      : the piece is a row of separate props; write each connected group as OUT_PREFIX_<n>.png
"""
import argparse
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, r'C:/Users/<user>/Desktop/echoes-of-continuance-main/assets/characters/enemies/hound/source')
from sprite_gen.frames import extract as X  # noqa: E402
from process_keys import regrid, kmeans  # noqa: E402

ELIAS_H = 119
OUTLINE = (0x18, 0x16, 0x15)
GLOWS = [(0xb0, 0x46, 0x03), (0xdc, 0x6a, 0x07), (0xe6, 0xaf, 0x0e), (0xf0, 0xd2, 0x7b), (0xfd, 0xfb, 0xf7)]

ap = argparse.ArgumentParser()
ap.add_argument('raw'); ap.add_argument('out')
ap.add_argument('--background', action='store_true')
ap.add_argument('--split', action='store_true')
ap.add_argument('--colours', type=int, default=28)
a = ap.parse_args()


def split_gap(im, min_gap=12):
    """The Elias ruler is the leftmost figure: cut at the first empty column run of at least min_gap
    pixels to the right of it (the widest gap can sit between two props)."""
    cols = (np.array(im)[..., 3] >= 128).any(axis=0)
    xs = np.nonzero(cols)[0]
    run = None
    for x in range(xs.min(), xs.max() + 1):
        if not cols[x]:
            run = x if run is None else run
        elif run is not None:
            if x - run >= min_gap:
                return (run + x) // 2
            run = None
    raise SystemExit('no gap between the Elias ruler and the piece')


def erode4(M):
    o = M.copy()
    o[1:] &= M[:-1]; o[:-1] &= M[1:]; o[:, 1:] &= M[:, :-1]; o[:, :-1] &= M[:, 1:]
    return o


def dilate(M, it):
    o = M.copy()
    for _ in range(it):
        n = o.copy()
        n[1:] |= o[:-1]; n[:-1] |= o[1:]; n[:, 1:] |= o[:, :-1]; n[:, :-1] |= o[:, 1:]
        o = n
    return o


def label(M):
    lab = np.zeros(M.shape, np.int32); n = 0
    for y0, x0 in zip(*np.nonzero(M)):
        if lab[y0, x0]:
            continue
        n += 1; lab[y0, x0] = n; st = [(y0, x0)]
        while st:
            y, x = st.pop()
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < M.shape[0] and 0 <= xx < M.shape[1] and M[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n; st.append((yy, xx))
    return lab, n


im = Image.open(a.raw).convert('RGBA')
cut = split_gap(im)
left, right = im.crop((0, 0, cut, im.height)), im.crop((cut, 0, im.width, im.height))
ref = left.crop(X.solid_alpha_bbox(left))
piece = right.crop(X.solid_alpha_bbox(right))
p = ref.height / ELIAS_H
snap = regrid(piece, (p, p))
arr = np.array(snap)
m = arr[..., 3] >= 128
f = arr[..., :3].astype(np.float32)
mx, mn = f.max(-1), f.min(-1)
sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
glow = m & (mx >= 215) & (sat >= 0.5)
rest = m & ~glow
pal = kmeans(f[rest], a.colours)
P = np.array(pal, np.float32)
f[rest] = P[((f[rest][:, None, :] - P[None]) ** 2).sum(-1).argmin(1)]
G = np.array(GLOWS, np.float32)
if glow.any():
    f[glow] = G[((f[glow][:, None, :] - G[None]) ** 2).sum(-1).argmin(1)]
if a.background:
    haze = np.array((30, 26, 23), np.float32)
    f[rest] = f[rest] * 0.88 + haze * 0.12
arr[..., :3] = np.clip(f, 0, 255).astype(np.uint8)
arr[~m] = 0
arr[m, 3] = 255
if not a.background:
    ring = m & ~erode4(m)
    dark = (arr[..., :3].astype(np.float32) @ np.array([0.299, 0.587, 0.114])) < 75
    arr[ring & dark & ~glow, :3] = OUTLINE
out = Image.fromarray(arr, 'RGBA')
if a.split:
    lab, n = label(dilate(m, 2))
    parts = []
    for i in range(1, n + 1):
        ys, xs = np.nonzero((lab == i) & m)
        if len(ys) < 60:
            continue
        parts.append((xs.min(), out.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))))
    for k, (_, pim) in enumerate(sorted(parts, key=lambda t: t[0]), 1):
        pim.save(f'{a.out}_{k}.png')
    print(f'{a.raw}: pitch {p:.2f}, {len(parts)} props, sizes {[pi.size for _, pi in sorted(parts, key=lambda t: t[0])]}')
else:
    out.save(f'{a.out}.png')
    print(f'{a.raw}: pitch {p:.2f}, piece {out.size} ({out.height / ELIAS_H:.2f}x Elias tall)')
