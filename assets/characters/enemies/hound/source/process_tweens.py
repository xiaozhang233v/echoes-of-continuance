"""Snap one generated in-between to native pixels at the scale of its two key poses, then put it on
the hound's fixed palette.

usage: python process_tweens.py RAW.png KEY_A.png KEY_B.png OUT.png
KEY_A / KEY_B are the colour-fixed key poses (out_fixed/). The in-between's body area is matched to
the mean of theirs, so it sits at the same 48 px scale; colours are mapped to the nearest colour
those keys use. Run with the sprite-gen venv python (imports sprite_gen through process_keys).
"""
import sys

import numpy as np
from PIL import Image

from process_keys import snap, regrid, area, apply


def palette_of(paths):
    cols = set()
    for p in paths:
        a = np.array(Image.open(p).convert('RGBA'))
        cols |= {tuple(c) for c in a[a[..., 3] >= 128][:, :3].tolist()}
    cols.discard((0x18, 0x16, 0x15))   # outline is re-applied by apply()
    return sorted(cols)


if __name__ == '__main__':
    raw, key_a, key_b, out = sys.argv[1:5]
    comp, pitch, src, s = snap(raw)
    target = (area(Image.open(key_a)) + area(Image.open(key_b))) / 2
    note = []
    if min(pitch) < 4 or min(s.size) < 8:          # grid detection collapsed: start from the area match
        p0 = (area(comp) / target) ** 0.5
        pitch, src = (p0, p0), 'area-guess'
        s = regrid(comp, pitch)
    for _ in range(3):                         # converge the body area onto the keys' mean
        r = (area(s) / target) ** 0.5
        if abs(r - 1) <= 0.03:
            break
        pitch = (pitch[0] * r, pitch[1] * r)
        s = regrid(comp, pitch)
        note.append(f'{r:.3f}')
    final = apply(s, palette_of([key_a, key_b]))
    final.save(out)
    print(f'{raw}: pitch {pitch[0]:.2f} ({src}) size {s.size} area/target {area(s) / target:.3f}'
          + (f' rescaled x{"/".join(note)}' if note else ''))
