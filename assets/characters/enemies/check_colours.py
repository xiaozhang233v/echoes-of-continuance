"""Colour rules of the enemy exports (readme_zh_cn.md, art bible sections 4 and 6), checked on every opaque pixel
of the godot/ strips of the hound, its variants and the elites. Prints what it finds per file; it does not change
anything.

Rules, as the enemy pipelines apply them:
- glow is amber only: bright saturated colours (v > 0.85, s > 0.45) have a hue of 15-55 deg;
- no green, cyan or blue (hue 75-260 deg) and no magenta near ARGUS's (hue 315-345 deg) on any colour with
  s >= 0.25 and v >= 0.25 (the brand stripe is the muted orchid at ~303 deg, set by hound/source/palette_fix.json);
- no Bone-value whites: a near-neutral light colour (s < 0.25, v > 0.79) must be one of the amber glow colours
  (the white-hot core #FDFBF7 included); Bone #E4DCCB (s 0.11, v 0.89) is Elias's alone. The elites' pipeline caps
  pale paint at v 0.78, which rounds to 0.780-0.784.
The explosion strip (vfx/) is an effect, not a body: it is listed with the same measurements but kept apart.

usage: python check_colours.py [ENEMIES_DIR]
"""
import colorsys
import glob
import os
import sys

import numpy as np
from PIL import Image

GLOWS = {(0xb0, 0x46, 0x03), (0xdc, 0x6a, 0x07), (0xe6, 0xaf, 0x0e), (0xf0, 0xd2, 0x7b), (0xfd, 0xfb, 0xf7),
         (0x8a, 0x54, 0x18), (0x5e, 0x3a, 0x12)}           # the amber glows and their dimmed visor steps


def problems(c):
    h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in c])
    h *= 360
    out = []
    if v > 0.85 and s > 0.45 and not 15 <= h <= 55:
        out.append('glow not amber')
    if s >= 0.25 and v >= 0.25 and 75 <= h < 260:
        out.append('green/cyan/blue')
    if s >= 0.25 and v >= 0.25 and 315 <= h <= 345:
        out.append('magenta')
    if s < 0.25 and v > 0.79 and tuple(c) not in GLOWS:
        out.append('Bone-value white')
    return out


def check(path):
    a = np.array(Image.open(path).convert('RGBA'))
    cols, counts = np.unique(a[a[..., 3] > 0][:, :3], axis=0, return_counts=True)
    hits = {}
    for c, n in zip(cols, counts):
        for p in problems(c):
            hits.setdefault(p, []).append(('#%02x%02x%02x' % tuple(c), int(n)))
    return len(cols), hits


if __name__ == '__main__':
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.abspath(__file__))
    total = {'body': 0, 'vfx': 0}
    for f in sorted(glob.glob(os.path.join(root, '*', 'godot', '*', '*.png'))):
        kind = 'vfx' if os.sep + 'vfx' + os.sep in f else 'body'
        n, hits = check(f)
        total[kind] += sum(len(v) for v in hits.values())
        rel = os.path.relpath(f, root).replace(os.sep, '/')
        print(f'{rel:60s} {n:3d} colours  ' + ('; '.join(f'{k}: {v}' for k, v in hits.items()) or 'ok'))
    print(f"rule hits: sprites {total['body']}, effects {total['vfx']}")
