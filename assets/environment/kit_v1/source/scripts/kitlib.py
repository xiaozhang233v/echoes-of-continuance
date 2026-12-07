"""Shared steps of the outer-lab environment kit.

Every codex sheet holds an Elias copy on the left (the ruler) and the piece on the right. The piece is
regridded to Elias's 120 px pixel density (pitch = ruler height / 119), its colours are reduced to a
small palette that obeys the layer's colour rules (art bible section 4), and it is cut into modules.

Run with sprite-gen's interpreter (it provides sprite_gen.frames.extract):
    C:/Users/<user>/.claude/skills/sprite-gen/.venv/Scripts/python
"""
import colorsys

import numpy as np
from PIL import Image
from sprite_gen.frames import extract as X

SNAP_VERSION = 'snap-1'            # bump when snap_raw/kill_key/regrid change (invalidates KIT_SNAP_CACHE)
ELIAS_H = 119                      # rows of the 120 px idle, the ruler's art height
OUTLINE = (0x18, 0x16, 0x15)       # Elias's outline colour, used on everything in the playable plane
AMBER = [(0xa8, 0x68, 0x1f), (0xdc, 0x8a, 0x2a), (0xe8, 0xa2, 0x3a), (0xf0, 0xd2, 0x7b), (0xfb, 0xf1, 0xd8)]
CYAN = [(0x1f, 0x9c, 0xb0), (0x3f, 0xe0, 0xf5), (0xd8, 0xfb, 0xff)]
HAZE_PRE = np.array((30, 26, 23), np.float32)      # warm brown-black the Present background leans to
HAZE_MEM = np.array((22, 34, 44), np.float32)      # Archive Blue the Memory background leans to
HAZE_MEM_B = np.array((34, 36, 40), np.float32)    # neutral charcoal for Memory look B


# ---------------------------------------------------------------- masks

def erode4(m):
    o = m.copy()
    o[1:] &= m[:-1]; o[:-1] &= m[1:]; o[:, 1:] &= m[:, :-1]; o[:, :-1] &= m[:, 1:]
    return o


def dilate4(m, it=1):
    o = m.copy()
    for _ in range(it):
        n = o.copy()
        n[1:] |= o[:-1]; n[:-1] |= o[1:]; n[:, 1:] |= o[:, :-1]; n[:, :-1] |= o[:, 1:]
        o = n
    return o


def label(m):
    """4-connected components; returns (labels, count), numbered in raster order of each component's
    first pixel. Works on row runs with union-find, so large sheets stay fast."""
    H, W = m.shape
    runs = []                                   # (y, x0, x1) per run, x1 exclusive
    row_runs = []
    for y in range(H):
        r = m[y].astype(np.int8)
        d = np.diff(np.concatenate(([0], r, [0])))
        starts, ends = np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]
        row_runs.append(list(range(len(runs), len(runs) + len(starts))))
        runs.extend((y, int(s), int(e)) for s, e in zip(starts, ends))
    parent = list(range(len(runs)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for y in range(1, H):
        prev, cur = row_runs[y - 1], row_runs[y]
        j = 0
        for i in cur:
            _, s, e = runs[i]
            while j < len(prev) and runs[prev[j]][2] <= s:
                j += 1
            k = j
            while k < len(prev) and runs[prev[k]][1] < e:
                a, b = find(i), find(prev[k])
                if a != b:
                    parent[max(a, b)] = min(a, b)
                k += 1
    lab = np.zeros((H, W), np.int32)
    ids = {}
    for i, (y, s, e) in enumerate(runs):
        r = find(i)
        if r not in ids:
            ids[r] = len(ids) + 1
        lab[y, s:e] = ids[r]
    return lab, len(ids)


def bbox(m):
    ys, xs = np.nonzero(m)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


# ---------------------------------------------------------------- snapping

def kill_key(im):
    """Drop magenta chroma-key remnants the matte left on edges (bright pink with little green)."""
    a = np.array(im.convert('RGBA'))
    r, g, b = (a[..., i].astype(np.int32) for i in range(3))
    key = (r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90)
    a[key, 3] = 0
    return Image.fromarray(a, 'RGBA')


def split_ruler(im, min_gap=12):
    """The Elias ruler is the leftmost figure: cut at the first empty column run of at least min_gap
    pixels right of it (the widest gap can sit between two props). Returns (ruler_box, piece_image)."""
    cols = (np.array(im)[..., 3] >= 128).any(axis=0)
    xs = np.nonzero(cols)[0]
    run = None
    for x in range(xs.min(), xs.max() + 1):
        if not cols[x]:
            run = x if run is None else run
        elif run is not None:
            if x - run >= min_gap:
                cut = (run + x) // 2
                left = im.crop((0, 0, cut, im.height))
                right = im.crop((cut, 0, im.width, im.height))
                return X.solid_alpha_bbox(left), right.crop(X.solid_alpha_bbox(right))
            run = None
    raise SystemExit('no gap between the Elias ruler and the piece')


def regrid(piece, pitch):
    s = X.binarize_alpha(X.grid_snap_downscale(piece, pitch, detail_bias=True, phase=X._best_phase(piece, pitch)))
    return s.crop(X.solid_alpha_bbox(s))


def snap_raw(path, min_gap=12):
    """Raw codex sheet -> (piece at art density, pitch)."""
    im = kill_key(Image.open(path))
    box, piece = split_ruler(im, min_gap)
    pitch = (box[3] - box[1]) / ELIAS_H
    if not 1.8 <= pitch <= 9.0:
        raise ValueError(f'{path}: ruler pitch {pitch:.2f} is implausible - check the Elias copy')
    return regrid(piece, (pitch, pitch)), pitch


# ---------------------------------------------------------------- colour

def kmeans(rgb, n):
    """Deterministic k-means in a perceptually weighted space; returns the modal real colour per cluster."""
    n = max(1, min(n, len(np.unique(rgb.astype(np.uint8), axis=0))))
    data = rgb * np.array([0.8, 1.0, 0.7], np.float32)
    order = np.argsort(rgb @ np.array([0.299, 0.587, 0.114]), kind='stable')
    cent = data[order[np.linspace(0, len(order) - 1, n).astype(int)]].copy()
    for _ in range(30):
        lab = ((data[:, None, :] - cent[None]) ** 2).sum(-1).argmin(1)
        for k in range(n):
            sel = data[lab == k]
            if len(sel):
                cent[k] = sel.mean(0)
    pal = []
    for k in range(n):
        sel = rgb[lab == k]
        if len(sel):
            vals, cnt = np.unique(sel.astype(np.uint8), axis=0, return_counts=True)
            pal.append(tuple(int(v) for v in vals[cnt.argmax()]))
    return pal


def _hsl_clamp(c, s_max):
    h, l, s = colorsys.rgb_to_hls(*(v / 255 for v in c))
    return tuple(int(round(v * 255)) for v in colorsys.hls_to_rgb(h, l, min(s, s_max)))


def _hsv(c):
    return colorsys.rgb_to_hsv(*(v / 255 for v in c))


def _from_hsv(h, s, v):
    return tuple(int(round(x * 255)) for x in colorsys.hsv_to_rgb(h, s, v))


def rule_present(c):
    """Present surfaces: warm earth, HSL saturation <= 45 %, no cyan/blue/magenta/red, no Bone white."""
    h, s, v = _hsv(c)
    deg = h * 360
    if 160 <= deg < 350 and s > 0.10:          # cold, purple or pink (key bleed) the model slipped in -> grey
        c = _from_hsv(h, 0.08, v)
    elif (deg >= 350 or deg < 12) and s > 0.25:  # red -> rust
        c = _from_hsv(20 / 360, s, v)
    c = _hsl_clamp(c, 0.45)
    h, s, v = _hsv(c)
    if v > 0.80:                                 # Bone whites are Elias-only
        c = _from_hsv(h, s, 0.80)
    return c


def rule_memory(c):
    """Memory surfaces: steel blue ambient (hue 200-212), no warm hue, low-chroma orchid only,
    saturated blues capped at V 60 % / S 50 %, pale neutrals capped at V 80 %."""
    h, s, v = _hsv(c)
    deg = h * 360
    if deg < 70 or deg >= 345:                   # no amber, no warmth: warm greys turn steel grey
        h, s = 206 / 360, min(s, 0.10)
    elif deg < 160:                              # foliage stays a muted grey-green
        s = min(s, 0.22)
    elif deg < 250:                              # ambient blues into the 200-212 lock
        h = min(max(deg, 200), 212) / 360
        s = min(s, 0.50)
        if s > 0.15:
            v = min(v, 0.60)
    else:                                        # purple/magenta -> muted Brand Orchid (lead 2026-10-26: no red-
        h, s, v = 303 / 360, min(s, 0.20), min(v, 0.60)   # looking circles, so it stays well below 35 % sat)
    v = min(v, 0.80)
    return _from_hsv(h, s, v)


def rule_memory_b(c):
    """Memory look B, a real working lab (lead 2026-10-27, "B working laboratory (neutral gray and off-white)"): neutral off-white and
    grey surfaces with only a slight cool cast; glass and sky keep a cold blue-green tint (hue 180-215,
    S <= 30 %, V <= 70 % once tinted); warm hues turn neutral, nothing reads amber, green or violet."""
    h, s, v = _hsv(c)
    deg = h * 360
    if deg < 70 or deg >= 345:                   # warm greys and any amber -> neutral with a slight cool cast
        h, s = 210 / 360, min(s, 0.05)
    elif deg < 160:                              # greens to grey
        s = min(s, 0.08)
    elif deg < 250:                              # glass, sky, steel tint
        h = min(max(deg, 180), 215) / 360
        s = min(s, 0.30)
        if s > 0.15:
            v = min(v, 0.70)
    else:                                        # violet: only the faint grey-violet band on the R4 column;
        s = min(s, 0.06)                         # above this a tube's glow reads pink
    v = min(v, 0.88)
    return _from_hsv(h, s, v)


RULES = {'present': rule_present, 'memory': rule_memory, 'memory_b': rule_memory_b}
HAZES = {'present': HAZE_PRE, 'memory': HAZE_MEM, 'memory_b': HAZE_MEM_B}


def quantise(img, layer, colours=28, cyan=False, background=False, glow=True, sat_max=None, rule=None):
    """Reduce img to a palette obeying the layer rules. Glowing pixels (bright and saturated) map to the
    fixed amber ramp (Present) or, only where the piece is operable hardware (cyan=True), to the cyan ramp.
    background=True pulls surfaces 12 % toward the layer's haze (value-compressed background plane).
    glow=False treats every pixel as surface (reflections, paint): the engine adds the light.
    sat_max caps surface saturation further (far planes: cold grey haze).
    rule names the surface rule and haze in RULES / HAZES (default: the layer's own)."""
    arr = np.array(img.convert('RGBA'))
    m = arr[..., 3] >= 128
    f = arr[..., :3].astype(np.float32)
    mx, mn = f.max(-1), f.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    hue = np.zeros(mx.shape, np.float32)
    rgb = f / 255
    for y, x in zip(*np.nonzero(m & (sat > 0.2))):
        hue[y, x] = colorsys.rgb_to_hsv(*rgb[y, x])[0] * 360
    glow = m & (mx >= 200) & (sat >= 0.45) & glow
    cyan_glow = glow & (hue >= 165) & (hue < 215)
    amber_glow = glow & (hue >= 15) & (hue < 65)
    if layer == 'memory':                         # no amber in Memory: it falls through to the surface rule
        amber_glow &= False
    if not cyan:
        cyan_glow &= False
    rest = m & ~cyan_glow & ~amber_glow
    if rest.any():
        surface = RULES[rule or layer]
        pal = [surface(c) for c in kmeans(f[rest], colours)]
        if sat_max is not None:
            pal = [_from_hsv(_hsv(c)[0], min(_hsv(c)[1], sat_max), _hsv(c)[2]) for c in pal]
        pal = np.array(pal, np.float32)
        f[rest] = pal[((f[rest][:, None, :] - pal[None]) ** 2).sum(-1).argmin(1)]
        if background:
            f[rest] = np.round(f[rest] * 0.88 + HAZES[rule or layer] * 0.12)
    for sel, ramp in ((amber_glow, AMBER), (cyan_glow, CYAN)):
        if sel.any():
            G = np.array(ramp, np.float32)
            f[sel] = G[((f[sel][:, None, :] - G[None]) ** 2).sum(-1).argmin(1)]
    arr[..., :3] = np.clip(f, 0, 255).astype(np.uint8)
    arr[~m] = 0
    arr[m, 3] = 255
    return Image.fromarray(arr, 'RGBA')


def haze(img, layer, rule=None):
    """The background-plane pull (12 % toward the layer's haze) for a piece quantised as playable."""
    a = np.array(img).astype(np.float32)
    m = a[..., 3] > 0
    hz = HAZES[rule or layer]
    f = a[..., :3]
    mx, mn = f.max(-1), f.min(-1)
    glow = m & (mx >= 200) & ((mx - mn) / np.maximum(mx, 1) >= 0.45)
    sel = m & ~glow
    f[sel] = np.round(f[sel] * 0.88 + hz * 0.12)
    a[..., :3] = f
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def reduce_moss(img, keep_bottom=0.30, keep_every=4, keep_every_bottom=2, min_clump=30):
    """Fewer plants on walls (lead 2026-10-27). Green growth is split into connected clumps; of the clumps
    up the wall (vines, moss patches) every keep_every-th stays, of the clumps whose centre sits in the
    bottom keep_bottom of the piece (damp moss at the skirting) every keep_every_bottom-th stays, counted
    left to right. Removed pixels are filled from the surrounding wall. Position-based and applied once
    per piece (never to pieces derived from an already thinned one)."""
    a = np.array(img.convert('RGBA'))
    m = a[..., 3] > 0
    f = a[..., :3].astype(np.float32) / 255
    mx, mn = f.max(-1), f.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    hue = np.zeros(mx.shape, np.float32)                     # olive moss lands near 40-60 deg after the rules
    for y, x in zip(*np.nonzero(m & (sat > 0.3))):
        hue[y, x] = colorsys.rgb_to_hsv(*f[y, x])[0] * 360
    green = m & (hue >= 40) & (hue < 120) & (sat >= 0.42) & (mx > 0.08) & (mx < 0.80)
    if not green.any():
        return img
    lab, n = label(green)
    H = a.shape[0]
    sizes = np.bincount(lab.ravel(), minlength=n + 1)
    upper, lower = [], []
    for i in range(1, n + 1):
        if sizes[i] < min_clump:                             # grime specks in the concrete are not plants
            continue
        ys, xs = np.nonzero(lab == i)
        (lower if ys.mean() >= H * (1 - keep_bottom) else upper).append((int(xs.min()), int(ys.min()), i))
    drop = np.zeros_like(green)
    for comps, every in ((upper, keep_every), (lower, keep_every_bottom)):
        for k, (_, _, i) in enumerate(sorted(comps)):
            if k % every:
                drop |= lab == i
    if not drop.any():
        return img
    for _ in range(2):                                       # the clump's own dark shading and rim go too
        drop |= dilate4(drop) & m & ~green & (mx < 0.32)
    return patch_fill(img, drop)


def patch_fill(img, hole, shifts_x=range(-56, 57), shifts_y=(0, -6, 6, -12, 12)):
    """Fill each hole region by copying the same-shaped patch from a nearby clean spot of the same piece: the
    shift whose surrounding ring matches the hole's ring best wins (walls keep their streaks and panel
    joints). Regions with no clean source fall back to fill_holes."""
    a = np.array(img.convert('RGBA'))
    H, W = hole.shape
    opaque = (a[..., 3] > 0) & ~hole
    lab, n = label(hole)
    A = a.astype(np.int32)
    leftover = np.zeros_like(hole)
    for i in range(1, n + 1):
        reg = lab == i
        ys, xs = np.nonzero(reg)
        ring = dilate4(reg, 2) & ~reg & opaque
        ry, rx = np.nonzero(ring)
        best = None
        for dy in shifts_y:
            for dx in shifts_x:
                if abs(dx) < 4 and dy == 0:
                    continue
                sy, sx = ys + dy, xs + dx
                if sy.min() < 0 or sx.min() < 0 or sy.max() >= H or sx.max() >= W:
                    continue
                if not opaque[sy, sx].all():
                    continue
                qy, qx = ry + dy, rx + dx
                ok = (qy >= 0) & (qx >= 0) & (qy < H) & (qx < W)
                if ok.sum() < len(ry) * 0.6:
                    continue
                e = np.abs(A[ry[ok], rx[ok], :3] - A[qy[ok], qx[ok], :3]).sum() / ok.sum()
                e += 0.15 * (abs(dx) + abs(dy))          # prefer near sources (same lighting)
                if best is None or e < best[0]:
                    best = (e, dy, dx)
        if best is None:
            leftover |= reg
            continue
        _, dy, dx = best
        a[ys, xs] = a[ys + dy, xs + dx]
    out = Image.fromarray(a, 'RGBA')
    if leftover.any():                                       # fill only the leftover, never an intended opening
        b = np.array(out)
        b[leftover, 3] = 0
        filled = np.array(fill_holes(Image.fromarray(b, 'RGBA'), keep_min=0))
        keep_open = (b[..., 3] == 0) & ~leftover
        filled[keep_open] = 0
        out = Image.fromarray(filled, 'RGBA')
    return out


AMBER_OFF = [(46, 43, 40), (58, 55, 51), (70, 66, 61), (82, 78, 72), (94, 90, 84)]   # dead glass, dark to light


def glow_states(img):
    """Lamp states for flicker: (off, emit). off = the piece with its amber glow pixels turned to dead glass;
    emit = the glow pixels alone (transparent elsewhere) for an additive or alpha-flickered overlay.
    Returns None when the piece has no lamp glow."""
    a = np.array(img.convert('RGBA'))
    m = a[..., 3] > 0
    glow = np.zeros(m.shape, bool)
    off = a.copy()
    for c, d in zip(AMBER, AMBER_OFF):
        sel = m & np.all(a[..., :3] == np.array(c, np.uint8), axis=-1)
        glow |= sel
        off[sel, :3] = d
    if glow.sum() < 6:
        return None
    emit = np.zeros_like(a)
    emit[glow] = a[glow]
    return Image.fromarray(off, 'RGBA'), Image.fromarray(emit, 'RGBA')


def flicker_pattern(name, seconds=8, tick=60):
    """A failing lamp's loop as [[state, ticks], ...] with state on / dim / off, from a seed derived from the
    piece name (same name -> same pattern). Mostly on, with irregular bursts of fast jumps and short blackouts."""
    import hashlib
    rng = np.random.default_rng(int(hashlib.sha1(name.encode()).hexdigest()[:8], 16))
    out, t, total = [], 0, seconds * tick
    while t < total:
        on = int(rng.integers(40, 160))
        out.append(['on', on]); t += on
        for _ in range(int(rng.integers(1, 5))):            # a burst of jumps
            st = 'off' if rng.random() < 0.55 else 'dim'
            d = int(rng.integers(2, 7))
            out.append([st, d]); t += d
            if rng.random() < 0.7:
                d = int(rng.integers(2, 9))
                out.append(['on', d]); t += d
        if rng.random() < 0.25:                              # an occasional longer blackout
            d = int(rng.integers(14, 40))
            out.append(['off', d]); t += d
    return out


def cold_grade(img, g):
    """Present cold grade (lead 2026-10-27: cold, severe, desolate - warmth reads as hope). A per-colour
    transform, so it adds no colours and stays deterministic:
      warm surfaces lose saturation (warm_sat), greens keep a little more (green_sat), every surface is
      pulled toward a cold grey of the same value (tint_hue / tint_sat / tint_amt), mids darken (gamma);
      amber glows follow g['lamp']: 'amber' (kept, slightly muted), 'pale' (weak pale sodium) or 'cold'
      (dead-cold fluorescent); cyan glows (operable hardware) and Elias's outline colour stay as they are."""
    a = np.array(img.convert('RGBA'))
    m = a[..., 3] > 0
    if not m.any():
        return img
    cols, inv = np.unique(a[m][:, :3], axis=0, return_inverse=True)
    out = []
    for c in cols:
        c = tuple(int(v) for v in c)
        if c == OUTLINE:
            out.append(c)
            continue
        h, s, v = _hsv(c)
        deg = h * 360
        if v >= 0.78 and s >= 0.40 and 165 <= deg < 215:          # operable cyan: untouched
            out.append(c)
            continue
        if v >= 0.70 and s >= 0.40 and 15 <= deg < 70:            # lamp glow
            lamp = g.get('lamp', 'amber')
            if lamp == 'amber':
                out.append(_from_hsv(h, s * 0.85, v))
            elif lamp == 'pale':
                out.append(_from_hsv(42 / 360, s * 0.40, v * 0.92))
            else:
                out.append(_from_hsv(g.get('tint_hue', 205) / 360, 0.12, v * 0.95))
            continue
        if deg < 70 or deg >= 330:
            s *= g.get('warm_sat', 0.3)
        elif deg < 170:
            s *= g.get('green_sat', 0.55)
        else:
            s *= g.get('cold_sat', 0.9)
        v = v ** g.get('gamma', 1.0) * g.get('value', 1.0)
        base = np.array(_from_hsv(h, s, v), np.float32)
        tint = np.array(_from_hsv(g.get('tint_hue', 205) / 360, g.get('tint_sat', 0.10), v), np.float32)
        t = g.get('tint_amt', 0.3)
        out.append(tuple(int(round(x)) for x in np.clip(base * (1 - t) + tint * t, 0, 255)))
    a[m, :3] = np.array(out, np.uint8)[inv.ravel()]
    return Image.fromarray(a, 'RGBA')


def palette_of(img):
    a = np.array(img)
    return np.unique(a[a[..., 3] > 0][:, :3], axis=0)


def remap(img, pal):
    """Map every opaque pixel to the nearest colour of pal (keeps blends inside the palette)."""
    a = np.array(img)
    m = a[..., 3] > 0
    f = a[..., :3].astype(np.float32)
    P = np.asarray(pal, np.float32)
    f[m] = P[((f[m][:, None, :] - P[None]) ** 2).sum(-1).argmin(1)]
    a[..., :3] = f.astype(np.uint8)
    return Image.fromarray(a, 'RGBA')


# ---------------------------------------------------------------- shape

def despeckle(img, min_px=24):
    a = np.array(img)
    m = a[..., 3] > 0
    lab, n = label(m)
    if n > 1:
        sizes = np.bincount(lab.ravel())
        small = np.isin(lab, [i for i in range(1, n + 1) if sizes[i] < min_px])
        a[small] = 0
    return Image.fromarray(a, 'RGBA')


def outline(img, sides='all'):
    """Give a playable piece Elias's 1 px outline: dark edge pixels are recoloured to OUTLINE, light edge
    pixels get an OUTLINE pixel outside them. sides='top' outlines only the top boundary (repeating tiles)."""
    a = np.array(img)
    a = np.pad(a, ((1, 1), (1, 1), (0, 0)))
    m = a[..., 3] > 0
    luma = a[..., :3].astype(np.float32) @ np.array([0.299, 0.587, 0.114])
    ring = m & ~erode4(m)
    if sides == 'top':
        above = np.zeros_like(m)
        above[1:] = m[:-1]
        ring = m & ~above
    elif sides == 'bottom':
        below = np.zeros_like(m)
        below[:-1] = m[1:]
        ring = m & ~below
    dark = ring & (luma < 75)
    a[dark, :3] = OUTLINE
    light = ring & ~dark
    out = np.zeros_like(m)
    if sides == 'top':
        out[:-1] |= light[1:]
    elif sides == 'bottom':
        out[1:] |= light[:-1]
    else:
        out = dilate4(light) & ~m
    a[out, :3] = OUTLINE
    a[out, 3] = 255
    res = Image.fromarray(a, 'RGBA')
    return res.crop(res.getbbox())


def solid_rect(img, frac=0.985):
    """Crop a wall-like piece to the largest box whose rows and columns are almost fully opaque, so the
    module is a clean rectangle that butts against its neighbours with no gap."""
    m = np.array(img)[..., 3] > 0
    H, W = m.shape
    lab, n = label(~m)                       # holes enclosed by the module (a breach) count as solid here
    edge = set(np.unique(np.concatenate((lab[0], lab[-1], lab[:, 0], lab[:, -1])))) - {0}
    m = m | ((lab > 0) & ~np.isin(lab, list(edge)))

    x0, y0, x1, y1 = bbox(m)
    while x1 - x0 > 2 and y1 - y0 > 2:         # peel the emptiest edge until all four edges are solid
        edges = {'top': m[y0, x0:x1].mean(), 'bottom': m[y1 - 1, x0:x1].mean(),
                 'left': m[y0:y1, x0].mean(), 'right': m[y0:y1, x1 - 1].mean()}
        side = min(('top', 'bottom', 'left', 'right'), key=lambda s: edges[s])
        if edges[side] >= frac:
            break
        if side == 'top': y0 += 1
        elif side == 'bottom': y1 -= 1
        elif side == 'left': x0 += 1
        else: x1 -= 1
    return img.crop((x0, y0, x1, y1))


def seal_row(img, y=0):
    """Close the transparent pixels of one row with the nearest opaque pixel of that row (left first).
    A floor piece's top row is its standing line: a hole there shows the void under the floor."""
    a = np.array(img.convert('RGBA'))
    row = a[y]
    solid = np.nonzero(row[:, 3] == 255)[0]
    if len(solid) == 0:
        return img
    for x in np.nonzero(row[:, 3] < 255)[0]:
        left, right = solid[solid < x], solid[solid > x]
        src = left[-1] if len(left) and (not len(right) or x - left[-1] <= right[0] - x) else right[0]
        row[x] = row[src]
    return Image.fromarray(a, 'RGBA')


def fill_holes(img, keep_min=0):
    """Fill transparent pixels inside a rectangle module from their nearest opaque neighbours. Holes of
    keep_min pixels or more that do not touch the border stay open (an intended breach)."""
    a = np.array(img).copy()
    m = a[..., 3] > 0
    hole = ~m
    if keep_min:
        lab, n = label(hole)
        for i in range(1, n + 1):
            sel = lab == i
            ys, xs = np.nonzero(sel)
            if len(ys) >= keep_min:
                hole[sel] = False
    while hole.any():
        grown = False
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            src = np.roll(np.roll(a, dy, 0), dx, 1)
            sm = np.roll(np.roll(m, dy, 0), dx, 1)
            if dy == 1: sm[0] = False
            if dy == -1: sm[-1] = False
            if dx == 1: sm[:, 0] = False
            if dx == -1: sm[:, -1] = False
            take = hole & sm
            if take.any():
                a[take] = src[take]
                m = m | take
                hole = hole & ~take
                grown = True
        if not grown:
            break
    return Image.fromarray(a, 'RGBA')


def crop_to(img, w=None, h=None, anchor_x='center', anchor_y='bottom'):
    W, H = img.size
    w, h = w or W, h or H
    if w > W or h > H:
        raise SystemExit(f'cannot crop {img.size} to {(w, h)}')
    x0 = {'left': 0, 'center': (W - w) // 2, 'right': W - w}[anchor_x]
    y0 = {'top': 0, 'center': (H - h) // 2, 'bottom': H - h}[anchor_y]
    return img.crop((x0, y0, x0 + w, y0 + h))


def seam_tile(img, width, overlap=12, rows=None):
    """Cut a horizontally repeating tile of exactly `width` px from a long strip.
    1. choose the start a whose column best matches column a+width (so the wrap is nearly continuous);
    2. blend the last `overlap` columns into the content that precedes column a along a minimum-error
       vertical cut, so the tile's right edge flows into its own left edge. Only existing pixels are used,
       so no new colours appear. rows=(y0, y1) restricts the match score to a band (e.g. the top lip).
    Returns (tile, a)."""
    A = np.array(img).astype(np.int32)
    H, W = A.shape[:2]
    if W < width + 2 * overlap:
        raise SystemExit(f'strip {W} px too short for a {width} px tile')
    y0, y1 = rows or (0, H)
    best, best_a = None, None
    for a in range(overlap, W - width - 2):
        d = 0
        for k in range(3):
            d += np.abs(A[y0:y1, a + k, :3] - A[y0:y1, a + width + k, :3]).sum()
            d += 3 * np.abs(A[y0:y1, a + k, 3] - A[y0:y1, a + width + k, 3]).sum()
        if best is None or d < best:
            best, best_a = d, a
    a = best_a
    tile = A[:, a:a + width].copy()
    P = A[:, a - overlap:a]                       # what naturally leads into column a
    Q = tile[:, width - overlap:]                 # the tile's own end
    path = _min_cut(np.abs(P - Q).sum(-1))
    for y, c in enumerate(path):
        tile[y, width - overlap + c:] = P[y, c:]
    return Image.fromarray(tile.astype(np.uint8), 'RGBA'), a


def _min_cut(e):
    """Minimum-error path through cost e (rows x cols), one column per row, moving at most 1 per row."""
    H, W = e.shape
    cost = e.astype(np.float64).copy()
    for y in range(1, H):
        prev = cost[y - 1]
        lft = np.concatenate(([np.inf], prev[:-1]))
        rgt = np.concatenate((prev[1:], [np.inf]))
        cost[y] += np.minimum(np.minimum(lft, prev), rgt)
    path = np.zeros(H, int)
    path[-1] = int(np.argmin(cost[-1]))
    for y in range(H - 2, -1, -1):
        x = path[y + 1]
        lo, hi = max(0, x - 1), min(W, x + 2)
        path[y] = lo + int(np.argmin(cost[y, lo:hi]))
    return path


def extend(img, axis, add, search, overlap=8):
    """Grow img by `add` px along axis (0 = rows, 1 = columns) by repeating a band of its own content.
    The band start r is chosen in search=(lo, hi) so line r+add best matches line r; the repeat's last
    `overlap` lines then hand over to the content that precedes line r along a minimum-error cut.
    Used to give modules a common height or a grid width without rescaling pixels."""
    if add <= 0:
        return img
    A = np.array(img).astype(np.int32)
    if axis == 0:
        A = A.transpose(1, 0, 2)
    lo, hi = search
    lo = max(lo, overlap)
    best, r = None, None
    for c in range(lo, min(hi, A.shape[1] - add - 3)):
        d = sum(np.abs(A[:, c + k] - A[:, c + add + k]).sum() for k in range(3))
        if best is None or d < best:
            best, r = d, c
    if r is None:
        raise SystemExit(f'extend: no room to repeat {add} px in {search}')
    first = A[:, :r + add].copy()
    P = A[:, r - overlap:r]
    Q = first[:, -overlap:]
    path = _min_cut(np.abs(P - Q).sum(-1))
    for y, c in enumerate(path):
        first[y, r + add - overlap + c:] = P[y, c:]
    out = np.concatenate((first, A[:, r:]), axis=1)
    if axis == 0:
        out = out.transpose(1, 0, 2)
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


def shrink(img, axis, remove, search, overlap=8):
    """Inverse of extend: drop `remove` lines at the band start r (chosen in search so line r best matches
    line r+remove), handing over along a minimum-error cut. Keeps both ends (caps, bases) intact."""
    if remove <= 0:
        return img
    A = np.array(img).astype(np.int32)
    if axis == 0:
        A = A.transpose(1, 0, 2)
    lo, hi = search
    lo = max(lo, overlap)
    best, r = None, None
    for c in range(lo, min(hi, A.shape[1] - remove - 3)):
        d = sum(np.abs(A[:, c + k] - A[:, c + remove + k]).sum() for k in range(3))
        if best is None or d < best:
            best, r = d, c
    if r is None:
        raise SystemExit(f'shrink: no room to drop {remove} px in {search}')
    first = A[:, :r].copy()
    P = A[:, r + remove - overlap:r + remove]
    Q = first[:, -overlap:]
    path = _min_cut(np.abs(P - Q).sum(-1))
    for y, c in enumerate(path):
        first[y, r - overlap + c:] = P[y, c:]
    out = np.concatenate((first, A[:, r + remove:]), axis=1)
    if axis == 0:
        out = out.transpose(1, 0, 2)
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


def _extend_steps(img, axis, add, search, step=None, overlap=8):
    """extend() in one repeat when the image has room for it and add <= step, else in two halves
    (recursively). step keeps each repeated chunk inside one feature: the look B security gate grows
    183 -> 304 px through its bars only, not bars + lower panel."""
    length = img.size[1 - axis]
    fits = min(search[1], length - add - 3) > max(search[0], overlap)
    if add < 2 or (fits and (step is None or add <= step)):
        return extend(img, axis, add, search, overlap)
    first = add // 2
    img = _extend_steps(img, axis, first, search, step, overlap)
    return _extend_steps(img, axis, add - first, search, step, overlap)


def fit(img, w=None, h=None, rows=None, cols=None, anchor_x='center', anchor_y='bottom', squeeze=False, step=None):
    """Bring a module to exactly w x h: crop when larger (around the anchor) - or, with squeeze=True,
    drop a band from the middle so both ends survive - and extend when smaller by repeating content
    inside rows=(lo, hi) / cols=(lo, hi), at most `step` px per repeat when step is given."""
    W, H = img.size
    if h is not None and H < h:
        img = _extend_steps(img, 0, h - H, rows or (H // 3, 2 * H // 3), step)
    elif h is not None and H > h and squeeze:
        img = shrink(img, 0, H - h, rows or (H // 3, 2 * H // 3))
    if w is not None and W < w:
        img = _extend_steps(img, 1, w - W, cols or (W // 3, 2 * W // 3), step)
    elif w is not None and W > w and squeeze:
        img = shrink(img, 1, W - w, cols or (W // 3, 2 * W // 3))
    return crop_to(img, w, h, anchor_x, anchor_y)


def wrap_tile(img, width, overlap=12):
    """Make a strip that is about one tile long repeat: its last `overlap` columns are merged into its first
    ones along a minimum-error vertical cut (so the right edge flows into the left edge), then the tile is
    brought to `width` by repeating a band in its middle. Used when there is no spare length for seam_tile."""
    A = np.array(img).astype(np.int32)
    H, W = A.shape[:2]
    head, tail = A[:, :overlap], A[:, W - overlap:]
    path = _min_cut(np.abs(head - tail).sum(-1))
    out = A[:, :W - overlap].copy()
    for y, c in enumerate(path):
        out[y, :c] = tail[y, :c]                    # left of the cut: the strip's own end, so the wrap is continuous
    t = Image.fromarray(out.astype(np.uint8), 'RGBA')
    return fit(t, width, None, cols=(t.width // 3, 2 * t.width // 3), squeeze=True)


def tile_strip(tile, n):
    out = Image.new('RGBA', (tile.width * n, tile.height))
    for i in range(n):
        out.paste(tile, (i * tile.width, 0))
    return out


def split_parts(img, min_px=60, join=2):
    """Separate a sheet of props into connected groups (grown by `join` px), left to right."""
    a = np.array(img)
    m = a[..., 3] > 0
    lab, n = label(dilate4(m, join))
    parts = []
    for i in range(1, n + 1):
        sel = (lab == i) & m
        if sel.sum() < min_px:
            continue
        x0, y0, x1, y1 = bbox(sel)
        sub = a[y0:y1, x0:x1].copy()
        sub[~sel[y0:y1, x0:x1]] = 0
        parts.append((x0, y0, Image.fromarray(sub, 'RGBA')))
    parts.sort(key=lambda t: t[0])
    return parts


def save_png(img, path):
    """Godot-ready PNG: RGBA, straight alpha, no ICC/gAMA chunks, deterministic bytes."""
    a = np.array(img.convert('RGBA'))
    a[a[..., 3] == 0] = 0
    Image.fromarray(a, 'RGBA').save(path, optimize=False, compress_level=9)
