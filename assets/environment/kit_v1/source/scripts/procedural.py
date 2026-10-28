"""Procedural kit pieces: sky, parallax strips arranged from generated pieces, fog, light layers.
Everything is pixel-stepped (value bands, no smooth gradients) and seeded, so the bytes never change."""
import numpy as np
from PIL import Image, ImageDraw

import kitlib as K


def periodic_noise(w, h, cell_x, cell_y, seed):
    """Smooth value noise that wraps in x (so a strip built from it repeats without a seam)."""
    rng = np.random.default_rng(seed)
    gw = max(1, w // cell_x)
    gh = h // cell_y + 2
    g = rng.random((gh, gw))
    xs = np.arange(w) / w * gw
    ys = np.arange(h) / cell_y
    x0 = np.floor(xs).astype(int); fx = xs - x0
    y0 = np.floor(ys).astype(int); fy = ys - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    x1 = (x0 + 1) % gw; x0 = x0 % gw
    a = g[y0][:, x0]; b = g[y0][:, x1]; c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x1]
    top = a * (1 - fx) + b * fx
    bot = c * (1 - fx) + d * fx
    return top * (1 - fy[:, None]) + bot * fy[:, None]


def stepped(field, palette):
    """Quantise a 0..1 field into len(palette) flat value bands."""
    idx = np.clip((field * len(palette)).astype(int), 0, len(palette) - 1)
    return np.asarray(palette, np.uint8)[idx]


def sky(w, h, palette, seed, horizon=0.78, cloud=0.32):
    """Overcast sky that repeats in x: value rises toward the horizon, soft cloud banks broken into
    flat bands. palette runs from the top of the sky to the horizon."""
    y = np.linspace(0, 1, h)[:, None]
    base = np.clip(y / horizon, 0, 1) * 0.78
    n = periodic_noise(w, h, 220, 46, seed) * 0.65 + periodic_noise(w, h, 90, 20, seed + 1) * 0.35
    field = np.clip(base + (n - 0.5) * cloud, 0, 0.999)
    rgb = stepped(field, palette)
    a = np.dstack([rgb, np.full((h, w), 255, np.uint8)])
    return Image.fromarray(a, 'RGBA')


def fog_toward(img, colour, amount):
    """Atmospheric perspective: blend opaque pixels toward the fog colour (glow pixels keep some light)."""
    a = np.array(img).astype(np.float32)
    m = a[..., 3] > 0
    c = np.asarray(colour, np.float32)
    f = a[..., :3]
    mx, mn = f.max(-1), f.min(-1)
    glow = m & (mx >= 200) & ((mx - mn) / np.maximum(mx, 1) >= 0.45)
    amt = np.where(glow, amount * 0.35, amount)[..., None]
    a[..., :3] = np.where(m[..., None], np.round(f * (1 - amt) + c * amt), f)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')


def arrange_strip(pieces, w, h, ground, seed, gap=(6, 40), fog=None, fog_h=0):
    """Place pieces left to right on a ground line, wrapping around x so the strip repeats.
    pieces: list of RGBA images, used in the given order, cycling until the strip is full.
    fog: colour of an opaque fog bank whose stepped top edge hides the piece bases (fog_h px tall)."""
    rng = np.random.default_rng(seed)
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    x, k = int(rng.integers(0, 40)), 0
    while x < w:
        im = pieces[k % len(pieces)]
        y = ground - im.height + int(rng.integers(0, 6))
        for dx in (x, x - w):                      # the part past the right edge wraps to the left
            paste(out, im, dx, y)
        x += im.width + int(rng.integers(*gap))
        k += 1
    if fog is not None and fog_h:
        n = periodic_noise(w, 8, 60, 8, seed + 7)[0]
        d = ImageDraw.Draw(out)
        for i, band in enumerate((0, 6, 14)):
            top = ground - fog_h + band
            col = tuple(int(v) for v in np.asarray(fog) * (1 - 0.04 * i)) + (255,)
            for xx in range(w):
                yy = top + int(round(n[xx] * 10)) - 5
                d.line((xx, yy, xx, h), fill=col)
    return out


def paste(dst, im, x, y):
    """alpha_composite with clipping on every side."""
    cx, cy = max(0, -x), max(0, -y)
    cx1, cy1 = min(im.width, dst.width - x), min(im.height, dst.height - y)
    if cx1 > cx and cy1 > cy:
        dst.alpha_composite(im.crop((cx, cy, cx1, cy1)), (x + cx, y + cy))


def light_pool(r, colour, strength=0.30, squash=1.0, steps=6):
    """Additive light layer: a stepped radial pool. Use with an additive blend (CanvasItemMaterial ADD)."""
    w, h = 2 * r + 2, int(2 * r * squash) + 2
    g = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    cx, cy = w // 2, h // 2
    for i in range(steps, 0, -1):
        rr = r * i / steps
        al = int(255 * strength * (1 - (i - 1) / steps) ** 1.6)
        d.ellipse((cx - rr, cy - rr * squash, cx + rr, cy + rr * squash), fill=tuple(colour) + (al,))
    return g


def light_shaft(top_w, bottom_w, height, slant, colour, alphas=(26, 18, 12), spread=30):
    """Additive daylight shaft: nested slanted quads in flat alpha bands (no gradient)."""
    w = int(max(top_w, bottom_w) + abs(slant) + 2 * spread * len(alphas) * 2 + 4)
    img = Image.new('RGBA', (w, height), (0, 0, 0, 0))
    ox = spread * len(alphas) * 2 + 2 + (0 if slant >= 0 else -slant)
    for i, al in enumerate(alphas):
        o = i * spread
        layer = Image.new('RGBA', (w, height), (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon([(ox - o, 0), (ox + top_w + o, 0),
                                       (ox + slant + bottom_w + 2 * o, height), (ox + slant - 2 * o, height)],
                                      fill=tuple(colour) + (al,))
        img = Image.alpha_composite(img, layer) if i == 0 else _max_alpha(img, layer)
    return img.crop(img.getbbox())


def _max_alpha(a, b):
    A, B = np.array(a), np.array(b)
    out = np.where((B[..., 3] > A[..., 3])[..., None], B, A)
    return Image.fromarray(out, 'RGBA')


def silhouette(img, colour=(10, 9, 8)):
    """Foreground plane: a piece flattened to a near-black silhouette (darkest values in frame)."""
    a = np.array(img).copy()
    m = a[..., 3] > 0
    a[m, :3] = colour
    return Image.fromarray(a, 'RGBA')
