"""Look sample for the shocked reaction (not the game; design/quick-specs/hound-interaction-pass-2026-10-28.md G1):
pixelates an extracted take at 120 px with the v6 palette and plays it at the spec's timing (jolt 6 ticks, the two
tremble drawings swapping every 3 ticks for 30, the hurt's last drawing for 6) next to the idle, with amber arcs
crawling over the body like FeelFx.crackle (white-hot core over an amber glow).

usage: python final_shock/sample/sample.py FRAMES_DIR SCALE OUT_PREFIX   (FRAMES_DIR has frame-0..2.png from extract)
Run from assets/characters/elias_final/source with ELIAS_BH=120.
"""
import os
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.getcwd())
import pix_rows as PR  # noqa: E402

FRAMES, SCALE, OUT = Path(sys.argv[1]), float(sys.argv[2]), sys.argv[3]
pal = Image.open('final_air/pal_v6.png')
src = sorted(FRAMES.glob('frame-*.png'), key=lambda p: int(p.stem.split('-')[1]))
px = []
for p in src:
    f = np.asarray(Image.open(p).convert('RGBA'))
    q = PR.pixel(*PR.down(f, 1 / (SCALE * PR.K)), pal)
    ys, xs = np.nonzero(q[..., 3]); px.append(q[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
frames_dir = Path('out_final_bh120/frames')


def trimmed(path):
    q = np.asarray(Image.open(path).convert('RGBA')); ys, xs = np.nonzero(q[..., 3])
    return q[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


idle, release = trimmed(frames_dir / 'idle_b00.png'), trimmed(frames_dir / 'hurt_2.png')
W, H, GROUND, X0 = 300, 170, 150, 150
BG, FLOOR = (44, 48, 54), (30, 32, 36)
CORE, GLOW = (255, 243, 208), (232, 162, 58)


def torso_x(im):
    a = im[..., 3] > 0; h = a.shape[0]; band = a[int(h * 0.15):int(h * 0.5)]
    return float(np.nonzero(band)[1].mean())


def put(canvas, im, x, y):
    c = Image.fromarray(canvas); c.alpha_composite(Image.fromarray(im), (int(round(x)), int(round(y)))); return np.asarray(c).copy()


def flash(im):
    out = im.copy(); m = out[..., 3] > 0; out[m, :3] = 255; return out


def arc(rng, a, b, levels=3, rough=0.3):
    pts = [a, b]
    for _ in range(levels):
        nxt = []
        for p, q in zip(pts, pts[1:]):
            nx, ny = q[1] - p[1], p[0] - q[0]; n = max((nx * nx + ny * ny) ** 0.5, 1e-6)
            d = ((q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2) ** 0.5 * rough * rng.uniform(-1, 1)
            nxt += [p, ((p[0] + q[0]) / 2 + nx / n * d, (p[1] + q[1]) / 2 + ny / n * d)]
        pts = nxt + [pts[-1]]
    return [(round(x), round(y)) for x, y in pts]


def crackle(cv, rng, cx, top, bottom, half_w=16):
    img = Image.fromarray(cv); g = Image.new('RGBA', img.size, (0, 0, 0, 0)); d = ImageDraw.Draw(g)
    for _ in range(rng.randint(2, 3)):
        a = (cx + rng.uniform(-half_w, half_w), rng.uniform(top, top + (bottom - top) * 0.8))
        ang = rng.uniform(0, 6.283); ln = rng.uniform(10, 22)
        pts = arc(rng, a, (a[0] + ln * np.cos(ang), a[1] + ln * np.sin(ang)))
        d.line(pts, fill=GLOW + (115,), width=3); d.line(pts, fill=CORE + (255,), width=1)
    img.alpha_composite(g); return np.asarray(img).copy()


# ticks: 12 idle, a 4-tick hit-stop on the white jolt frame, then the 42-tick clip, then idle
CLIP = [(0, 6)] + [(1 + i % 2, 3) for i in range(10)] + [('release', 6)]
frames = []
for tick in range(-12, 4 + 42 + 14):
    cv = np.zeros((H, W, 4), np.uint8); cv[..., :3] = BG; cv[..., 3] = 255; cv[GROUND:, :, :3] = FLOOR
    shaking = False
    if tick < 0:
        body = idle; x = X0
    elif tick < 4:
        body = flash(px[0]); x = X0                         # hit-stop: frozen on the jolt, flashed
    else:
        t = tick - 4; acc = 0; key = None
        for key, n in CLIP:
            if t < acc + n: break
            acc += n
        body = idle if t >= 42 else release if key == 'release' else px[key]
        if t < 2: body = flash(body)
        x = X0 - min(t, 6) * 3.3                            # ~20 px back over the jolt (-300 -> -100 px/s)
        shaking = t < 36
    cv = put(cv, body, x - torso_x(body), GROUND - body.shape[0])
    if tick >= 0 and (shaking or tick < 4):
        # new arcs every third tick; the hit-stop holds the first set
        cv = crackle(cv, random.Random(max(tick - 4, 0) // 3 * 13 + 5), x, GROUND - body.shape[0] + 4, GROUND - 8)
    frames.append(Image.fromarray(cv).resize((W * 3, H * 3), Image.NEAREST).convert('RGB'))

out_f, out_d = [], []
for f in frames:
    if out_f and np.array_equal(np.asarray(out_f[-1]), np.asarray(f)): out_d[-1] += 1
    else: out_f.append(f); out_d.append(1)
for slow, tag in ((1, 'x1'), (3, 'x3_slow')):
    ms = [max(20, int(round(d * 1000 / 60 * slow / 10)) * 10) for d in out_d]
    out_f[0].save(f'{OUT}_{tag}.gif', save_all=True, append_images=out_f[1:], duration=ms, loop=0, optimize=False)
row = px + [release, idle]
strip_w = sum(q.shape[1] + 16 for q in row) + 16; sh = max(q.shape[0] for q in row) + 16
s = np.zeros((sh, strip_w, 4), np.uint8); s[..., :3] = BG; s[..., 3] = 255; xx = 16
for q in row:
    s = put(s, q, xx, sh - 8 - q.shape[0]); xx += q.shape[1] + 16
Image.fromarray(s).resize((strip_w * 4, sh * 4), Image.NEAREST).save(f'{OUT}_strip_x4.png')
print('poses', [q.shape[:2] for q in px], 'idle', idle.shape[:2], 'gif frames', len(out_f))
