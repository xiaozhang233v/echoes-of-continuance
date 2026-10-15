"""Apply palette_fix.json to processed hound frames and dim the visor on the whiff pose.

usage: python fix_palette.py IN_DIR OUT_DIR
Every enemy_hound_*.png in IN_DIR is recoloured with palette_fix.json["map"]. For the file named
enemy_hound_whiff.png, the amber glow component that sits in the head (the left-most one, since the
hound faces left) is also mapped with palette_fix.json["whiff_visor_dim"].
"""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FIX = json.load(open(os.path.join(HERE, 'palette_fix.json'), encoding='utf-8'))


def hex3(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def remap(a, table, mask=None):
    rgb = a[..., :3]
    out = a.copy()
    for old, new in table.items():
        hit = np.all(rgb == hex3(old), axis=-1) & (a[..., 3] > 0)
        if mask is not None:
            hit &= mask
        out[hit, :3] = hex3(new)
    return out


def head_glow_mask(a):
    """Connected component (8-neighbour) of glow pixels with the smallest x: the visor."""
    glow = np.zeros(a.shape[:2], bool)
    for c in FIX['whiff_visor_dim']['map']:
        glow |= np.all(a[..., :3] == hex3(c), axis=-1) & (a[..., 3] > 0)
    seen = np.zeros_like(glow)
    comps = []
    for y, x in zip(*np.nonzero(glow)):
        if seen[y, x]:
            continue
        stack, comp = [(y, x)], []
        seen[y, x] = True
        while stack:
            cy, cx = stack.pop()
            comp.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < glow.shape[0] and 0 <= nx < glow.shape[1] and glow[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
        comps.append(comp)
    mask = np.zeros_like(glow)
    if comps:
        head = min(comps, key=lambda c: min(p[1] for p in c))
        for y, x in head:
            mask[y, x] = True
    return mask


if __name__ == '__main__':
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    for fn in sorted(os.listdir(src)):
        if not (fn.startswith('enemy_hound_') and fn.endswith('.png')):
            continue
        a = np.array(Image.open(os.path.join(src, fn)).convert('RGBA'))
        if fn == 'enemy_hound_whiff.png':
            a = remap(a, FIX['whiff_visor_dim']['map'], head_glow_mask(a))
        a = remap(a, FIX['map'])
        Image.fromarray(a, 'RGBA').save(os.path.join(dst, fn))
        print('fixed', fn)
