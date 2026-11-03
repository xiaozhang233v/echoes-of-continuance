"""2026-10-28: the impact burst where a Gun hound shell hits Elias (design/quick-specs/elias-shot-reaction-2026-10-28.md §8).

Two strips with the same frame size, pivot and ticks, drawn at 120 art px (1 art px = 1 canvas px):
  shot_impact        white-hot jagged star -> amber shards -> rust embers (shown unshaded)
  shot_impact_smoke  charcoal smoke from a density field, drifting back toward the shooter (lit by the scene)
The burst sprays toward +x (back toward where the shell came from); the game flips it, never rotates it.
The pivot is the contact point. No circles, no rings, no white flash on Elias: his flash is the flash_white event.

usage: python shot_fx.py OUT_DIR            writes the two strips + shot_fx.json (manifest entries) + a x4 preview
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HOT, AMBER, RUST = (0xff, 0xf3, 0xd0), (0xe8, 0xa2, 0x3a), (0x8a, 0x56, 0x38)
GREYS = [(0x28, 0x27, 0x26), (0x40, 0x3f, 0x3d), (0x5d, 0x5b, 0x55), (0x74, 0x73, 0x6c)]   # the Scout's smoke greys
W, H = 60, 46
PIV = (16, 24)
TICKS = [1, 2, 2, 2, 2, 3]
# spike angle (deg from +x, y down) and length factor: the long ones point back at the shooter
SPIKES = [(-8, 1.0), (14, 0.85), (-34, 0.7), (40, 0.6), (-70, 0.42), (78, 0.38), (-128, 0.3), (150, 0.26), (180, 0.22)]


def _put(im, x, y, c):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < W and 0 <= y < H:
        im[y, x] = c + (255,)


def _spike(im, ang, length, start=0.0, hot_part=0.5, width=2):
    """A tapered ray from the pivot: white-hot inside, amber outside; 2 px thick for its inner third."""
    d = np.array([np.cos(np.radians(ang)), np.sin(np.radians(ang))]); n = np.array([-d[1], d[0]])
    steps = int(length * 2) + 1
    for k in range(steps):
        t = k / max(steps - 1, 1)
        if t < start: continue
        p = np.array(PIV, float) + d * t * length
        c = HOT if t < hot_part else AMBER
        _put(im, *p, c)
        if width > 1 and t < 0.33: _put(im, *(p + n * 0.6), c)


def _core(im, r, rng, colour=HOT, rim=AMBER):
    """An irregular hot core: a noisy diamond, not a disc."""
    for y in range(-r - 1, r + 2):
        for x in range(-r - 1, r + 2):
            v = abs(x) + abs(y) * 1.2 + rng.uniform(-0.6, 0.6)
            if v <= r * 0.6: _put(im, PIV[0] + x, PIV[1] + y, colour)
            elif v <= r: _put(im, PIV[0] + x, PIV[1] + y, rim)


def hot_frames(seed=11):
    rng = np.random.default_rng(seed)
    jit = rng.uniform(0.85, 1.15, len(SPIKES))
    out = []
    # f0: the hit, a small sharp star
    im = np.zeros((H, W, 4), np.uint8)
    for (a, k), j in zip(SPIKES, jit): _spike(im, a, 11 * k * j, hot_part=0.7)
    _core(im, 3, rng); out.append(im)
    # f1: full star, amber tips
    im = np.zeros((H, W, 4), np.uint8)
    for (a, k), j in zip(SPIKES, jit): _spike(im, a + rng.uniform(-3, 3), 19 * k * j, hot_part=0.45)
    _core(im, 5, rng); out.append(im)
    # f2-f4: the rays break into shards that fly on and cool; the core goes amber, then out
    for f, (r0, r1, push, col, core) in enumerate([(0.45, 0.8, 4, AMBER, (2, AMBER, RUST)), (0.6, 0.85, 9, AMBER, None),
                                                   (0.75, 0.9, 13, RUST, None)]):
        im = np.zeros((H, W, 4), np.uint8)
        for (a, k), j in zip(SPIKES, jit):
            if k < 0.3 and f > 0: continue
            L = 19 * k * j
            d = np.array([np.cos(np.radians(a)), np.sin(np.radians(a + 6 * f))])
            for t in np.linspace(r0, r1, 4):
                p = np.array(PIV, float) + d * (L * t + push * k) + np.array([0, f * f * 0.8])   # shards drop a little
                _put(im, *p, HOT if (f == 0 and t == r0) else col)
        if core: _core(im, core[0], rng, core[1], core[2])
        out.append(im)
    # f5: a few rust embers falling
    im = np.zeros((H, W, 4), np.uint8)
    for (a, k), j in zip(SPIKES[:5], jit):
        d = np.array([np.cos(np.radians(a)), np.sin(np.radians(a + 20))])
        _put(im, *(np.array(PIV, float) + d * (19 * k * j + 15 * k) + np.array([0, 4])), RUST)
    out.append(im)
    return out


def smoke_frames(seed=5):
    """Smoke thrown back toward the shooter: soft blobs times coarse noise, cut into three greys with a dithered edge.
    It puffs out (f1-f2), drifts and rises (f3-f4) and thins away (f5)."""
    rng = np.random.default_rng(seed)
    blobs = [(PIV[0] + rng.uniform(1, 24), PIV[1] + rng.uniform(-5, 4), rng.uniform(3.0, 5.5)) for _ in range(9)]
    noise = [np.asarray(Image.fromarray((rng.random((H // 4 + 2, W // 4 + 2)) * 255).astype(np.uint8))
                        .resize((W, H), Image.BICUBIC), np.float64) / 255 for _ in range(3)]
    yy, xx = np.mgrid[:H, :W]

    def density(scale, drift, n):
        dens = np.zeros((H, W))
        for x, y, r in blobs:
            cx, cy = PIV[0] + (x - PIV[0]) * scale + drift, y - drift * 0.5
            s = r * (0.5 + 0.5 * scale)                        # stretched along the throw: streaks, not puffs
            dens += np.exp(-((xx - cx) ** 2 / (2 * (1.6 * s) ** 2) + (yy - cy) ** 2 / (2 * (0.8 * s) ** 2)))
        return dens * (0.65 + 0.7 * n)
    full = density(1.0, 0, noise[0]).max()
    out = []
    for f, (scale, drift, cut) in enumerate([(0.0, 0, 9), (0.45, 0, 0.42), (0.75, 2, 0.32), (1.0, 4, 0.3),
                                             (1.15, 7, 0.4), (1.25, 10, 0.55)]):
        im = np.zeros((H, W, 4), np.uint8)
        if scale > 0:
            dens = density(scale, drift, noise[f % 3]) / full
            for c, t in zip(GREYS[1:], (cut, cut + 0.22, cut + 0.45)):
                im[dens > t] = c + (255,)
            im[(dens > cut * 0.75) & (dens <= cut) & ((xx + yy) % 2 == 0)] = GREYS[0] + (255,)
        out.append(im)
    return out


def strip(frames):
    return Image.fromarray(np.concatenate(frames, axis=1), 'RGBA')


def entries(prefix='vfx'):
    common = dict(frame_size=[W, H], pivot=list(PIV), frame_ticks=TICKS, loop=False)
    return {'shot_impact': dict(strip=f'{prefix}/vfx_elias_shot_impact.png', light='unshaded', **common,
                                note='where a Gun shell hits Elias; sprays toward +x (back at the shooter), flip only; pivot = contact'),
            'shot_impact_smoke': dict(strip=f'{prefix}/vfx_elias_shot_impact_smoke.png', light='lit', **common,
                                      note='smoke under shot_impact, same timing and pivot')}


if __name__ == '__main__':
    out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
    hot, smoke = hot_frames(), smoke_frames()
    strip(hot).save(out / 'vfx_elias_shot_impact.png', optimize=True)
    strip(smoke).save(out / 'vfx_elias_shot_impact_smoke.png', optimize=True)
    json.dump(entries(), open(out / 'shot_fx.json', 'w', encoding='utf-8'), indent=2)
    bg = Image.new('RGBA', (W * len(hot) + 2 * (len(hot) + 1), H + 4), (52, 56, 62, 255))
    for i, (h, s) in enumerate(zip(hot, smoke)):
        bg.alpha_composite(Image.fromarray(s), (2 + i * (W + 2), 2)); bg.alpha_composite(Image.fromarray(h), (2 + i * (W + 2), 2))
    bg.resize((bg.width * 4, bg.height * 4), Image.NEAREST).save(out / 'shot_fx_preview_x4.png')
    print('frames', len(hot), 'size', (W, H), 'pivot', PIV, 'ticks', TICKS)
