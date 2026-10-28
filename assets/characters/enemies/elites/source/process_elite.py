"""Turn one generated elite image into a native-pixel sprite at Elias's scale.

usage: python process_elite.py RAW.png OUT.png [HEIGHT_VS_ELIAS]
HEIGHT_VS_ELIAS (e.g. 1.1) overrides the drawn height: the lead wants elites about Elias's height,
a little taller at most, so the elite is re-snapped to that many Elias heights.
Each generated image holds two sprites on one ground line: on the left an unchanged copy of Elias
(the scale reference), on the right the elite. They are split at the widest empty column gap; the
copy's height in image pixels divided by Elias's art height (87 px) gives the pixel pitch.
Colours, in order:
1. green-key spill (on paint edges) is turned back into ochre paint;
2. glowing pixels (bright and saturated) may only take the hound's amber glow colours;
3. everything else takes the hound palette (minus the glows) plus at most EXTRA new colours, which
   must be copper/rust/amber/ochre (hue <= 60, strong ones <= 48) or near-grey;
4. near-white non-glow colours are capped below Bone value: in this game only Elias wears Bone whites.
ELIAS_BH (../../hound/source/enemy_scale.py): Elias's height is measured on the ELIAS_GODOT export at that
height; a light may be LIGHT_MAX_PX x scale^2 pixels; the EXTRA colours are still picked on the elite snapped
against the 2026-10-15 Elias (PALETTE_ELIAS_H), so only the pixel density changes.
Run with the sprite-gen venv python (imports sprite_gen and ../../hound/source/process_keys.py).
"""
import colorsys
import glob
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

EXTRA = 12
NEW_COLOUR_DIST = 30
GLOWS = [(0xb0, 0x46, 0x03), (0xdc, 0x6a, 0x07), (0xe6, 0xaf, 0x0e), (0xf0, 0xd2, 0x7b), (0xfd, 0xfb, 0xf7)]
LIGHT_MAX_PX = 14            # an amber patch this small is a light (visor slit, beacon, pilot light)
PAINT_MAX_S = 0.55           # bright paint is faded: in the Present only lights are fully saturated
MAX_V_NEUTRAL = 0.78          # cap for pale non-glow colours, s < 0.35 (Bone #E4DCCB is v 0.89)
PALETTE_ELIAS_H = 87          # Elias's idle height in the 2026-10-15 set, where the extra colours were picked


def hound_palette():
    if ES.SC != 1:                       # the 2026-10-15 colours, whatever subset the re-sampled hound uses
        return ES.hound_palette_2026_10_15()
    cols = set()
    for f in glob.glob(os.path.join(HOUND, 'godot', 'sprites', 'enemy_hound_*.png')):
        a = np.array(Image.open(f).convert('RGBA'))
        cols |= {tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()}
    cols.discard((0x18, 0x16, 0x15))
    return sorted(cols)


def elias_height():
    b = ES.elias_idle().getbbox()
    return b[3] - b[1]


def split(im):
    cols = (np.array(im)[..., 3] >= 128).any(axis=0)
    xs = np.nonzero(cols)[0]
    best, run = (0, None), None
    for x in range(xs.min(), xs.max() + 1):
        if not cols[x]:
            run = x if run is None else run
        elif run is not None:
            if x - run > best[0]:
                best = (x - run, (run + x) // 2)
            run = None
    if best[1] is None:
        raise SystemExit('no empty gap between the Elias copy and the elite')
    return im.crop((0, 0, best[1], im.height)), im.crop((best[1], 0, im.width, im.height)), best[0]


def nearest(rgb, pal):
    P = np.array(pal, np.float32)
    return P[((rgb[:, None, :] - P[None]) ** 2).sum(-1).argmin(1)]


def hsv(c):
    h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in c])
    return h * 360, s, v


def colours(snap, light_max_px):
    """Steps 1-2 on a snapped elite: green spill back to paint, lights to the amber glows.
    Returns (a, f, m, glow, green, painted); f holds the new glow and paint colours."""
    a = np.array(snap)
    m = a[..., 3] >= 128
    f = a[..., :3].astype(np.float32)
    mx, mn = f.max(-1), f.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    green = m & (f[..., 1] >= f[..., 0]) & (f[..., 1] > f[..., 2] + 25) & (sat > 0.35)
    # a glow is very bright and saturated; ochre paint (the Lineman) sits below this and stays paint
    amber = m & (((mx >= 220) & (sat >= 0.6)) | ((mx >= 240) & (sat >= 0.35)))
    near = amber.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        near |= np.roll(np.roll(amber, dy, 0), dx, 1)
    core = m & (mx >= 235) & (sat < 0.2) & near          # white-hot core only inside a light
    # a light is a small amber patch or one with a white-hot core; a large bright patch without a
    # core is paint (the Lineman's ochre shell) and stays paint
    lab = np.zeros(amber.shape, np.int32)
    keep_light = np.zeros_like(amber)
    nlab = 0
    for y0, x0 in zip(*np.nonzero(amber)):
        if lab[y0, x0]:
            continue
        nlab += 1
        stack, comp = [(y0, x0)], []
        lab[y0, x0] = nlab
        while stack:
            cy, cx = stack.pop()
            comp.append((cy, cx))
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= ny < amber.shape[0] and 0 <= nx < amber.shape[1] and amber[ny, nx] and not lab[ny, nx]:
                    lab[ny, nx] = nlab
                    stack.append((ny, nx))
        ys, xs = zip(*comp)
        touches_core = core[np.clip(np.array(ys) + 1, 0, amber.shape[0] - 1), xs].any() or core[ys, xs].any()             or core[np.clip(np.array(ys) - 1, 0, amber.shape[0] - 1), xs].any()
        if len(comp) <= light_max_px or touches_core:
            keep_light[ys, xs] = True
    painted = amber & ~keep_light
    glow = keep_light | core | green
    # glowing pixels: amber glow colours only (by brightness for green spill, by colour otherwise)
    # green-key spill on the elites sits on paint edges, not in lights: turn it back into ochre paint
    if green.any():
        for y, x in zip(*np.nonzero(green)):
            h_, s_, v_ = colorsys.rgb_to_hsv(*(f[y, x] / 255))
            f[y, x] = np.array(colorsys.hsv_to_rgb(42 / 360, min(s_, PAINT_MAX_S), v_)) * 255
    glow = glow & ~green
    sel = glow
    if sel.any():
        f[sel] = nearest(f[sel], GLOWS)
    return a, f, m, glow, green, painted


def extra_colours(rgb, base):
    """Step 3: at most EXTRA new colours for the pixels far from every hound colour, faded and capped
    (step 4). Returns (kept, dropped)."""
    B = np.array(base, np.float32)
    dist = np.sqrt(((rgb[:, None, :] - B[None]) ** 2).sum(-1)).min(1)
    new = rgb[dist > NEW_COLOUR_DIST]
    extras = kmeans(new, EXTRA) if len(new) >= EXTRA * 4 else []
    kept, dropped = [], []
    for c in extras:
        h, s, v = hsv(c)
        ok = s < 0.2 or (h <= 60 and (s <= 0.5 or h <= 48))
        if ok and v > 0.7 and s > PAINT_MAX_S:             # loud paint -> faded paint
            c = tuple(int(round(x)) for x in np.array(colorsys.hsv_to_rgb(h / 360, PAINT_MAX_S, v)) * 255)
        if ok and s < 0.35 and v > MAX_V_NEUTRAL:          # Bone-value white -> cap it
            k = MAX_V_NEUTRAL / v
            c = tuple(int(round(x * k)) for x in c)
        (kept if ok else dropped).append(tuple(c))
    return kept, dropped


if __name__ == '__main__':
    raw, out = sys.argv[1:3]
    want = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
    target_h = elias_height()
    left, right, gap = split(Image.open(raw).convert('RGBA'))
    ref = left.crop(X.solid_alpha_bbox(left))
    el = right.crop(X.solid_alpha_bbox(right))
    p = ref.height / target_h
    drawn = el.height / p / target_h                   # elite height in Elias heights, as drawn
    if want:
        p = el.height / (want * target_h)
    snap = regrid(el, (p, p))
    a, f, m, glow, green, painted = colours(snap, LIGHT_MAX_PX if ES.SC == 1 else int(round(LIGHT_MAX_PX * ES.SC ** 2)))
    base = [c for c in hound_palette() if c not in GLOWS]
    # the rest: hound colours + allowed new materials
    rest = m & ~glow
    rgb = f[rest]
    if ES.SC == 1:
        kept, dropped = extra_colours(rgb, base)
    else:                                              # the 2026-10-15 colours: picked at the 2026-10-15 pitch
        q = el.height / (want * PALETTE_ELIAS_H) if want else ref.height / PALETTE_ELIAS_H
        _, f0, m0, glow0, _, _ = colours(regrid(el, (q, q)), LIGHT_MAX_PX)
        kept, dropped = extra_colours(f0[m0 & ~glow0], base)
    f[rest] = nearest(rgb, base + kept)
    a[..., :3] = np.clip(f, 0, 255).astype(np.uint8)
    final = apply(Image.fromarray(a, 'RGBA').copy(), sorted({tuple(c) for c in a[m][:, :3].tolist()}))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    final.save(out)
    print(f'{os.path.basename(raw)}: gap {gap}px, Elias copy {ref.size} -> pitch {p:.2f}, elite {final.size} = '
          f'{(final.height - 2) / target_h:.2f}x Elias (drawn {drawn:.2f}x), glow px {int(glow.sum())} (green spill {int(green.sum())}, paint kept as paint {int(painted.sum())}), '
          f'extras {["#%02x%02x%02x" % c for c in kept]}' + (f', dropped {["#%02x%02x%02x" % c for c in dropped]}' if dropped else ''))
