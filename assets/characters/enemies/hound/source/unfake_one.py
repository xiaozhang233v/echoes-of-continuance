"""Snap one keyed GPT 'pixel art' still to its native pixel grid (sprite-gen's pixel-unfake primitives),
then lock a palette, force Elias's outline colour, and build an in-game-scale comparison with Elias.

usage: python unfake_one.py IN.png OUT_PREFIX [target_height] [palette_size]
"""
import sys
from collections import Counter
from PIL import Image, ImageDraw
from sprite_gen.frames import extract as X

OUTLINE = (0x18, 0x16, 0x15, 255)
src, prefix = sys.argv[1], sys.argv[2]
target_h = int(sys.argv[3]) if len(sys.argv) > 3 else 48
pal_n = int(sys.argv[4]) if len(sys.argv) > 4 else 24
import os
ELIAS = sys.argv[5] if len(sys.argv) > 5 else None

im = Image.open(src).convert('RGBA')
bbox = X.solid_alpha_bbox(im)
comp = im.crop(bbox)
import os
pitch, phase0 = X.detect_pixel_grid(comp)
rl = X.estimate_pixel_grid_runlen(comp, 48)
if os.environ.get('PITCH'):
    pitch = (float(os.environ['PITCH']),) * 2
elif min(rl) > 2 and abs(rl[0] - pitch[0]) > 1.5:
    print('edge pitch', pitch, 'disagrees with run-length', rl, '-> using run-length')
    pitch = rl
phase = X._best_phase(comp, pitch)
print('bbox', bbox, 'size', comp.size, 'pitch', tuple(round(p, 2) for p in pitch), 'phase', phase)
snap = X.binarize_alpha(X.grid_snap_downscale(comp, pitch, detail_bias=True, phase=phase))
sb = X.solid_alpha_bbox(snap)
snap = snap.crop(sb)
print('snapped logical size', snap.size, '(target height', target_h, ')')

if target_h > 0 and abs(snap.height - target_h) > 2:
    # The model's blocks do not match the target scale: re-grid on the keyed source so the
    # subject comes out exactly target_h logical pixels tall (dominant colour per block).
    p = comp.height / target_h
    snap2 = X.binarize_alpha(X.grid_snap_downscale(comp, (p, p), detail_bias=True, phase=(0.0, 0.0)))
    snap2 = snap2.crop(X.solid_alpha_bbox(snap2))
    print('re-gridded to', snap2.size, 'block', round(p, 2))
    snap.save(prefix + '_native_unscaled.png')
    snap = snap2

import numpy as np
arr = np.array(snap).astype(np.float32)
mask = arr[..., 3] >= 128
rgb = arr[mask][:, :3]
uniq_before = len(np.unique(rgb.astype(np.uint8), axis=0))
def kmeans(rgb, n):
    """Deterministic k-means; each cluster snaps to its most common member colour."""
    n = max(1, min(n, len(np.unique(rgb.astype(np.uint8), axis=0))))
    data = rgb * np.array([0.8, 1.0, 0.7], np.float32)
    order = np.argsort(rgb @ np.array([0.299, 0.587, 0.114]))
    cent = data[order[np.linspace(0, len(order) - 1, n).astype(int)]].copy()
    for _ in range(30):
        lab = ((data[:, None, :] - cent[None]) ** 2).sum(-1).argmin(1)
        for k in range(n):
            sel = data[lab == k]
            if len(sel):
                cent[k] = sel.mean(0)
    q = np.zeros_like(rgb)
    for k in range(n):
        sel = rgb[lab == k]
        if len(sel):
            vals, cnt = np.unique(sel.astype(np.uint8), axis=0, return_counts=True)
            q[lab == k] = vals[cnt.argmax()]
    return q

mx, mn = rgb.max(1), rgb.min(1)
sat = (mx - mn) / np.maximum(mx, 1)
glow = (mx > 170) & (sat > 0.45)                                    # amber light + white-hot core
purple = (rgb[:, 0] > rgb[:, 1] + 18) & (rgb[:, 2] > rgb[:, 1] + 18) & ~glow   # brand stripe
qrgb = np.zeros_like(rgb)
used = 0
for sel, n in ((glow, 4), (purple, 2)):
    if sel.sum() >= n:
        qrgb[sel] = kmeans(rgb[sel], n)
        used += n
rest = ~(glow | purple)
qrgb[rest] = kmeans(rgb[rest], pal_n - used)
accent = glow | purple
print('accent pixels', int(accent.sum()))
outa = arr.copy()
outa[mask, :3] = qrgb
outa[~mask] = 0
out = Image.fromarray(outa.astype(np.uint8), 'RGBA').copy()
print('colours before', uniq_before)
# outer outline = Elias's outline colour
px = out.load()
w, h = out.size
edge = []
for y in range(h):
    for x in range(w):
        if px[x, y][3] < 128:
            continue
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if nx < 0 or ny < 0 or nx >= w or ny >= h or px[nx, ny][3] < 128:
                edge.append((x, y))
                break
for x, y in edge:
    r, g, b, _ = px[x, y]
    if 0.299 * r + 0.587 * g + 0.114 * b < 70:   # unify the drawn outline; keep lit rim pixels and glows
        px[x, y] = OUTLINE
# 1-px transparent margin
pad = Image.new('RGBA', (w + 2, h + 2), (0, 0, 0, 0))
pad.alpha_composite(out, (1, 1))
out = pad
out.save(prefix + '_native.png')
cols = Counter(p[:3] for p in out.get_flattened_data() if p[3])
print('native', out.size, 'colours', len(cols))
out.resize((out.width * 4, out.height * 4), Image.NEAREST).save(prefix + '_x4.png')

# in-game comparison: Elias idle (88 art px) + hound on a Present-ish strip, art px x3
el = (Image.open(ELIAS).convert('RGBA') if ELIAS else Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'elias_final', 'godot', 'sprites', 'char_elias_idle_armed.png')).convert('RGBA').crop((0, 0, 170, 99)))
el = el.crop(el.getbbox())
W = 12 + el.width + 20 + out.width + 12
H = max(el.height, out.height) + 18
bg = Image.new('RGBA', (W, H), (52, 44, 38, 255))
d = ImageDraw.Draw(bg)
g = H - 6
d.rectangle((0, g, W, H), fill=(47, 40, 34, 255))
d.line((0, g, W, g), fill=(138, 122, 102, 255))
bg.alpha_composite(el, (12, g - el.height + 1))
bg.alpha_composite(out, (12 + el.width + 20, g - out.height + 2))
bg.resize((W * 3, H * 3), Image.NEAREST).save(prefix + '_vs_elias.png')
print('wrote', prefix + '_native.png', prefix + '_x4.png', prefix + '_vs_elias.png')
