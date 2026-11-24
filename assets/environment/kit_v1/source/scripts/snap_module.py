"""Snap one generated environment sheet to Elias's 120 px pixel density (candidate preview).

usage: python snap_module.py RAW.png OUT_PREFIX [--layer present|memory] [--background] [--split]
                             [--cyan] [--colours N]
RAW holds an Elias copy on the left (the ruler) and the piece on the right, split at the first empty
column gap right of the ruler. pitch = Elias copy height / 119 (the 120 px idle's art height).
--background : background plane - no outline, colours pulled 12% toward the layer's dark haze
--split      : the sheet is a row of separate props; write each connected group as OUT_PREFIX_<n>.png
--cyan       : the piece is operable hardware, so its glowing cyan stays (Signal Cyan ramp)
The kit itself is built by build_kit.py from picks/*.json; this tool only previews candidates.
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kitlib as K  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument('raw'); ap.add_argument('out')
ap.add_argument('--layer', default='present', choices=('present', 'memory'))
ap.add_argument('--background', action='store_true')
ap.add_argument('--split', action='store_true')
ap.add_argument('--cyan', action='store_true')
ap.add_argument('--colours', type=int, default=28)
a = ap.parse_args()

snap, pitch = K.snap_raw(a.raw)
img = K.quantise(snap, a.layer, a.colours, cyan=a.cyan, background=a.background)
if not a.background:
    img = K.outline(img)
if a.split:
    parts = K.split_parts(img)
    for k, (_, _, pim) in enumerate(parts, 1):
        K.save_png(pim, f'{a.out}_{k}.png')
    print(f'{a.raw}: pitch {pitch:.2f}, {len(parts)} parts, sizes {[p.size for _, _, p in parts]}')
else:
    K.save_png(img, f'{a.out}.png')
    print(f'{a.raw}: pitch {pitch:.2f}, piece {img.size} ({img.height / K.ELIAS_H:.2f}x Elias tall)')
