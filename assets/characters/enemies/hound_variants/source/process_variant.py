"""Turn one generated variant image into a native-pixel sprite at the base hound's scale.

usage: python process_variant.py RAW.png OUT.png
Each generated image holds two sprites on one ground line: on the left an unchanged copy of the base
hound (the scale reference), on the right the variant. The two are split at the widest empty column
gap. The copy's height in image pixels divided by the base hound's art height gives the pixel pitch,
and the variant is snapped at that pitch, so every variant is measured against the same hound.
Colours: the base hound's palette (read from its Godot strips) plus at most EXTRA colours for parts
the hound does not have (copper, hazard stripes...), then Elias's outline colour on the silhouette.
ELIAS_BH (../../hound/source/enemy_scale.py): at another scale the EXTRA colours are still picked on the
variant snapped against the 2026-10-15 hound (PALETTE_HOUND_H), so only the pixel density changes.
Run with the sprite-gen venv python (imports sprite_gen and ../../hound/source/process_keys.py).
"""
import colorsys
import glob
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
HOUND = os.path.join(HERE, '..', '..', 'hound')
sys.path.insert(0, os.path.join(HOUND, 'source'))
from sprite_gen.frames import extract as X  # noqa: E402
from process_keys import regrid, apply, kmeans  # noqa: E402
import enemy_scale as ES  # noqa: E402

EXTRA = 8
GLOWS = [(0xb0, 0x46, 0x03), (0xdc, 0x6a, 0x07), (0xe6, 0xaf, 0x0e), (0xf0, 0xd2, 0x7b), (0xfd, 0xfb, 0xf7)]
NEW_COLOUR_DIST = 30          # RGB distance from every hound colour that marks a pixel as a new material
PALETTE_HOUND_H = 47          # the base hound's art height in the 2026-10-15 set, where the extra colours were picked


def hound_palette():
    if ES.SC != 1:                       # the 2026-10-15 colours, whatever subset the re-sampled hound uses
        return ES.hound_palette_2026_10_15()
    cols = set()
    for f in glob.glob(os.path.join(HOUND, 'godot', 'sprites', 'enemy_hound_*.png')):
        a = np.array(Image.open(f).convert('RGBA'))
        cols |= {tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()}
    cols.discard((0x18, 0x16, 0x15))
    return sorted(cols)


def split(im):
    a = np.array(im)[..., 3] >= 128
    cols = a.any(axis=0)
    xs = np.nonzero(cols)[0]
    x0, x1 = xs.min(), xs.max()
    best, start, run_start = (0, None), None, None
    for x in range(x0, x1 + 1):
        if not cols[x]:
            if run_start is None:
                run_start = x
        elif run_start is not None:
            length = x - run_start
            if length > best[0]:
                best = (length, (run_start + x) // 2)
            run_start = None
    if best[1] is None:
        raise SystemExit('no empty gap between the reference hound and the variant')
    return im.crop((0, 0, best[1], im.height)), im.crop((best[1], 0, im.width, im.height)), best[0]


def fix_spill(snap):
    """Green-hued pixels (key bleeding into thin glowing parts such as electric arcs) become the amber glow
    colour nearest in brightness. Returns (RGBA array, pixels fixed)."""
    arr = np.array(snap)
    m = arr[..., 3] >= 128
    f = arr[..., :3].astype(np.float32) / 255
    mx, mn = f.max(-1), f.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    greenish = m & (f[..., 1] >= f[..., 0]) & (f[..., 1] > f[..., 2] + 0.1) & (sat > 0.35)
    glows = np.array(GLOWS, np.float32)
    if greenish.any():
        luma = (f[greenish] @ np.array([0.299, 0.587, 0.114])) * 255
        gl = glows @ np.array([0.299, 0.587, 0.114])
        arr[greenish, :3] = glows[np.abs(luma[:, None] - gl[None]).argmin(1)].astype(np.uint8)
    return arr, int(greenish.sum())


def extra_colours(arr, base):
    """At most EXTRA new colours for the pixels far from every hound colour: (allowed, dropped, new pixels)."""
    rgb = arr[arr[..., 3] >= 128][:, :3].astype(np.float32)
    B = np.array(base, np.float32)
    dist = np.sqrt(((rgb[:, None, :] - B[None]) ** 2).sum(-1)).min(1)
    new = rgb[dist > NEW_COLOUR_DIST]
    extras = kmeans(new, EXTRA) if len(new) >= EXTRA * 4 else []
    allowed, dropped = [], []
    for c in extras:                     # new materials: copper/rust/amber/ochre (strong colours only up to 48 deg, gold) or near-grey
        h, sv, v = colorsys.rgb_to_hsv(*[x / 255 for x in c])
        ok = sv < 0.2 or (h * 360 <= 60 and (sv <= 0.5 or h * 360 <= 48))
        (allowed if ok else dropped).append(tuple(c))
    return allowed, dropped, new


if __name__ == '__main__':
    raw, out = sys.argv[1:3]
    target_h = json.load(open(os.path.join(HOUND, 'godot', 'manifest.json'), encoding='utf-8'))['art_height_px']
    im = Image.open(raw).convert('RGBA')
    left, right, gap = split(im)
    ref = left.crop(X.solid_alpha_bbox(left))
    var = right.crop(X.solid_alpha_bbox(right))
    p = ref.height / target_h
    rl = X.estimate_pixel_grid_runlen(ref, 48)
    snap = regrid(var, (p, p))
    ref_snap = regrid(ref, (p, p))
    base = hound_palette()
    arr, spill = fix_spill(snap)
    snap = Image.fromarray(arr, 'RGBA').copy()
    if ES.SC == 1:
        extras, dropped, new = extra_colours(arr, base)
    else:                                # the 2026-10-15 colours: picked at the 2026-10-15 pitch
        q = ref.height / PALETTE_HOUND_H
        extras, dropped, new = extra_colours(fix_spill(regrid(var, (q, q)))[0], base)
    final = apply(snap, base + [tuple(c) for c in extras])
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    final.save(out)
    hues = []
    for c in extras:
        h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in c])
        hues.append(f'#{c[0]:02x}{c[1]:02x}{c[2]:02x} h{h * 360:.0f} s{s:.2f}')
    print(f'{os.path.basename(raw)}: gap {gap}px, ref {ref.size} -> pitch {p:.2f} (run-length {rl[0]:.2f}), '
          f'ref snapped {ref_snap.size}, variant {final.size} = {(final.height - 2) / target_h:.2f}x hound height, '
          f'green spill fixed {spill}px, new-material pixels {len(new)}, extras [{", ".join(hues)}]'
          + (f', dropped {["#%02x%02x%02x" % c for c in dropped]}' if dropped else ''))
