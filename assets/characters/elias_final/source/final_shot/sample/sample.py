"""Look sample for the shot reaction (not the game): pixelates an extracted ground row at 120 px with the v6 palette and
plays it at the spec's timing next to an incoming shell, the impact burst, knockback and a grazing second shell.

usage: python sample.py FRAMES_DIR SCALE OUT_PREFIX     (FRAMES_DIR has frame-0..2.png from sprite-gen extract)
Run from assets/characters/elias_final/source with ELIAS_BH=120.
"""
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, os.getcwd())
import pix_rows as PR  # noqa: E402

FRAMES, SCALE, OUT = Path(sys.argv[1]), float(sys.argv[2]), sys.argv[3]
FX = Path(os.environ['SHOT_FX'])
pal = Image.open('final_air/pal_v6.png')
src = sorted(FRAMES.glob('frame-*.png'), key=lambda p: int(p.stem.split('-')[1]))
px = []
for p in src:
    f = np.asarray(Image.open(p).convert('RGBA'))
    q = PR.pixel(*PR.down(f, 1 / (SCALE * PR.K)), pal)
    ys, xs = np.nonzero(q[..., 3]); px.append(q[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
idle = np.asarray(Image.open('out_final_bh120/frames/idle_b00.png').convert('RGBA')) if Path('out_final_bh120/frames/idle_b00.png').exists() else px[2]
for i, q in enumerate(px + [idle]):
    Image.fromarray(q).resize((q.shape[1] * 4, q.shape[0] * 4), Image.NEAREST).save(f'{OUT}_px{i}.png')

hot = np.asarray(Image.open(FX / 'vfx_elias_shot_impact.png').convert('RGBA'))
smoke = np.asarray(Image.open(FX / 'vfx_elias_shot_impact_smoke.png').convert('RGBA'))
FW, FH, FPIV, FT = 60, 46, (16, 24), [1, 2, 2, 2, 2, 3]
shell = np.asarray(Image.open('../../../../game/assets/characters/gun/vfx/vfx_gun_shell.png').convert('RGBA'))
shell = shell[:, :shell.shape[1] // 2]

W, H, GROUND = 420, 190, 170
X0 = 230                                             # Elias pivot x at the hit (he faces right, the shell comes from the right)


def foot_x(im):
    """Torso centroid (register.py places hurt-like drawings by the torso)."""
    a = im[..., 3] > 0; h = a.shape[0]; band = a[int(h * 0.15):int(h * 0.5)]
    return float(np.nonzero(band)[1].mean())


def put(canvas, im, x, y):
    """Paste RGBA im with top-left at (x, y) (alpha over)."""
    c = Image.fromarray(canvas); c.alpha_composite(Image.fromarray(im), (int(round(x)), int(round(y)))); return np.asarray(c).copy()


def flash(im, k):
    out = im.copy(); m = out[..., 3] > 0
    out[m, :3] = (out[m, :3] * (1 - k) + 255 * k).astype(np.uint8); return out


def fx_frame(t):
    i, acc = 0, 0
    for i, n in enumerate(FT):
        if t < acc + n: return i
        acc += n
    return None


# timeline in ticks (60 Hz): 18 idle with the shell flying in, a 6-tick hit-stop, then the 22-tick clip; the second
# shell arrives ~10 ticks after the hit and grazes; a few idle ticks at the end
CLIP = [(0, 6), (1, 8), (2, 8)]
vx = lambda t: max(0.0, 300 - 300 * t / 14)          # canvas px/s, decays to 0 by tick 14
frames, durs = [], []
CROSS = {}
CHEST = -66                                           # contact height above the feet (art px)
for tick in range(-18, 22 + 6 + 14):
    cv = np.zeros((H, W, 4), np.uint8); cv[..., :3] = (44, 48, 54); cv[..., 3] = 255
    cv[GROUND:, :, :3] = (30, 32, 36)
    if tick < 0:
        body, fl, x, fxi, clip_t = idle, 0.0, X0, None, None
    elif tick < 6:                                   # hit-stop: frozen on the impact pose, full flash
        body, fl, x, fxi, clip_t = px[0], 1.0, X0, 1, None
    else:
        clip_t = tick - 6
        k = 0; acc = 0
        for k, (fi, n) in enumerate(CLIP):
            if clip_t < acc + n: break
            acc += n
        body = px[CLIP[k][0]] if clip_t < 22 else idle
        fl = max(0.0, 0.75 - 0.25 * clip_t)
        x = X0 + sum(vx(t) for t in range(min(clip_t, 22))) / 60.0   # knocked back toward +x? no: away from the shell
        x = X0 - (x - X0)
        fxi = fx_frame(clip_t + 1)
    im = flash(body, fl) if fl > 0 else body
    cv = put(cv, im, x - foot_x(im), GROUND - im.shape[0])
    contact = (X0 + 14, GROUND + CHEST)
    if fxi is not None:
        cv = put(cv, smoke[:, fxi * FW:(fxi + 1) * FW], contact[0] - FPIV[0], contact[1] - FPIV[1])
        cv = put(cv, hot[:, fxi * FW:(fxi + 1) * FW], contact[0] - FPIV[0], contact[1] - FPIV[1])
    # shells: #1 reaches the contact at tick 0; #2, #3 trail by 8 and 16 ticks (520 px/s), graze the body box's
    # front edge (it moved back with the knockback) and fly on
    front = x + 14
    for n, lag in ((1, 0), (2, 8), (3, 16)):
        t = tick - lag
        if n == 1 and t >= 0: continue
        if n > 1 and 0 <= tick < 6: t = -lag             # frozen in the hit-stop
        if n > 1 and tick >= 6: t = tick - 6 - lag
        sx = contact[0] - 520 * t / 60.0
        if n > 1 and n not in CROSS and sx <= front: CROSS[n] = tick
        if -20 < sx < W:
            cv = put(cv, shell, sx, contact[1] - shell.shape[0] // 2)
        age = tick - CROSS.get(n, 10 ** 6)
        if 0 <= age < 4:                                   # graze spark on the front edge, thrown up and along the shell
            for dx, dy in ((0, 0), (-1, -1), (1, -1), (-3, -2), (-2, -4), (-5, -3), (-4, -6), (-7, -5), (-6, 0), (-8, -2)):
                dx2, dy2 = int(dx * (1 + age * 0.6)), int(dy * (1 + age * 0.6))
                c = (255, 243, 208) if abs(dx) < 3 and age < 2 else (232, 162, 58) if age < 3 else (138, 86, 56)
                yy_, xx_ = contact[1] + dy2, int(front) + dx2
                if 0 <= yy_ < H and 0 <= xx_ < W and (age < 2 or (dx + dy) % 2 == 0): cv[yy_, xx_, :3] = c
    frames.append(Image.fromarray(cv).resize((W * 3, H * 3), Image.NEAREST).convert('RGB'))
    durs.append(1)

# merge identical consecutive frames; 1 tick = 1/60 s (GIF in 10 ms units: show 2x slower than the game, labelled)
out_f, out_d = [], []
for f, d in zip(frames, durs):
    if out_f and np.array_equal(np.asarray(out_f[-1]), np.asarray(f)): out_d[-1] += d
    else: out_f.append(f); out_d.append(d)
for slow, tag in ((1, 'x1'), (3, 'x3')):
    ms = [max(20, int(round(d * 1000 / 60 * slow / 10)) * 10) for d in out_d]
    out_f[0].save(f'{OUT}_{tag}.gif', save_all=True, append_images=out_f[1:], duration=ms, loop=0, optimize=False)
# a contact strip of the three poses (x4) on the sample background
strip_w = sum(q.shape[1] + 16 for q in px) + 16; sh = max(q.shape[0] for q in px) + 16
s = np.zeros((sh, strip_w, 4), np.uint8); s[..., :3] = (44, 48, 54); s[..., 3] = 255; xx = 16
for q in px:
    s = put(s, q, xx, sh - 8 - q.shape[0]); xx += q.shape[1] + 16
Image.fromarray(s).resize((strip_w * 4, sh * 4), Image.NEAREST).save(f'{OUT}_strip_x4.png')
print('poses', [q.shape[:2] for q in px], 'gif frames', len(out_f))
