"""Run pose guide: a 16-phase sprint skeleton (near limbs orange, far limbs blue, cyan mark = bracer forearm).

Legs follow a sprint schedule (contact, down, passing, push, toe-off, flight); the arms swing like a pendulum,
opposite to the legs, so every phase has its own arm position. Used as the motion reference for the run row
and its in-betweens, and shown to the lead as the target motion.
"""
import math, json, sys
import numpy as np
from PIL import Image, ImageDraw
from pathlib import Path
HERE = Path(__file__).parent; OUT = HERE.parent / 'design' / 'run_pose_guide'
# Near (right) leg, phase 0 = right heel lands. Stance 0-4 is solved by IK: the planted ankle moves back at a constant
# rate and the hip follows HIP; the swing 5-15 is keyed as (thigh from vertical + forward, knee flexion, plantar flexion).
STANCE_ANKLE_X = [1.45, 0.55, -0.35, -1.25, -2.05]
STANCE_FOOT = [10, 0, 0, -16, -48]           # foot angle, + toe up: heel strike, flat, flat, heel rising, on the toes
HIP = [3.48, 3.36, 3.30, 3.38, 3.50]
SWING = {5: (-33, 40, 40), 6: (-24, 85, 35), 7: (-9, 116, 30), 8: (8, 132, 25), 9: (24, 136, 20), 10: (38, 128, 15),
         11: (52, 108, 10), 12: (58, 82, 5), 13: (55, 52, 0), 14: (45, 22, -5), 15: (36, 10, -5)}
STANCE = set(range(0, 5))
TH, SH, FT, HEEL = 1.85, 1.8, 0.95, 0.22
UA, FA = 1.35, 1.2; TORSO = 2.45; LEAN = 14


def arm(t, side):
    p = 2 * math.pi * ((t + (8 if side == 'far' else 0)) - 8) / 16
    return 12 + 42 * math.cos(p), 92 + 16 * math.cos(p)   # shoulder angle (+ forward), elbow flexion


def _foot(ax_, ay, f):
    toe = (ax_ + FT * math.cos(math.radians(f)), ay + FT * math.sin(math.radians(f)) - 0.18)
    heel = (ax_ - HEEL * math.cos(math.radians(f)), ay - HEEL * math.sin(math.radians(f)) - 0.18)
    return heel, toe


def leg_pts(t, side):
    if t != int(t):                     # fractional phase: blend the joint angles of the two neighbouring phases
        return _leg_frac(t, side)
    t = int(t)
    ph = (t + (8 if side == 'far' else 0)) % 16
    if ph in STANCE:
        f = STANCE_FOOT[ph]; heel, toe = _foot(0, 0, f)
        ay = -HIP[ph] - min(heel[1], toe[1]); ax_ = STANCE_ANKLE_X[ph]
        L = math.hypot(ax_, ay); L = min(L, TH + SH - 1e-6)
        base = math.atan2(ax_, -ay)                                  # hip->ankle angle from vertical
        c = (TH ** 2 + L ** 2 - SH ** 2) / (2 * TH * L); a = math.degrees(base) + math.degrees(math.acos(max(-1, min(1, c))))
        kx, ky = TH * math.sin(math.radians(a)), -TH * math.cos(math.radians(a))
        heel, toe = _foot(ax_, ay, f)
        return (0, 0), (kx, ky), (ax_, ay), heel, toe
    a, k, p = SWING[ph]
    def d(ang, L): return L * math.sin(math.radians(ang)), -L * math.cos(math.radians(ang))
    kx, ky = d(a, TH); sx, sy = d(a - k, SH); ax_, ay = kx + sx, ky + sy
    heel, toe = _foot(ax_, ay, (a - k) - p)
    return (0, 0), (kx, ky), (ax_, ay), heel, toe


def _leg_angles(t, side):
    hp, kn, an, he, to = leg_pts(t, side)
    a = math.degrees(math.atan2(kn[0], -kn[1])); sh = math.degrees(math.atan2(an[0] - kn[0], -(an[1] - kn[1])))
    f = math.degrees(math.atan2(to[1] - he[1], to[0] - he[0]))
    return a, sh, f


def _leg_frac(t, side):
    t0 = math.floor(t); u = t - t0
    (a0, s0, f0), (a1, s1, f1) = _leg_angles(t0, side), _leg_angles(t0 + 1, side)
    a, sh, f = a0 + (a1 - a0) * u, s0 + (s1 - s0) * u, f0 + (f1 - f0) * u
    kx, ky = TH * math.sin(math.radians(a)), -TH * math.cos(math.radians(a))
    ax_, ay = kx + SH * math.sin(math.radians(sh)), ky - SH * math.cos(math.radians(sh))
    heel, toe = _foot(ax_, ay, f)
    return (0, 0), (kx, ky), (ax_, ay), heel, toe


def height_at(t):
    h = heights(); t0 = math.floor(t); u = t - t0
    return h[t0 % 16] * (1 - u) + h[(t0 + 1) % 16] * u


def hip_height(t):
    side = 'near' if t % 16 in STANCE else ('far' if (t - 8) % 16 in STANCE else None)
    if side is None:
        return None
    return HIP[(t if side == 'near' else t - 8) % 16]


def heights():
    base = [hip_height(t) for t in range(16)]; h = list(base)
    for t in range(16):
        if base[t] is None:            # flight: ballistic arc between the toe-off and the next contact
            a = t - 1
            while base[a % 16] is None: a -= 1
            b = t + 1
            while base[b % 16] is None: b += 1
            u = (t - a) / (b - a); h[t] = base[a % 16] * (1 - u) + base[b % 16] * u + 0.1 * 4 * u * (1 - u)
    return h


def draw_pose(t, size=(1000, 800), head=None, bg=(255, 255, 255)):
    W, Hh = size; s = head or Hh / 10.5
    im = Image.new('RGB', size, bg); d = ImageDraw.Draw(im)
    gy = Hh - 0.09 * Hh; hip = (W * 0.48, gy - height_at(t) * s)
    P = lambda p: (hip[0] + p[0] * s, hip[1] - p[1] * s)
    lean = math.radians(LEAN); sh = (TORSO * math.sin(lean), TORSO * math.cos(lean))
    neck = (sh[0] + 0.45 * math.sin(lean), sh[1] + 0.45 * math.cos(lean)); headc = (neck[0] + 0.1, neck[1] + 0.55)
    wl = max(3, int(0.3 * s))
    NEAR, FAR, BODY = (235, 120, 30), (50, 105, 225), (110, 110, 118)

    def limb(pts, col, w):
        for a, b in zip(pts[:-1], pts[1:]): d.line([P(a), P(b)], fill=col, width=w)
        for p in pts: r = w / 2; c = P(p); d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=col)

    def arm_pts(side):
        A, E = arm(t, side)
        e = (sh[0] + UA * math.sin(math.radians(A)), sh[1] - UA * math.cos(math.radians(A)))
        fa = A + E; h = (e[0] + FA * math.sin(math.radians(fa)), e[1] - FA * math.cos(math.radians(fa)))
        return [sh, e, h]

    def leg(side, col):
        hp, kn, an, he, to = leg_pts(t, side); limb([hp, kn, an], col, wl); d.polygon([P(he), P(an), P(to)], fill=col)
        limb([he, to], col, max(2, wl // 2))
    # far side first
    fa_ = arm_pts('far'); limb(fa_, FAR, wl)
    m = ((fa_[1][0] * 0.35 + fa_[2][0] * 0.65), (fa_[1][1] * 0.35 + fa_[2][1] * 0.65)); c = P(m)
    d.ellipse([c[0] - wl * 0.45, c[1] - wl * 0.45, c[0] + wl * 0.45, c[1] + wl * 0.45], fill=(40, 230, 255))
    leg('far', FAR)
    limb([(0, 0), sh], BODY, int(wl * 2.2)); limb([sh, neck], BODY, wl)
    c = P(headc); r = 0.55 * s; d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=BODY)
    d.polygon([P((headc[0] + 0.5, headc[1] + 0.05)), P((headc[0] + 0.75, headc[1] - 0.15)), P((headc[0] + 0.45, headc[1] - 0.3))], fill=BODY)
    leg('near', NEAR); limb(arm_pts('near'), NEAR, wl)
    d.line([(0, gy), (W, gy)], fill=(150, 150, 150), width=2)
    return im


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    print('hip heights', [round(h, 2) for h in heights()])
    keys = [draw_pose(t) for t in range(0, 16, 2)]
    strip = Image.new('RGB', (8000, 800), (255, 255, 255))
    for i, k in enumerate(keys): strip.paste(k, (i * 1000, 0))
    strip.save(OUT / 'pose_guide_keys.png')
    for i in range(8):                      # one guide per in-between (phase 2i+1)
        draw_pose(2 * i + 1).save(OUT / f'pose_guide_t{2 * i + 1}.png')
    small = [draw_pose(t, (300, 260)) for t in range(16)]
    small[0].save(OUT / 'pose_guide_16.gif', save_all=True, append_images=small[1:], duration=50, loop=0)
    sheet = Image.new('RGB', (300 * 16, 260), (255, 255, 255))
    for i, k in enumerate(small): sheet.paste(k, (i * 300, 0))
    sheet.save(OUT / 'pose_guide_16.png')
