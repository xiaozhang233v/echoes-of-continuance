"""Snap the frames sprite-gen extracted from one generated row to native pixels at the hound's scale.

usage:
  python process_rows.py RUN_DIR STATE IDLE_KEY.png OUT_DIR [--fx WIDTH] [--area-ratio R]

All frames of a row come from one image at one drawing scale, so they share one grid pitch (the
median of the per-frame detections) and one scale factor; only the grid phase is fitted per frame.
- Character rows: the scale makes the row's mean body area equal R x the idle key's area (R = 1).
- --fx WIDTH: an effect row; the scale makes the widest frame WIDTH art px wide, and the colours
  are reduced to an effect palette instead of the hound's. --fx-palette W picks that palette on the row
  snapped W px wide (the 2026-10-15 width, 64) so another WIDTH keeps the same 14 colours.
Character frames are mapped to the colours of the colour-fixed key poses (out_fixed/), or with
--palette-from PNG... to the colours of those images (a variant's rows: its idle sprite).
Writes OUT_DIR/<state>_<n>.png, 1-based in frame order. Run with the sprite-gen venv python.
"""
import argparse
import glob
import json
import os

import numpy as np
from PIL import Image
from sprite_gen.frames import extract as X

from process_keys import regrid, area, apply, kmeans

ap = argparse.ArgumentParser()
ap.add_argument('run_dir')
ap.add_argument('state')
ap.add_argument('idle_key')
ap.add_argument('out_dir')
ap.add_argument('--fx', type=int, default=0)
ap.add_argument('--fx-palette', type=int, default=0)
ap.add_argument('--area-ratio', type=float, default=1.0)
ap.add_argument('--palette-from', nargs='+', default=None)
a = ap.parse_args()

man = json.load(open(os.path.join(a.run_dir, 'frames', 'frames-manifest.json'), encoding='utf-8'))
row = next(r for r in man['rows'] if r.get('state') == a.state)
paths = [os.path.join(a.run_dir, f) if not os.path.isabs(f) else f for f in row['files']]
comps = []
for p in paths:
    im = Image.open(p).convert('RGBA')
    comps.append(im.crop(X.solid_alpha_bbox(im)))

pitches = []
for c in comps:
    pt, _ = X.detect_pixel_grid(c)
    rl = X.estimate_pixel_grid_runlen(c, 48)
    if min(rl) > 2 and (min(pt) < 2 or abs(rl[0] - pt[0]) > 1.5):
        pt = rl
    if min(pt) >= 2:
        pitches.append(pt[0])
p0 = float(np.median(pitches)) if pitches else 1.0


def snap_all(p):
    return [regrid(c, (p, p)) for c in comps]


if a.fx:
    k = max(c.width for c in comps) / a.fx / p0
    p = p0 * k
    snaps = snap_all(p)
else:
    target = area(Image.open(a.idle_key)) * a.area_ratio
    p = p0
    snaps = snap_all(p)
    for _ in range(4):
        r = (np.mean([area(s) for s in snaps]) / target) ** 0.5
        if abs(r - 1) <= 0.02:
            break
        p *= r
        snaps = snap_all(p)
os.makedirs(a.out_dir, exist_ok=True)
if a.fx:
    pal_snaps = snaps
    if a.fx_palette and a.fx_palette != a.fx:
        kp = max(c.width for c in comps) / a.fx_palette / p0      # as k above, so W gives that run's exact pitch
        pal_snaps = snap_all(p0 * kp)
    allrgb = np.concatenate([np.array(s)[np.array(s)[..., 3] >= 128][:, :3] for s in pal_snaps]).astype(np.float32)
    pal = []
    q = kmeans(allrgb, 14)
    pal = sorted({tuple(int(v) for v in c) for c in q})
else:
    keyd = os.path.dirname(os.path.abspath(a.idle_key))
    cols = set()
    for f in a.palette_from or glob.glob(os.path.join(keyd, 'enemy_hound_*.png')):
        arr = np.array(Image.open(f).convert('RGBA'))
        cols |= {tuple(c) for c in arr[arr[..., 3] >= 128][:, :3].tolist()}
    cols.discard((0x18, 0x16, 0x15))
    pal = sorted(cols)
for i, s in enumerate(snaps, 1):
    apply(s, pal).save(os.path.join(a.out_dir, f'{a.state}_{i}.png'))
print(f'{a.state}: {len(snaps)} frames, detected pitch {p0:.2f}, used {p:.2f}, sizes {[s.size for s in snaps]}'
      + ('' if a.fx else f', mean area / idle {np.mean([area(s) for s in snaps]) / area(Image.open(a.idle_key)):.2f}'))
