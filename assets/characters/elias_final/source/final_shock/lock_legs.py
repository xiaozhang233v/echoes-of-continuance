"""Keeps the feet planted through the shocked tremble (lead 2026-10-28; design/quick-specs/hound-interaction-pass-2026-10-28.md
G1). Codex drew the two tremble drawings with the front leg about 8 art px apart, so swapping them every 3 ticks made the
front foot hop on the floor. The second tremble drawing keeps its own upper body and takes the first one's legs, joined at
the row where the two silhouettes differ least between 50 and 62 % of the height (below register.py's torso band at
15-50 %, so the drawing's anchor does not move). Both drawings are lined up the way the export places them: torso centroid (register.py)
and the feet line.

Called by build_all.py right after the pixel step (the 120 px set only); it reads and rewrites out_*/frames/shocked_2.png.
"""
import numpy as np
from PIL import Image


def _torso_x(alpha):
    h = alpha.shape[0]
    band = alpha[int(h * 0.15):int(h * 0.5)]
    return float(np.nonzero(band)[1].mean())


def lock(first, second):
    """Rewrites [second] with [first]'s legs; returns its meta entry (w, h, ax) as build_all.py writes them."""
    a = np.asarray(Image.open(first).convert('RGBA'))
    b = np.asarray(Image.open(second).convert('RGBA'))
    # a's x + shift = b's x. The export puts each drawing at round(pivot - torso x) (pivot a whole pixel), so the shift
    # is the difference of those roundings; rounding the torso difference instead can land the legs 1 px apart.
    shift = int(round(-_torso_x(a[..., 3] > 0))) - int(round(-_torso_x(b[..., 3] > 0)))
    ha, hb = a.shape[0], b.shape[0]
    left = min(0, shift)
    right = max(b.shape[1], a.shape[1] + shift)
    top = min(0, hb - ha)
    canvas_a = np.zeros((hb - top, right - left, 4), np.uint8)
    canvas_b = np.zeros_like(canvas_a)
    canvas_a[hb - ha - top:, shift - left:shift - left + a.shape[1]] = a        # feet lines on the same bottom row
    canvas_b[-top:, -left:-left + b.shape[1]] = b
    aa, bb = canvas_a[..., 3] > 0, canvas_b[..., 3] > 0
    rows = np.nonzero(bb.any(1))[0]
    y0, y1 = rows.min(), rows.max()
    # Below the torso band (its last row is 50 % down), so the anchor register.py takes from it stays put.
    span = range(y0 + int((y1 - y0 + 1) * 0.5) + 1, y0 + int((y1 - y0) * 0.62))
    cut = min(span, key=lambda y: (int((aa[y] ^ bb[y]).sum()), y))
    out = canvas_b.copy()
    out[cut:] = canvas_a[cut:]
    ys, xs = np.nonzero(out[..., 3])
    crop = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(crop).save(second)
    low = crop[int(crop.shape[0] * 0.8):, :, 3] > 0
    ax = float(np.nonzero(low)[1].mean()) if low.any() else crop.shape[1] / 2
    return {'w': int(crop.shape[1]), 'h': int(crop.shape[0]), 'ax': round(ax, 1)}
